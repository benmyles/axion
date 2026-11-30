#pragma once
#include "cuda_driver.hpp"

extern "C" const char axion_genesis[] __attribute__((weak));

namespace axion::life::runtime {
using namespace cuda;

enum class Image {
    genesis,
    count
};

struct Session {
    Driver d;
    Context ctx{};
    Module modules[int(Image::count)]{};
    int device{};
    bool current{};
    std::string name;

    Session() = default;
    Session(const Session &) = delete;
    Session &operator=(const Session &) = delete;
    ~Session() {
        if (current) {
            for (auto module : modules)
                if (module) d.module_free(module);
            Context removed;
            d.pop(&removed);
        }
        if (ctx) d.release(device);
    }

    void open() {
        if (!axion_genesis) throw std::runtime_error("this command requires a CUDA build");
        d.open();
        d.check(d.init(0), "initialize CUDA");
        d.check(d.device(&device, 0), "select CUDA device");
        d.check(d.retain(&ctx, device), "retain GPU");
        d.check(d.push(ctx), "activate GPU");
        current = true;
        d.configure_compression(device);
        char label[256];
        d.check(d.device_name(label, sizeof(label), device), "identify GPU");
        name = label;
    }

    void bind(Function &f, const std::string &symbol, Image image = Image::genesis) {
        const char *sources[]{axion_genesis};
        auto &module = modules[int(image)];
        if (!module)
            d.check(d.module_load(&module, sources[int(image)], 0, nullptr, nullptr), "load CUDA kernel image");
        d.check(d.function(&f, module, symbol.c_str()), symbol.c_str());
    }
};

struct Temporary {
    Driver &d;
    DevicePtr ptr{};
    size_t mapped_bytes{};
    Temporary(Driver &driver, size_t bytes, bool compress = false) : d(driver) {
        if (!bytes) return;
        if (compress && d.compression_granularity) {
            size_t gran = d.compression_granularity;
            size_t padding = (gran - bytes % gran) % gran;
            if (bytes <= size_t(-1) - padding && try_compressed(bytes + padding)) return;
        }
        d.check(d.alloc(&ptr, bytes), "allocate GPU buffer");
    }
    ~Temporary() {
        if (mapped_bytes) {
            d.context_sync();
            d.unmap(ptr, mapped_bytes);
            d.free_address(ptr, mapped_bytes);
        } else if (ptr) {
            d.free_mem(ptr);
        }
    }
    Temporary(const Temporary &) = delete;
    Temporary &operator=(const Temporary &) = delete;
private:
    bool try_compressed(size_t bytes) {
        AllocationHandle handle{};
        if (d.create_allocation(&handle, bytes, &d.compressible, 0)) return false;
        AllocationProperties actual{};
        DevicePtr address{};
        bool reserved = !d.allocation_properties(&actual, handle) && actual.compression == d.compressible.compression &&
                        !d.reserve_address(&address, bytes, 0, 0, 0);
        bool mapped = reserved && !d.map(address, bytes, 0, handle, 0);
        d.release_allocation(handle);
        if (mapped) {
            MemoryAccess access{d.compressible.location, 3}; // CU_MEM_ACCESS_FLAGS_PROT_READWRITE
            if (!d.set_access(address, bytes, &access, 1)) {
                ptr = address;
                mapped_bytes = bytes;
                return true;
            }
            d.unmap(address, bytes);
        }
        if (reserved) d.free_address(address, bytes);
        return false;
    }
};

} // namespace axion::life::runtime
