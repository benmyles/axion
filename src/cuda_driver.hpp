#pragma once
#include <cstddef>
#include <dlfcn.h>
#include <stdexcept>
#include <string>

namespace axion::cuda {
// Stable Linux CUDA Driver ABI. Only these entry points are needed. Loading
// them on demand also lets the same executable run on a CPU-only machine.
using DevicePtr = unsigned long long;
using Context = struct CUctx_st *;
using Module = struct CUmod_st *;
using LinkState = struct CUlinkState_st *;
using Function = struct CUfunc_st *;
using Event = struct CUevent_st *;
using Stream = struct CUstream_st *;
using Result = int;

// CUDA Driver VMM ABI. The executable also builds on hosts without CUDA headers.
using AllocationHandle = unsigned long long;
struct MemoryLocation { int type; int id; };
struct AllocationProperties {
    int type, requested_handles;
    MemoryLocation location;
    void *win32_metadata;
    unsigned char compression, rdma;
    unsigned short usage;
    unsigned char reserved[4];
};
struct MemoryAccess { MemoryLocation location; int flags; };
static_assert(sizeof(AllocationProperties) == 32 && sizeof(MemoryAccess) == 12);

struct Driver {
    void *lib = nullptr;
    Result (*init)(unsigned);
    Result (*device)(int *, int);
    Result (*device_name)(char *, int, int);
    Result (*attribute)(int *, int, int);
    Result (*retain)(Context *, int);
    Result (*release)(int);
    Result (*push)(Context);
    Result (*pop)(Context *);
    Result (*module_load)(Module *, const void *, unsigned, int *, void **);
    Result (*module_free)(Module);
    Result (*link_create)(unsigned, int *, void **, LinkState *);
    Result (*link_add)(LinkState, int, void *, size_t, const char *, unsigned, int *, void **);
    Result (*link_complete)(LinkState, void **, size_t *);
    Result (*link_destroy)(LinkState);
    Result (*function)(Function *, Module, const char *);
    Result (*func_attr)(int *, int, Function);
    size_t compression_granularity{};
    AllocationProperties compressible{};
    Result (*granularity)(size_t *, const AllocationProperties *, int){};
    Result (*create_allocation)(AllocationHandle *, size_t, const AllocationProperties *, unsigned long long){};
    Result (*allocation_properties)(AllocationProperties *, AllocationHandle){};
    Result (*release_allocation)(AllocationHandle){};
    Result (*reserve_address)(DevicePtr *, size_t, size_t, DevicePtr, unsigned long long){};
    Result (*free_address)(DevicePtr, size_t){};
    Result (*map)(DevicePtr, size_t, size_t, AllocationHandle, unsigned long long){};
    Result (*unmap)(DevicePtr, size_t){};
    Result (*set_access)(DevicePtr, size_t, const MemoryAccess *, size_t){};
    Result (*context_sync)(){};
    Result (*alloc)(DevicePtr *, size_t);
    Result (*free_mem)(DevicePtr);
    Result (*upload)(DevicePtr, const void *, size_t);
    Result (*download)(void *, DevicePtr, size_t);
    Result (*copy_device)(DevicePtr, DevicePtr, size_t);
    Result (*zero)(DevicePtr, unsigned char, size_t);
    Result (*launch)(Function, unsigned, unsigned, unsigned, unsigned, unsigned, unsigned,
                     unsigned, Stream, void **, void **);
    Result (*cooperative)(Function, unsigned, unsigned, unsigned, unsigned, unsigned, unsigned,
                          unsigned, Stream, void **);
    Result (*occupancy)(int *, Function, int, size_t);
    Result (*event_new)(Event *, unsigned);
    Result (*event_free)(Event);
    Result (*record)(Event, Stream);
    Result (*wait)(Event);
    Result (*elapsed)(float *, Event, Event);
    Result (*stream_new)(Stream *, unsigned);
    Result (*stream_free)(Stream);
    Result (*stream_wait_event)(Stream, Event, unsigned);
    Result (*error)(Result, const char **);

    ~Driver() { if (lib) dlclose(lib); }

    template<class T>
    bool find(T &slot, const char *name) {
        slot = reinterpret_cast<T>(dlsym(lib, name));
        return slot != nullptr;
    }
    template<class T>
    void load(T &slot, const char *name) {
        if (!find(slot, name)) throw std::runtime_error(std::string("missing CUDA driver entry ") + name);
    }
    void configure_compression(int device_id) {
        constexpr int generic_compression_supported = 107;
        int supported = 0;
        if (attribute(&supported, generic_compression_supported, device_id) || !supported) return;
        if (!find(granularity, "cuMemGetAllocationGranularity") || !find(create_allocation, "cuMemCreate") ||
            !find(allocation_properties, "cuMemGetAllocationPropertiesFromHandle") ||
            !find(release_allocation, "cuMemRelease") || !find(reserve_address, "cuMemAddressReserve") ||
            !find(free_address, "cuMemAddressFree") || !find(map, "cuMemMap") || !find(unmap, "cuMemUnmap") ||
            !find(set_access, "cuMemSetAccess") || !find(context_sync, "cuCtxSynchronize")) return;
        compressible.type = 1;        // CU_MEM_ALLOCATION_TYPE_PINNED
        compressible.location = {1, device_id}; // CU_MEM_LOCATION_TYPE_DEVICE
        compressible.compression = 1; // CU_MEM_ALLOCATION_COMP_GENERIC
        size_t minimum{};
        if (!granularity(&minimum, &compressible, 0)) compression_granularity = minimum;
    }
    void open() {
        lib = dlopen("libcuda.so.1", RTLD_NOW | RTLD_LOCAL);
        if (!lib) throw std::runtime_error(dlerror());
        load(init, "cuInit");
        load(device, "cuDeviceGet");
        load(device_name, "cuDeviceGetName");
        load(attribute, "cuDeviceGetAttribute");
        load(retain, "cuDevicePrimaryCtxRetain");
        load(release, "cuDevicePrimaryCtxRelease_v2");
        load(push, "cuCtxPushCurrent_v2");
        load(pop, "cuCtxPopCurrent_v2");
        load(module_load, "cuModuleLoadDataEx");
        load(module_free, "cuModuleUnload");
        load(link_create, "cuLinkCreate_v2");
        load(link_add, "cuLinkAddData_v2");
        load(link_complete, "cuLinkComplete");
        load(link_destroy, "cuLinkDestroy");
        load(function, "cuModuleGetFunction");
        load(func_attr, "cuFuncGetAttribute");
        load(alloc, "cuMemAlloc_v2");
        load(free_mem, "cuMemFree_v2");
        load(upload, "cuMemcpyHtoD_v2");
        load(download, "cuMemcpyDtoH_v2");
        load(copy_device, "cuMemcpyDtoD_v2");
        load(zero, "cuMemsetD8_v2");
        load(launch, "cuLaunchKernel");
        load(cooperative, "cuLaunchCooperativeKernel");
        load(occupancy, "cuOccupancyMaxActiveBlocksPerMultiprocessor");
        load(event_new, "cuEventCreate");
        load(event_free, "cuEventDestroy_v2");
        load(record, "cuEventRecord");
        load(wait, "cuEventSynchronize");
        load(elapsed, "cuEventElapsedTime");
        load(stream_new, "cuStreamCreate");
        load(stream_free, "cuStreamDestroy_v2");
        load(stream_wait_event, "cuStreamWaitEvent");
        load(error, "cuGetErrorString");
    }
    void check(Result status, const char *operation) const {
        if (!status) return;
        const char *message = nullptr;
        error(status, &message);
        throw std::runtime_error(std::string(operation) + " failed (" + std::to_string(status)
                + ") " + (message ? message : "unknown CUDA error"));
    }
};

} // namespace axion::cuda
