#pragma once
#include "axion/genesis.hpp"

namespace axion::genesis::gpu {

// ---------------------------------------------------------------------------
// Bare-Metal Blackwell SM 12.0 ONLY PTX Intrinsics (Zero External CUDA Headers!)
// ---------------------------------------------------------------------------
AX_FN u32 tid_x() { u32 v; asm("mov.u32 %0, %%tid.x;" : "=r"(v)); return v; }
AX_FN u32 tid_y() { u32 v; asm("mov.u32 %0, %%tid.y;" : "=r"(v)); return v; }
AX_FN u32 cta_x() { u32 v; asm("mov.u32 %0, %%ctaid.x;" : "=r"(v)); return v; }
AX_FN u32 cta_y() { u32 v; asm("mov.u32 %0, %%ctaid.y;" : "=r"(v)); return v; }
AX_FN u32 ncta_x() { u32 v; asm("mov.u32 %0, %%nctaid.x;" : "=r"(v)); return v; }
AX_FN u32 ntid_x() { u32 v; asm("mov.u32 %0, %%ntid.x;" : "=r"(v)); return v; }
AX_FN u32 ntid_y() { u32 v; asm("mov.u32 %0, %%ntid.y;" : "=r"(v)); return v; }
AX_FN u32 lane_id() { u32 v; asm("mov.u32 %0, %%laneid;" : "=r"(v)); return v; }
AX_FN void sync_block() { asm volatile("bar.sync 0;" ::: "memory"); }

AX_FN float fast_sin(float x) { float r; asm("sin.approx.ftz.f32 %0, %1;" : "=f"(r) : "f"(x)); return r; }
AX_FN float fast_cos(float x) { float r; asm("cos.approx.ftz.f32 %0, %1;" : "=f"(r) : "f"(x)); return r; }
AX_FN float fast_sqrt(float x) { float r; asm("sqrt.approx.ftz.f32 %0, %1;" : "=f"(r) : "f"(x)); return r; }
AX_FN float fast_rcp(float x) { float r; asm("rcp.approx.ftz.f32 %0, %1;" : "=f"(r) : "f"(x)); return r; }
AX_FN float fma_f32(float a, float b, float c) { float r; asm("fma.rn.ftz.f32 %0, %1, %2, %3;" : "=f"(r) : "f"(a), "f"(b), "f"(c)); return r; }
AX_FN float clampf(float x, float lo, float hi) {
    float r;
    asm("max.ftz.f32 %0, %1, %2; min.ftz.f32 %0, %0, %3;" : "=f"(r) : "f"(x), "f"(lo), "f"(hi));
    return r;
}
AX_FN float fabsf_dev(float x) { float r; asm("abs.ftz.f32 %0, %1;" : "=f"(r) : "f"(x)); return r; }

// Single-instruction Blackwell PTX bitfield, ballot & integer ops
AX_FN i32 bfe_s32_c1(u32 src, u32 pos) {
    i32 d;
    asm("bfe.s32 %0, %1, %2, 1;" : "=r"(d) : "r"(src), "r"(pos));
    return d;
}
AX_FN i32 bfe_s32_26_1(u32 src) {
    i32 d;
    asm("bfe.s32 %0, %1, 26, 1;" : "=r"(d) : "r"(src));
    return d;
}
AX_FN u32 bfe_u32_23_3(u32 src) {
    u32 d;
    asm("bfe.u32 %0, %1, 23, 3;" : "=r"(d) : "r"(src));
    return d;
}
AX_FN i32 bfe_s32_8_8(u32 src) {
    i32 d;
    asm("bfe.s32 %0, %1, 8, 8;" : "=r"(d) : "r"(src));
    return d;
}
AX_FN u32 bfe_u32(u32 src, u32 pos, u32 len) {
    u32 d;
    asm("bfe.u32 %0, %1, %2, %3;" : "=r"(d) : "r"(src), "r"(pos), "r"(len));
    return d;
}
AX_FN i32 bfe_s32(u32 src, u32 pos, u32 len) {
    i32 d;
    asm("bfe.s32 %0, %1, %2, %3;" : "=r"(d) : "r"(src), "r"(pos), "r"(len));
    return d;
}
AX_FN u32 bfi_b32(u32 ins, u32 base, u32 pos, u32 len) {
    u32 d;
    asm("bfi.b32 %0, %1, %2, %3, %4;" : "=r"(d) : "r"(ins), "r"(base), "r"(pos), "r"(len));
    return d;
}
AX_FN u32 popc_u32(u32 x) {
    u32 d;
    asm("popc.b32 %0, %1;" : "=r"(d) : "r"(x));
    return d;
}
AX_FN u32 max_u32(u32 a, u32 b) { u32 d; asm("max.u32 %0, %1, %2;" : "=r"(d) : "r"(a), "r"(b)); return d; }
AX_FN u32 min_u32(u32 a, u32 b) { u32 d; asm("min.u32 %0, %1, %2;" : "=r"(d) : "r"(a), "r"(b)); return d; }
AX_FN i32 clamp_i32(i32 x, i32 lo, i32 hi) {
    i32 d;
    asm("max.s32 %0, %1, %2; min.s32 %0, %0, %3;" : "=r"(d) : "r"(x), "r"(lo), "r"(hi));
    return d;
}
AX_FN u32 warp_ballot(bool pred, u32 mask = 0xffffffffu) {
    u32 out;
    u32 p = pred ? 1u : 0u;
    asm volatile("{ .reg .pred %%p; setp.ne.u32 %%p, %1, 0; vote.sync.ballot.b32 %0, %%p, %2; }"
                 : "=r"(out) : "r"(p), "r"(mask));
    return out;
}

// Blackwell L2-resident 128-bit vectorized loads & writeback stores (4 synapses per instruction!)
// Note: no L2::256B prefetch so sparse neuron-contiguous 64B stripes never overfetch empty cells!
AX_FN void ld_syn_quad(const SynQuad *ptr, u32 &x, u32 &y, u32 &z, u32 &w) {
    asm("ld.global.L1::evict_normal.v4.u32 {%0, %1, %2, %3}, [%4];"
        : "=r"(x), "=r"(y), "=r"(z), "=r"(w) : "l"(ptr));
}
AX_FN void ld_syn_quad_ext(const SynQuad *ptr, u32 &x, u32 &y, u32 &z, u32 &w) {
    asm("ld.global.L1::evict_first.v4.u32 {%0, %1, %2, %3}, [%4];"
        : "=r"(x), "=r"(y), "=r"(z), "=r"(w) : "l"(ptr));
}
AX_FN void ld_syn_quad_loc(const SynQuad *ptr, u32 &x, u32 &y, u32 &z, u32 &w) {
    asm("ld.global.L1::evict_last.v4.u32 {%0, %1, %2, %3}, [%4];"
        : "=r"(x), "=r"(y), "=r"(z), "=r"(w) : "l"(ptr));
}
AX_FN void st_syn_quad(SynQuad *ptr, u32 x, u32 y, u32 z, u32 w) {
    asm volatile("st.global.wb.v4.u32 [%0], {%1, %2, %3, %4};"
                 :: "l"(ptr), "r"(x), "r"(y), "r"(z), "r"(w));
}
// Native Blackwell SM 12.0 IEEE-754 fp16 pack/unpack & hardware red.global.add.noftz.f16 atomics!
AX_FN u16 f32_to_f16(float x) {
    u16 h;
    asm("cvt.rn.f16.f32 %0, %1;" : "=h"(h) : "f"(x));
    return h;
}
AX_FN float f16_to_f32(u16 h) {
    float x;
    asm("cvt.f32.f16 %0, %1;" : "=f"(x) : "h"(h));
    return x;
}
AX_FN u32 pack_h2(float a, float b) {
    u32 packed;
    asm("cvt.rn.f16x2.f32 %0, %2, %1;" : "=r"(packed) : "f"(a), "f"(b));
    return packed;
}
AX_FN void unpack_h2(u32 v, float &a, float &b) {
    a = f16_to_f32(u16(v & 0xffffu));
    b = f16_to_f32(u16(v >> 16));
}
AX_FN u64 pack_h4(float a, float b, float c, float d) {
    return u64(pack_h2(a, b)) | (u64(pack_h2(c, d)) << 32);
}
AX_FN float h4_lane(u64 v, u32 lane) {
    return f16_to_f32(u16((v >> (lane << 4)) & 0xffffu));
}
AX_FN void atomic_add_f16(u16 *addr, float val) {
    u16 h = f32_to_f16(val);
    asm volatile("red.global.add.noftz.f16 [%0], %1;" :: "l"(addr), "h"(h) : "memory");
}
AX_FN void atomic_add_acoust(u64 *ac, u32 idx, u32 lane, float val) {
    atomic_add_f16(reinterpret_cast<u16 *>(ac + idx) + lane, val);
}

// Only credit the representable amount removed, even when several grazers
// or objects take material from the same half-precision pool in one tick.
AX_FN float take_chem(u64 *chem, u32 tile, u32 lane, float requested) {
    if (requested <= 0.0f) return 0.0f;
    u16 *addr = reinterpret_cast<u16 *>(chem + tile) + lane;
    u16 before;
    asm volatile("ld.relaxed.gpu.global.u16 %0, [%1];" : "=h"(before) : "l"(addr) : "memory");
    for (;;) {
        float stock = f16_to_f32(before);
        if (stock <= 0.0f) break;
        u16 after;
        float remainder = clampf(stock - requested, 0.0f, stock);
        asm("cvt.rp.f16.f32 %0, %1;" : "=h"(after) : "f"(remainder));
        if (stock - f16_to_f32(after) > requested) ++after;
        if (before == after) break;
        u16 observed;
        asm volatile("atom.global.cas.b16 %0, [%1], %2, %3;"
                     : "=h"(observed) : "l"(addr), "h"(before), "h"(after) : "memory");
        if (observed == before) return stock - f16_to_f32(after);
        before = observed;
    }
    return 0.0f;
}
AX_FN void atomic_add_temp(u32 *wt, u32 idx, float val) {
    atomic_add_f16(reinterpret_cast<u16 *>(wt + idx) + 1u, val);
}
AX_FN u64 ld_l2_u64(const u64 *ptr) {
    u64 v;
    asm("ld.global.L1::evict_last.u64 %0, [%1];" : "=l"(v) : "l"(ptr));
    return v;
}
AX_FN float ld_nc_f32(const float *ptr) {
    float v;
    asm("ld.global.nc.L1::evict_last.f32 %0, [%1];" : "=f"(v) : "l"(ptr));
    return v;
}
AX_FN u8 ld_nc_u8(const u8 *ptr) {
    u32 v;
    asm("ld.global.nc.L1::evict_last.u8 %0, [%1];" : "=r"(v) : "l"(ptr));
    return u8(v);
}
AX_FN u16 ld_nc_u16(const u16 *ptr) {
    u32 v;
    asm("ld.global.nc.L1::evict_last.u16 %0, [%1];" : "=r"(v) : "l"(ptr));
    return u16(v);
}
AX_FN u32 ld_nc_u32(const u32 *ptr) {
    u32 v;
    asm("ld.global.nc.L1::evict_last.u32 %0, [%1];" : "=r"(v) : "l"(ptr));
    return v;
}
AX_FN u64 ld_nc_u64(const u64 *ptr) {
    u64 v;
    asm("ld.global.nc.L1::evict_last.u64 %0, [%1];" : "=l"(v) : "l"(ptr));
    return v;
}
AX_FN float ld_nc_f16(const u16 *ptr) {
    return f16_to_f32(ld_nc_u16(ptr));
}
AX_FN float ld_acoust_lane(const u64 *ac, u32 idx, u32 lane) {
    return ld_nc_f16(reinterpret_cast<const u16 *>(ac + idx) + lane);
}
AX_FN float ld_chem_lane(const u64 *ch, u32 idx, u32 lane) {
    return ld_nc_f16(reinterpret_cast<const u16 *>(ch + idx) + lane);
}
AX_FN void ld_flow(const u32 *flow, u32 idx, float &vx, float &vy) {
    unpack_h2(ld_nc_u32(flow + idx), vx, vy);
}
AX_FN void ld_wt(const u32 *wt, u32 idx, float &w, float &t) {
    unpack_h2(ld_nc_u32(wt + idx), w, t);
}
AX_FN float ld_water(const u32 *wt, u32 idx) {
    return ld_nc_f16(reinterpret_cast<const u16 *>(wt + idx));
}
AX_FN float ld_temp(const u32 *wt, u32 idx) {
    return ld_nc_f16(reinterpret_cast<const u16 *>(wt + idx) + 1u);
}

AX_FN u32 atomic_add_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.global.add.u32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val));
    return old;
}
AX_FN u32 atomic_add_gen_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.add.u32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val) : "memory");
    return old;
}
AX_FN u32 atomic_or_gen_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.or.b32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val));
    return old;
}
AX_FN u32 atomic_max_gen_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.max.u32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val));
    return old;
}
AX_FN u32 atomic_exch_gen_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.exch.b32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val));
    return old;
}
AX_FN u64 atomic_add_u64(u64 *addr, u64 val) {
    u64 old;
    asm volatile("atom.global.add.u64 %0, [%1], %2;" : "=l"(old) : "l"(addr), "l"(val));
    return old;
}
AX_FN float atomic_add_f32(float *addr, float val) {
    float old;
    asm volatile("atom.global.add.f32 %0, [%1], %2;" : "=f"(old) : "l"(addr), "f"(val));
    return old;
}
AX_FN void return_sediment(double *addr, float amount) {
    asm volatile("red.global.add.f64 [%0], %1;" :: "l"(addr), "d"(double(amount)) : "memory");
}

AX_FN float take_sediment(double *addr, float requested) {
    u64 before;
    asm volatile("ld.relaxed.gpu.global.u64 %0, [%1];" : "=l"(before) : "l"(addr) : "memory");
    for (;;) {
        double stock = __builtin_bit_cast(double, before);
        float available;
        asm("cvt.rm.f32.f64 %0, %1;" : "=f"(available) : "d"(stock));
        float take = clampf(available, 0.0f, requested);
        if (take == 0.0f) return 0.0f;
        double after = stock - double(take);
        u64 observed;
        asm volatile("atom.global.cas.b64 %0, [%1], %2, %3;" : "=l"(observed)
                     : "l"(addr), "l"(before), "l"(__builtin_bit_cast(u64, after)) : "memory");
        if (observed == before) return float(stock - after);
        before = observed;
    }
}
AX_FN u32 atomic_cas_u32(u32 *addr, u32 cmp, u32 val) {
    u32 old;
    asm volatile("atom.global.cas.b32 %0, [%1], %2, %3;" : "=r"(old) : "l"(addr), "r"(cmp), "r"(val) : "memory");
    return old;
}

// The packed field receives the representable part. The finite bed retains the rounding residual.
AX_FN void deposit_chem(const WorldBuffers &wb, u32 tile, u32 lane, float amount) {
    if (amount <= 0.0f) return;
    u16 *address = reinterpret_cast<u16 *>(wb.chem + tile) + lane;
    u16 before;
    asm volatile("ld.relaxed.gpu.global.u16 %0, [%1];" : "=h"(before) : "l"(address) : "memory");
    for (;;) {
        float stock = f16_to_f32(before);
        u16 after;
        asm("cvt.rz.f16.f32 %0, %1;" : "=h"(after) : "f"(stock + amount));
        // Even the intermediate fp32 sum can round up across a half boundary.
        if (f16_to_f32(after) - stock > amount) --after;
        if (after != before) {
            u16 observed;
            asm volatile("atom.global.cas.b16 %0, [%1], %2, %3;" : "=h"(observed)
                         : "l"(address), "h"(before), "h"(after) : "memory");
            if (observed != before) { before = observed; continue; }
        }
        float residual = amount - (f16_to_f32(after) - stock);
        if (residual > 0.0f) return_sediment(wb.sediment + tile, residual);
        return;
    }
}

inline constexpr u16 RESERVED_OBJECT_OWNER = 0xfffeu;

// kind and carrier_id share a naturally aligned 32-bit word. A retired slot stays
// reserved until the object phase, so a published tile cannot see a replacement in the same body step.
AX_FN bool claim_object(WorldObject &object, u16 kind, u16 next_kind, u16 owner) {
    u32 expected = u32(kind) | (u32(INVALID_OBJ) << 16);
    u32 reserved = u32(next_kind) | (u32(owner) << 16);
    u32 observed;
    asm volatile("atom.acquire.gpu.global.cas.b32 %0, [%1], %2, %3;" : "=r"(observed)
                 : "l"(&object.kind), "r"(expected), "r"(reserved) : "memory");
    return observed == expected;
}

AX_FN bool reserve_object(WorldObject &object, u16 kind) {
    return claim_object(object, kind, OBJ_NONE, RESERVED_OBJECT_OWNER);
}

AX_FN void publish_object(WorldObject &object, u16 kind, u16 owner = INVALID_OBJ) {
    u32 header = u32(kind) | (u32(owner) << 16);
    asm volatile("st.release.gpu.global.u32 [%0], %1;" :: "l"(&object.kind), "r"(header) : "memory");
}

AX_FN void release_object_solids(const WorldBuffers &wb, u32 tile, WorldObject &object) {
    if (object.solid_material > 0.0f) return_sediment(wb.sediment + tile, object.solid_material);
    object.solid_material = 0.0f;
}

AX_FN bool coat_loam(u8 *surface, u32 tile, u8 material) {
    u32 *address = reinterpret_cast<u32 *>(surface) + (tile >> 2);
    u32 shift = (tile & 3u) * 8u, before;
    asm volatile("ld.relaxed.gpu.global.u32 %0, [%1];" : "=r"(before) : "l"(address) : "memory");
    while (u8(before >> shift) == MAT_LOAM) {
        u32 after = (before & ~(255u << shift)) | (u32(material) << shift);
        u32 observed = atomic_cas_u32(address, before, after);
        if (observed == before) return true;
        before = observed;
    }
    return false;
}

AX_FN float take_stock(float *addr, float requested, float reserve = 0.0f) {
    u32 before;
    asm volatile("ld.relaxed.gpu.global.u32 %0, [%1];" : "=r"(before) : "l"(addr) : "memory");
    while (requested > 0.0f) {
        float stock = __builtin_bit_cast(float, before);
        if (stock <= reserve) break;
        float after;
        asm("sub.rp.f32 %0, %1, %2;" : "=f"(after) : "f"(stock), "f"(requested));
        if (after < reserve) after = reserve;
        if (after == stock) break;
        u32 observed = atomic_cas_u32(reinterpret_cast<u32 *>(addr), before, __builtin_bit_cast(u32, after));
        if (before == observed) return stock - after;
        before = observed;
    }
    return 0.0f;
}

AX_FN u32 atomic_or_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.global.or.b32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val));
    return old;
}
AX_FN u32 atomic_and_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.global.and.b32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val));
    return old;
}
AX_FN u32 atomic_exch_u32(u32 *addr, u32 val) {
    u32 old;
    asm volatile("atom.global.exch.b32 %0, [%1], %2;" : "=r"(old) : "l"(addr), "r"(val));
    return old;
}
AX_FN void membar_gl() { asm volatile("membar.gl;"); }
AX_FN void sync_warp(u32 mask = 0xffffffffu) { asm volatile("bar.warp.sync %0;" :: "r"(mask) : "memory"); }
AX_FN u32 warp_add_u32(u32 val, u32 mask = 0xffffffffu) {
    u32 sum;
    asm volatile("bar.warp.sync %2; redux.sync.add.u32 %0, %1, %2;" : "=r"(sum) : "r"(val), "r"(mask));
    return sum;
}
AX_FN u32 warp_or_u32(u32 val, u32 mask = 0xffffffffu) {
    u32 out;
    asm volatile("bar.warp.sync %2; redux.sync.or.b32 %0, %1, %2;" : "=r"(out) : "r"(val), "r"(mask));
    return out;
}
AX_FN u32 warp_shfl_u32(u32 val, u32 src_lane, u32 mask = 0xffffffffu) {
    u32 out;
    asm volatile("shfl.sync.idx.b32 %0, %1, %2, 31, %3;" : "=r"(out) : "r"(val), "r"(src_lane), "r"(mask));
    return out;
}

// Lock-free GPU Slab Allocator (32-bit slab IDs — zero integer division in probe loop!)
AX_FN u32 alloc_slab(u32 *bitmap, u32 max_slabs, u32 hint) {
    u32 nwords = (max_slabs + 31u) >> 5;
    if (nwords == 0u) return INVALID_SLAB;
    u32 w = u32((u64(hint) * u64(nwords)) >> 32);
    for (u32 step = 0u; step < nwords; ++step) {
        u32 cur = bitmap[w];
        if (cur != 0xffffffffu) {
            u32 inv = ~cur;
            while (inv) {
                u32 bit = u32(__builtin_ctz(inv));
                u32 slot = (w << 5) | bit;
                if (slot >= max_slabs) break;
                u32 mask = 1u << bit;
                u32 old = atomic_or_u32(bitmap + w, mask);
                if ((old & mask) == 0u) return slot;
                inv = ~old;
            }
        }
        if (++w == nwords) w = 0u;
    }
    return INVALID_SLAB;
}

AX_FN void free_slab(u32 *bitmap, u32 slot) {
    if (slot == INVALID_SLAB) return;
    atomic_and_u32(bitmap + (slot >> 5), ~(1u << (slot & 31u)));
}

AX_FN float rand_unit(u32 &rng) {
    rng = mix(rng + 0x9e3779b9u);
    return float(rng & 0x00ffffffu) * (1.0f / 16777216.0f);
}

AX_FN i8 rand_i8(u32 &rng, i32 lo, i32 hi) {
    rng = mix(rng + 0x7f4a7c15u);
    u32 span = u32(hi - lo + 1);
    return i8(lo + i32(rng % span));
}

AX_FN CARule make_rule(u8 ms, u8 mtk, i8 c0min, i8 c0max, i8 c1min, i8 c1max, u8 op, u8 dir, u8 a, u8 b,
                       i8 p0, i8 p1, u8 csel, u8 spri, u16 tag) {
    CARule r{};
    r.match_state = ms; r.match_tk = mtk;
    r.chem_min[0] = c0min; r.chem_min[1] = c1min;
    r.chem_max[0] = c0max; r.chem_max[1] = c1max;
    r.opcode = op; r.dir_mask = dir; r.arg_a = a; r.arg_b = b;
    r.param0 = p0; r.param1 = p1; r.chem_sel = csel; r.stage_pri = spri; r.tag_bits = tag;
    return r;
}

// ---------------------------------------------------------------------------
// Minimal Primitive Multicellular Seed Generator (Pure Emergence — AGENTS.md!)
// ---------------------------------------------------------------------------
// ZERO pre-designed mammal brains, ZERO 12-layer cortical blueprints, ZERO
// fine-tuned placode stencils. Every founder begins as a tiny primitive
// 1-3 layer larva (~20-45 cells) with ~22 simple mutable cellular rules and
// completely randomized plasticity LUTs & biophysical parameters — free to
// evolve any body plan, any brain depth (1..64 layers), any signaling/learning
// rules, and any nervous system architecture from scratch!
// ---------------------------------------------------------------------------
AX_FN void make_founder_dna_into(GenesisDNA &d, u32 seed) {
    u32 *dw = reinterpret_cast<u32 *>(&d);
    for (u32 i = 0u; i < sizeof(GenesisDNA) / 4u; ++i) dw[i] = 0u;
    u32 r = mix(seed ^ 0x517cc1b7u);
    u32 nr = 0u;

    // 1. Minimal Morphogen Signaling (2 rules)
    d.rules[nr++] = make_rule(0u, 0u, -120, 120, -120, 120, OP_SIGNAL, 0u, 1u, 0u,
                              rand_i8(r, 16, 36), 0, 0x10u, 1u, 0x0001u);
    d.rules[nr++] = make_rule(2u, 0u, -120, 120, -120, 120, OP_SIGNAL, 0u, 3u, 0u,
                              rand_i8(r, 18, 42), 0, 0x31u, 2u, 0x0003u);

    // 2. Minimal Cell Division Rules (zygote -> anterior/posterior body + optional +z layer bud)
    d.rules[nr++] = make_rule(0u, 1u, -120, 120, -120, 120, OP_MITOSIS, 0x48u, 1u, 2u,
                              rand_i8(r, 4, 7), rand_i8(r, 16, 32), 0x10u, 6u, 0x0002u);
    d.rules[nr++] = make_rule(1u, 1u, -120, 120, -120, 120, OP_MITOSIS, 0x47u, 1u, 3u,
                              rand_i8(r, 2, 5), rand_i8(r, -28, -10), 0x10u, 5u, 0x0004u);
    d.rules[nr++] = make_rule(2u, 1u, -120, 120, -120, 120, OP_MITOSIS, 0x5bu, 2u, 4u,
                              rand_i8(r, 3, 6), rand_i8(r, 8, 24), 0x21u, 5u, 0x0013u);
    d.rules[nr++] = make_rule(4u, 1u, -120, 120, -120, 120, OP_MITOSIS, 0x5fu, 4u, 4u,
                              rand_i8(r, 2, 5), rand_i8(r, -12, 16), 0x31u, 4u, 0x0027u);

    // 3. Minimal Coarse Cell Differentiation (wide overlapping ranges — evolution sculpts anatomy!)
    // Anterior sensory cells (EYE / EAR / CHEM)
    d.rules[nr++] = make_rule(2u, 1u, 4, 127, -120, 127, OP_DIFF, 0u, TK_EYE, 0u, 0, 0, 0x21u, 7u, 0x0011u);
    d.rules[nr++] = make_rule(2u, 1u, -120, 127, 10, 127, OP_DIFF, 0u, TK_EAR, 0u, 0, 0, 0x21u, 8u, 0x0012u);
    d.rules[nr++] = make_rule(2u, 1u, 6, 127, -120, 6, OP_DIFF, 0u, TK_CHEM, 0u, 0, 0, 0x21u, 9u, 0x0014u);
    // Internal / central spiking neurons (EXC, PV, SST, MOD) with randomized cell-intrinsic tau/STF flags
    d.rules[nr++] = make_rule(4u, 1u, -120, 127, -120, 127, OP_DIFF, 0u, TK_NEU_EXC, u8(mix(r += 7u) & 3u), 0, 0, 0x21u, 5u, 0x0021u);
    d.rules[nr++] = make_rule(4u, 1u, 18, 127, 6, 127, OP_DIFF, 0u, TK_NEU_PV, u8(mix(r += 11u) & 3u), 0, 0, 0x21u, 7u, 0x0025u);
    d.rules[nr++] = make_rule(4u, 1u, -120, -14, 6, 127, OP_DIFF, 0u, TK_NEU_SST, u8(mix(r += 13u) & 3u), 0, 0, 0x21u, 7u, 0x0025u);
    d.rules[nr++] = make_rule(4u, 1u, -10, 10, -10, 10, OP_DIFF, 0u, TK_NEU_MOD, u8(mix(r += 17u) & 3u), 0, 0, 0x21u, 8u, 0x0029u);
    // Trunk effectors (MUSCLE, GRASP, GLAND, STRUCT)
    d.rules[nr++] = make_rule(3u, 1u, -120, 127, -120, 127, OP_DIFF, 0u, TK_MUSCLE, 0u, 0, 0, 0x21u, 6u, 0x0041u);
    d.rules[nr++] = make_rule(1u, 1u, -120, 127, -120, 12, OP_DIFF, 0u, TK_GRASP, 0u, 0, 0, 0x21u, 7u, 0x0042u);
    d.rules[nr++] = make_rule(1u, 1u, -120, 127, 8, 127, OP_DIFF, 0u, TK_GLAND, 0u, 0, 0, 0x21u, 8u, 0x0044u);
    d.rules[nr++] = make_rule(3u, 1u, -120, -18, 14, 127, OP_DIFF, 0u, TK_STRUCT, 0u, 0, 0, 0x21u, 7u, 0x0048u);

    // 4. Minimal Generic 3D Crawling Axon Growth Cones (4 rules — sensor->neuron, neuron->neuron, neuron->effector, inh/mod->neuron)
    auto add_cone = [&](u8 mtk, u8 tgt, i32 p0_lo, i32 p0_hi, u8 csel, u16 tag) {
        u8 ab = u8(mix(r += 19u) & 0x3fu);
        i8 p0 = rand_i8(r, p0_lo, p0_hi);
        i8 p1 = rand_i8(r, -24, 24);
        u8 sp = u8((mix(r += 23u) & 0xc0u) | 6u);
        d.rules[nr++] = make_rule(0xffu, mtk, -120, 127, -120, 127, OP_GROWTH_CONE, 0xbfu, tgt, ab, p0, p1, csel, sp, tag);
    };
    add_cone(2u, 1u, 24, 52, 0x31u, 0x0020u);
    add_cone(3u, 1u, 18, 46, 0x23u, 0x0020u);
    add_cone(3u, 2u, 24, 52, 0x13u, 0x0040u);
    add_cone(4u, 1u, 20, 48, 0x21u, 0x0020u);

    // 5. Three Completely Random Exploratory Rules for High Gen-1 Standing Variance!
    for (u32 ex = 0; ex < 3u && nr < MAX_DNA_RULES; ++ex) {
        u8 op = u8(mix(r += 53u) % 4u);
        u8 a = (op == OP_DIFF) ? u8(TK_STRUCT + (mix(r += 11u) % (TK_TYPES - TK_STRUCT)))
               : ((op == OP_MITOSIS) ? u8(mix(r += 13u) & 7u) : u8(mix(r += 17u) & 3u));
        u8 r_ms = u8(mix(r += 23u) & 7u);
        u8 r_mtk = u8(mix(r += 29u) % 5u);
        i8 r_c0min = rand_i8(r, -90, 20), r_c0max = rand_i8(r, 20, 120);
        i8 r_c1min = rand_i8(r, -90, 20), r_c1max = rand_i8(r, 20, 120);
        u8 r_dir = u8(mix(r += 31u) & 0xffu);
        u8 r_b = u8(mix(r += 41u) & 0x3fu);
        i8 r_p0 = rand_i8(r, -40, 48), r_p1 = rand_i8(r, -32, 32);
        u8 r_csel = u8(mix(r += 43u) & 0x33u);
        u8 r_spri = u8(mix(r += 47u) & 0xffu);
        u16 r_tag = u16(mix(r += 59u) & 0x007fu);
        d.rules[nr++] = make_rule(r_ms, r_mtk, r_c0min, r_c0max, r_c1min, r_c1max,
                                  op, r_dir, a, r_b, r_p0, r_p1, r_csel, r_spri, r_tag);
    }

    // Generous standing genetic variation across all rules!
    for (u32 i = 0; i < nr; ++i) {
        d.rules[i].chem_min[0] = i8(clamp_i32(i32(d.rules[i].chem_min[0]) + i32(rand_i8(r, -16, 16)), -125, 120));
        d.rules[i].chem_max[0] = i8(clamp_i32(i32(d.rules[i].chem_max[0]) + i32(rand_i8(r, -16, 16)), -120, 127));
        d.rules[i].param0 = i8(clamp_i32(i32(d.rules[i].param0) + i32(rand_i8(r, -10, 10)), -120, 120));
    }

    // 100% randomized plasticity LUTs & biophysical parameters — ZERO pre-designed learning laws!
    for (u32 i = 0; i < 4u; ++i) d.plast_lut[i] = mix(r += 0x85ebca6bu);
    for (u32 i = 0; i < 12u; ++i) d.bio_params[i] = rand_i8(r, -64, 64);
    d.num_rules = u8(nr);
    d.max_layers_gene = u8(2u + (mix(r += 91u) & 1u)); // Minimal 2-3 layers at Gen 1 — free to evolve up to 64 layers!
    d.birth_steps = u8(8u + (mix(r += 97u) % 3u));     // Minimal 8-10 developmental steps — free to evolve 6..36!
    d.adult_steps = u8(1u + (mix(r += 101u) & 1u));    // Minimal 1-2 adult maturation steps — free to evolve 1..6!
}

// ---------------------------------------------------------------------------
// Biologically Realistic In-Place CA-Rulebook Mutation, Crossover & Gene Duplication!
// Writes directly to global `out` (ZERO 1.5 KiB local stack allocation in body_ecology!)
// ---------------------------------------------------------------------------
AX_FN void mutate_dna_into(GenesisDNA &out, const GenesisDNA &pa, const GenesisDNA &pb, u32 seed, bool crossover) {
    u32 r = mix(seed ^ 0xa5a55a5au);
    u32 na = clamp_i32(i32(pa.num_rules), 6, i32(MAX_DNA_RULES));
    u32 nb = clamp_i32(i32(pb.num_rules), 6, i32(MAX_DNA_RULES));
    // Clean 2-point block crossover preserves linked multi-rule cortical modules!
    u32 cut_a = crossover ? u32((u64(mix(r += 31u)) * u64(na)) >> 32) : na;
    u32 cut_b = crossover ? u32((u64(mix(r += 37u)) * u64(na)) >> 32) : na;
    if (cut_a > cut_b) { u32 t = cut_a; cut_a = cut_b; cut_b = t; }
    bool cross_meta = crossover && ((r & 1u) != 0u);
    // Biological DNA proofreading scaling (eliminates Eigen's Error Catastrophe at 48..96 rules!):
    // Keeps expected rule mutations per birth constant at ~2.0 rules regardless of genome size!
    u32 mut_thr = u32(clamp_i32(i32((512u + (na >> 1)) / na), 4, 32));

    for (u32 i = 0u; i < na; ++i) {
        CARule rl = (i >= cut_a && i < cut_b && i < nb) ? pb.rules[i] : pa.rules[i];
        r = mix(r + i * 131u + 13u);
        if ((r & 255u) < mut_thr) {
            u32 b = (r >> 8) & 15u;
            u32 r2 = mix(r ^ 0x517cc1b7u);
            if (b == 0u) {
                rl.match_state ^= u8(1u << (r2 & 7u));
            } else if (b == 1u) {
                // Broad classes and individual tissue kinds share this byte.
                rl.match_tk ^= u8(1u << (r2 & 7u));
            } else if (b == 2u) {
                rl.chem_min[0] = i8(clamp_i32(i32(rl.chem_min[0]) + i32((r2 & 15u)) - 7, -124, 124));
            } else if (b == 3u) {
                rl.chem_max[0] = i8(clamp_i32(i32(rl.chem_max[0]) + i32((r2 & 15u)) - 7, -124, 124));
            } else if (b == 4u) {
                rl.chem_min[1] = i8(clamp_i32(i32(rl.chem_min[1]) + i32((r2 & 15u)) - 7, -124, 124));
            } else if (b == 5u) {
                rl.chem_max[1] = i8(clamp_i32(i32(rl.chem_max[1]) + i32((r2 & 15u)) - 7, -124, 124));
            } else if (b == 6u) {
                if ((r2 & 3u) == 0u) rl.opcode = u8(u32((u64(mix(r2 + 17u)) * 5ull) >> 32));
            } else if (b == 7u) {
                rl.dir_mask ^= u8(1u << (r2 & 7u));
            } else if (b == 8u) {
                if (rl.opcode == OP_DIFF) rl.arg_a = u8(TK_STRUCT + u32((u64(r2) * u64(TK_TYPES - TK_STRUCT)) >> 32));
                else rl.arg_a ^= u8(1u << (r2 & 7u));
            } else if (b == 9u) {
                rl.arg_b ^= u8(1u << (r2 & 7u));
            } else if (b == 10u) {
                rl.param0 = i8(clamp_i32(i32(rl.param0) + i32((r2 & 15u)) - 7, -124, 124));
            } else if (b == 11u) {
                rl.param1 = i8(clamp_i32(i32(rl.param1) + i32((r2 & 15u)) - 7, -124, 124));
            } else if (b == 12u) {
                rl.chem_sel ^= u8(1u << (r2 & 7u));
            } else if (b == 13u) {
                rl.stage_pri ^= u8(1u << (r2 & 7u));
            } else {
                rl.tag_bits ^= u16(1u << (r2 & 15u));
            }
            if (rl.chem_min[0] > rl.chem_max[0]) { i8 t = rl.chem_min[0]; rl.chem_min[0] = rl.chem_max[0]; rl.chem_max[0] = t; }
            if (rl.chem_min[1] > rl.chem_max[1]) { i8 t = rl.chem_min[1]; rl.chem_min[1] = rl.chem_max[1]; rl.chem_max[1] = t; }
        }
        out.rules[i] = rl;
    }

    #pragma unroll
    for (u32 i = 0u; i < 4u; ++i) {
        u32 lv = (cross_meta && i >= 2u) ? pb.plast_lut[i] : pa.plast_lut[i];
        r = mix(r + 997u);
        if ((r & 31u) < 4u) lv ^= (1u << ((r >> 8) & 31u));
        out.plast_lut[i] = lv;
    }
    for (u32 i = 0u; i < 12u; ++i) {
        i32 bv = i32((cross_meta && i >= 6u) ? pb.bio_params[i] : pa.bio_params[i]);
        r = mix(r + 313u);
        if ((r & 63u) < 4u) bv = clamp_i32(bv + i32((r >> 8) & 15u) - 7, -120, 120);
        out.bio_params[i] = i8(bv);
    }

    // Rule duplication, divergence and deletion inside the finite rulebook.
    u32 groll = mix(r ^ 0x4cf5ad43u) & 255u;
    if (groll < 20u && na < MAX_DNA_RULES) {
        u32 src = u32((u64(mix(r + 7u)) * u64(na)) >> 32);
        CARule dup = out.rules[src];
        dup.chem_min[0] = i8(clamp_i32(i32(dup.chem_min[0]) + i32(r & 15u) - 7, -124, 120));
        dup.chem_max[0] = i8(clamp_i32(i32(dup.chem_max[0]) + i32((r >> 4) & 15u) - 7, -120, 124));
        if (dup.opcode == OP_DIFF && ((r >> 8) & 3u) == 0u)
            dup.arg_a = u8(TK_STRUCT + u32((u64(mix(r + 23u)) * u64(TK_TYPES - TK_STRUCT)) >> 32));
        else if (dup.opcode == OP_MITOSIS && ((r >> 8) & 3u) == 0u)
            dup.arg_b = u8((dup.arg_b + 1u) & 15u);
        dup.tag_bits ^= u16(1u << ((r >> 14) & 7u));
        out.rules[na++] = dup;
    } else if (groll >= 242u && na > 8u) {
        u32 del = u32((u64(mix(r + 11u)) * u64(na)) >> 32);
        out.rules[del] = out.rules[--na];
    }
    out.num_rules = u8(na);

    // Tissue Depth Layer Gene Duplication / Pruning (1..MAX_LAYERS_PER_CREATURE = up to 16,384 cells!)
    u32 lroll = mix(r ^ 0x9e3779b9u) & 255u;
    u32 ml = clamp_i32(i32(pa.max_layers_gene), 1, i32(MAX_LAYERS_PER_CREATURE));
    if (lroll < 22u && ml < MAX_LAYERS_PER_CREATURE) ++ml;
    else if (lroll >= 244u && ml > 1u) --ml;
    out.max_layers_gene = u8(ml);

    i32 bs = clamp_i32(i32(pa.birth_steps), MIN_BIRTH_STEPS, MAX_BIRTH_STEPS);
    if ((lroll & 15u) == 1u) bs = clamp_i32(bs + ((lroll & 128u) ? 1 : -1), MIN_BIRTH_STEPS, MAX_BIRTH_STEPS);
    out.birth_steps = u8(bs);
    i32 as = i32(pa.adult_steps);
    if ((lroll & 63u) == 2u) as = clamp_i32(as + ((lroll & 128u) ? 1 : -1), 1, 6);
    out.adult_steps = u8(as);
}

// Precompute 13-bit TissueKind match mask once per rule (eliminates % 13 division inside hot CA/wire loops!)
AX_FN u16 rule_tk_mask(u8 mtk) {
    if (mtk == 0u) return u16(0x1ffeu); // Any non-empty cell (TK_STEM..TK_NEU_MOD)
    if (mtk == 1u) return u16(1u << TK_STEM);
    if (mtk == 2u) return u16((1u << TK_EYE) | (1u << TK_CHEM) | (1u << TK_EAR));
    if (mtk == 3u) return u16((1u << TK_NEU_EXC) | (1u << TK_NEU_PV) | (1u << TK_NEU_SST) | (1u << TK_NEU_MOD));
    if (mtk == 4u) return u16((1u << TK_NEU_PV) | (1u << TK_NEU_SST) | (1u << TK_NEU_MOD));
    u32 k = u32(mtk - 5u) % TK_TYPES;
    return (k > 0u) ? u16(1u << k) : u16(0u);
}

AX_FN bool rule_stage_ok(const CARule &r, u32 stage_flag) {
    u32 stg = (r.stage_pri >> 4) & 3u;
    if (stg == 1u && stage_flag != 0u) return false;
    if (stg == 2u && stage_flag == 0u) return false;
    return true;
}

// Fast register-hoisted rule match (zero % 13 division, zero repeated 64-bit tissue unpacking, stage pre-filtered!)
AX_FN bool rule_matches_fast(const CARule &r, u16 tkm, u16 tk_bit, u8 st, i32 m0, i32 m1, i32 m2, i32 m3) {
    if ((tkm & tk_bit) == 0u) return false;
    if (r.match_state < 16u && st != r.match_state) return false;
    u32 c0 = r.chem_sel & 3u;
    i32 v0 = (c0 == 0u) ? m0 : (c0 == 1u ? m1 : (c0 == 2u ? m2 : m3));
    if (v0 < i32(r.chem_min[0]) || v0 > i32(r.chem_max[0])) return false;
    u32 c1 = (r.chem_sel >> 4) & 3u;
    i32 v1 = (c1 == 0u) ? m0 : (c1 == 1u ? m1 : (c1 == 2u ? m2 : m3));
    return (v1 >= i32(r.chem_min[1]) && v1 <= i32(r.chem_max[1]));
}

// ---------------------------------------------------------------------------
// 100% UNIFORM CELLULAR-AUTOMATA BODY + BRAIN MORPHOGENESIS & GROWTH CONES!
// ---------------------------------------------------------------------------
// ZERO layer-index specialization, ZERO forced E/I ratios, ZERO hardcoded
// brain nuclei or vocal/motor homing. Every layer 0..63 runs the exact same
// local CA-GRN physics and 3D morphogen-guided axon growth cones.
// Split into 3 composable stages with kernel-scoped shared memory structs so
// LLVM never merges shared allocations across kernels (~6.1 KiB / ~23.8 KiB)!
// ---------------------------------------------------------------------------
// A warp requests only the number of actual divisions. A partial grant goes to
// a rotating subset of the proposing lanes. Tissue and energy are reserved once per embryo.
AX_FN bool fund_division(u32 &remaining, bool proposed, u32 phase) {
    u32 mask = warp_ballot(proposed);
    if (!mask) return false;
    u32 granted = 0u;
    if (lane_id() == 0u) {
        u32 requested = popc_u32(mask);
        u32 before = atomic_add_gen_u32(&remaining, 0u);
        while (before) {
            granted = min_u32(before, requested);
            u32 observed;
            asm volatile("atom.cas.b32 %0, [%1], %2, %3;" : "=r"(observed)
                         : "l"(&remaining), "r"(before), "r"(before - granted) : "memory");
            if (observed == before) break;
            before = observed;
            granted = 0u;
        }
    }
    granted = warp_shfl_u32(granted, 0u);
    if (granted == popc_u32(mask)) return proposed;
    u32 offset = phase & 31u;
    u32 order = __builtin_rotateright32(mask, offset);
    u32 rank = (lane_id() - offset) & 31u;
    return proposed && popc_u32(order & ((1u << rank) - 1u)) < granted;
}

struct GrowSmem {
    u32 available_cells, initial_cells, lost_cells, tile;
    float mineral_drawn;
    CARule rules[MAX_DNA_RULES];
    u64 tis[TISSUE_CELLS];
    u64 nxt[TISSUE_CELLS];
    u32 bud_flag;
    u32 just_alloc;
    u32 new_slab;
    u32 warp_h[8];
    u32 cr_slabs[MAX_LAYERS_PER_CREATURE];
    u32 tz_room;
    u16 rule_tkm[MAX_DNA_RULES];
    u8 sig_idx[MAX_DNA_RULES];
    u8 apop_idx[MAX_DNA_RULES];
    u8 diff_idx[MAX_DNA_RULES];
    u8 mit_idx[MAX_DNA_RULES];
    u8 bud_idx[MAX_DNA_RULES];
    u32 op_cnt[6]; // [0]=sig [1]=apop [2]=diff [3]=mit_h [4]=bud_z [5]=cone
    u32 tgt_lo;
    u32 tgt_hi;
};

struct WireSmem {
    CARule rules[MAX_DNA_RULES];
    u64 tis[TISSUE_CELLS];
    u64 nxt[TISSUE_CELLS];
    u32 in_cnt[TISSUE_CELLS];
    u32 in_syn[TISSUE_CELLS * SYN_PER_STRIPE];
    u32 t_state[TISSUE_CELLS]; // bits 0..7: t_my_c, bit 8: t_can_recv, bits 9..12: my_st_idx, bits 13..21: my_exc_syn_tot, bits 22..31: cones_landed
    u32 cr_slabs[MAX_LAYERS_PER_CREATURE];
    u16 l_nact[MAX_LAYERS_PER_CREATURE];
    u32 t_lss[MAX_STRIPES_PER_LAYER];
    u16 rule_tkm[MAX_DNA_RULES];
    u8 cone_idx[MAX_DNA_RULES];
    u8 sz_cones[MAX_DNA_RULES];
    u32 ctrl[8]; // [0]=n_cone [1]=cone_z_mask [2]=tz_room [3]=need_slab [4]=n_sz_c [5]=pass_mask [6]=sz_tk_mask [7]=tz_has_eff
};

struct FinishSmem {
    u32 cr_slabs[MAX_LAYERS_PER_CREATURE];
    u16 l_nact[MAX_LAYERS_PER_CREATURE];
    u32 in_cnt[TISSUE_CELLS];
    u32 tk_cnt[TK_TYPES];
    u32 surface_cnt[TK_TYPES];
    u32 stat_u[8];
    float stat_f[9];
    u32 warp_h[8];
    u32 scratch[896];
};

union TraceSmem {
    GrowSmem g;
    WireSmem w;
    FinishSmem f;
};

AX_FN void develop_grow_organism(const GenesisDNA &dna, BodyPhenotype &body, CreatureState &cr,
                                 TissuePool pool, bool is_maturation, DevSnapshots *snap_out, u32 dev_seed,
                                 const WorldBuffers &medium, GrowSmem &sm, u32 &out_final_L, u64 &out_tgt_mask, bool &out_has_cones) {
    u32 tid = tid_x();
    u32 ux = tid & 15u;
    u32 uy = tid >> 4;

    auto &s_rules = sm.rules;
    auto &s_tis = sm.tis;
    auto &s_nxt = sm.nxt;
    auto &s_bud_flag = sm.bud_flag;
    auto &s_just_alloc = sm.just_alloc;
    auto &s_new_slab = sm.new_slab;
    auto &s_warp_h = sm.warp_h;
    auto &s_cr_slabs = sm.cr_slabs;
    auto &s_tz_room = sm.tz_room;
    auto &s_rule_tkm = sm.rule_tkm;
    auto &s_sig_idx = sm.sig_idx;
    auto &s_apop_idx = sm.apop_idx;
    auto &s_diff_idx = sm.diff_idx;
    auto &s_mit_idx = sm.mit_idx;
    auto &s_bud_idx = sm.bud_idx;
    auto &s_op_cnt = sm.op_cnt;
    auto &s_tgt_lo = sm.tgt_lo;
    auto &s_tgt_hi = sm.tgt_hi;

    out_final_L = 0u;
    out_tgt_mask = 0ull;
    out_has_cones = false;

    u32 n_rules = min_u32(u32(dna.num_rules), MAX_DNA_RULES);
    u32 stage_flag = is_maturation ? 1u : 0u;
    if (tid < n_rules) {
        s_rules[tid] = dna.rules[tid];
        s_rule_tkm[tid] = rule_tk_mask(s_rules[tid].match_tk);
    }
    bool bilateral = (dna.bio_params[7] >= 0);
    u32 max_layers = clamp_i32(i32(dna.max_layers_gene), 1, i32(MAX_LAYERS_PER_CREATURE));
    if (!is_maturation && cr.layer_slabs[0] == INVALID_SLAB) return;
    sync_block();
    if (tid == 0u) {
        u32 capacity = u32(clampf(cr.atp / CELL_ASSEMBLY_ATP, 0.0f, float(max_layers * TISSUE_CELLS)));
        sm.tile = medium.chem ? ((u32(cr.y) & medium.mask_y) * medium.w + (u32(cr.x) & medium.mask_x)) : 0u;
        sm.mineral_drawn = medium.chem ? take_chem(medium.chem, sm.tile, 0u, float(capacity) * CELL_MATERIAL - cr.carry_a) : 0.0f;
        float stock;
        asm("add.rm.f32 %0, %1, %2;" : "=f"(stock) : "f"(cr.carry_a), "f"(sm.mineral_drawn));
        sm.initial_cells = min_u32(capacity, u32(stock / CELL_MATERIAL));
        sm.available_cells = sm.initial_cells - u32(!is_maturation && sm.initial_cells != 0u);
        sm.lost_cells = 0u;
        u32 n_s = 0u, n_a = 0u, n_d = 0u, n_m = 0u, n_b = 0u, n_c = 0u;
        for (u32 ri = 0; ri < n_rules; ++ri) {
            const CARule &rl = s_rules[ri];
            if (!rule_stage_ok(rl, stage_flag)) continue;
            u16 tkm = s_rule_tkm[ri];
            if (tkm == 0u) continue;
            u8 op = rl.opcode;
            if (op == OP_GROWTH_CONE) {
                ++n_c;
            } else if (op == OP_DIFF) {
                if ((tkm & u16(1u << TK_STEM)) != 0u) s_diff_idx[n_d++] = u8(ri);
            } else if (op == OP_MITOSIS) {
                if ((rl.dir_mask & 0x0fu) != 0u) s_mit_idx[n_m++] = u8(ri);
                if ((rl.dir_mask & 0x10u) != 0u) s_bud_idx[n_b++] = u8(ri);
            } else if (op == OP_APOPTOSIS) {
                s_apop_idx[n_a++] = u8(ri);
            } else {
                s_sig_idx[n_s++] = u8(ri);
            }
        }
        s_op_cnt[0] = n_s; s_op_cnt[1] = n_a; s_op_cnt[2] = n_d;
        s_op_cnt[3] = n_m; s_op_cnt[4] = n_b; s_op_cnt[5] = n_c;
        s_tgt_lo = 0u; s_tgt_hi = 0u;
    }
    sync_block();
    u32 n_sig = s_op_cnt[0], n_apop = s_op_cnt[1], n_diff = s_op_cnt[2];
    u32 n_mit = s_op_cnt[3], n_bud = s_op_cnt[4], n_cone = s_op_cnt[5];

    // 1. Initialize Single Zygote Seed (8, 8, layer 0) at Hatching, OR Inject Activity Morphogen on Maturation!
    if (!is_maturation) {
        u32 sl0 = cr.layer_slabs[0];
        if (tid == 0u) {
            for (u32 l = 1u; l < MAX_LAYERS_PER_CREATURE; ++l) cr.layer_slabs[l] = INVALID_SLAB;
            cr.num_layers = 1u;
            for (u32 st = 0; st < MAX_STRIPES_PER_LAYER; ++st)
                pool.layer_syn_slabs[u64(sl0) * MAX_STRIPES_PER_LAYER + st] = INVALID_SLAB;
            pool.layer_n_act[sl0] = 0u;
            pool.layer_active[sl0] = 0u;
            pool.layer_active_next[sl0] = 0u;
            body.cones_landed = 0u;
            body.total_synapses = 0u;
        }
        bool is_zygote = (ux == 8u && uy == 8u && sm.initial_cells != 0u);
        u64 zcell = is_zygote ? pack_tissue(TK_STEM, 0u, 14u, 0x0001u, 120, 0, 0, 32) : 0ull;
        pool.tissue[u64(sl0) * TISSUE_CELLS + tid] = zcell;
        pool.neurons[u64(sl0) * TISSUE_CELLS + tid] = 0ull;
        pool.spike_ring[u64(sl0) * TISSUE_CELLS + tid] = 0u;
        pool.spike_ring_next[u64(sl0) * TISSUE_CELLS + tid] = 0u;
        st_syn_quad(pool.cell_stripe_meta + u64(sl0) * TISSUE_CELLS + tid, 0u, 0u, 0u, 0u);
        pool.layer_pos_to_c[u64(sl0) * TISSUE_CELLS + tid] = 255u;
        if (snap_out) snap_out->step0[tid] = is_zygote ? TK_STEM : TK_EMPTY;
    } else {
        // Post-natal maturation: feed each cell's real recent spiking rate (ema) into morphogen channel 3!
        u32 cur_L = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
        for (u32 z = 0; z < cur_L; ++z) {
            u32 sl = cr.layer_slabs[z];
            if (sl == INVALID_SLAB) continue;
            u64 t = pool.tissue[u64(sl) * TISSUE_CELLS + tid];
            u8 tk_m = tis_kind(t);
            if (tk_m != TK_EMPTY) {
                u32 ema = 16u;
                if (tk_is_excitable(tk_m)) {
                    u8 c_m = pool.layer_pos_to_c[u64(sl) * TISSUE_CELLS + tid];
                    if (u32(c_m) < layer_nact_cnt(pool.layer_n_act[sl]))
                        ema = neu_ema(pool.neurons[u64(sl) * TISSUE_CELLS + c_m]);
                }
                i32 m3 = clamp_i32(tis_m(t, 3u) + (i32(ema) - 18), -124, 124);
                u8 bud = tis_budget(t);
                if (tk_m == TK_STEM && (bud & 0x0fu) < 6u) bud = u8((bud & 0xf0u) | ((bud & 0x0fu) + 4u));
                pool.tissue[u64(sl) * TISSUE_CELLS + tid] =
                    pack_tissue(tk_m, tis_state(t), bud, tis_tag(t),
                                i8(tis_m(t, 0u)), i8(tis_m(t, 1u)), i8(tis_m(t, 2u)), i8(m3));
            }
        }
    }
    sync_block();

    // 2. UNIFORM DISCRETE CA-GRN CELLULAR GROWTH (Identical Schedule & Rules Across ALL Layers 0..63!)
    // Supports up to 36 embryogenic steps so deep 16..64-layer cortices can bud freely (early-exits when converged)!
    u32 n_steps = is_maturation ? clamp_i32(i32(dna.adult_steps), 1, 6) : clamp_i32(i32(dna.birth_steps), MIN_BIRTH_STEPS, MAX_BIRTH_STEPS);
    u32 diff_start = is_maturation ? 1u : ((n_steps >= 4u) ? (n_steps - 3u) : 1u);

    for (u32 step = 0; step < n_steps; ++step) {
        if (tid == 0u) s_tz_room = 0u; // Reuse s_tz_room as step-level tissue-changed flag for early exit!
        sync_block();
        u32 cur_L = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
        for (u32 z = 0; z < cur_L; ++z) {
            u32 sl = cr.layer_slabs[z];
            if (sl == INVALID_SLAB) continue;
            u64 my_t = pool.tissue[u64(sl) * TISSUE_CELLS + tid];
            s_tis[tid] = my_t;
            s_nxt[tid] = my_t;
            if (tid == 0u) s_bud_flag = 0u;
            sync_block();

            u8 my_tk = tis_kind(my_t);
            u8 my_st = tis_state(my_t);
            u8 my_bud = tis_budget(my_t);
            u16 my_tag = tis_tag(my_t);
            i32 om0 = tis_m(my_t, 0u), om1 = tis_m(my_t, 1u), om2 = tis_m(my_t, 2u), om3 = tis_m(my_t, 3u);
            i32 m0 = om0, m1 = om1, m2 = om2, m3 = om3;

            // 4-neighbor horizontal morphogen diffusion across the 16x16 tissue lattice (zero .local arrays!)
            i32 nm0 = 0, nm1 = 0, nm2 = 0, nm3 = 0;
            u32 nbr_alive = 0u;
            u32 nbr_div = 0u;
            #pragma unroll
            for (u32 d = 0; d < 4u; ++d) {
                i32 nid = (d == 0u) ? ((ux + 1u < TISSUE_W) ? i32(tid + 1u) : -1)
                        : (d == 1u) ? ((ux > 0u) ? i32(tid - 1u) : -1)
                        : (d == 2u) ? ((uy + 1u < TISSUE_H) ? i32(tid + TISSUE_W) : -1)
                                    : ((uy > 0u) ? i32(tid - TISSUE_W) : -1);
                if (nid >= 0) {
                    u64 nt = s_tis[nid];
                    if (tis_kind(nt) != TK_EMPTY) {
                        ++nbr_alive;
                        if ((tis_budget(nt) & 0x0fu) > 0u) ++nbr_div;
                        nm0 += tis_m(nt, 0u); nm1 += tis_m(nt, 1u);
                        nm2 += tis_m(nt, 2u); nm3 += tis_m(nt, 3u);
                    }
                }
            }
            if (my_tk != TK_EMPTY || nbr_alive > 0u) {
                i32 ap_grad = (8 - i32(uy)) * 7;
                i32 ml_grad = (bilateral ? (i32(ux) < 8 ? (8 - i32(ux)) : (i32(ux) - 8)) : (i32(ux) - 8)) * 7;
                m0 = clamp_i32(m0 + ((nm0 - 4 * m0) >> 3) - (m0 >> 5), -124, 124);
                m1 = clamp_i32(m1 + ((nm1 - 4 * m1) >> 3) - (m1 >> 5), -124, 124);
                m2 = clamp_i32(m2 + ((nm2 - 4 * m2) >> 3) - (m2 >> 5), -124, 124);
                m3 = clamp_i32(m3 + ((nm3 - 4 * m3) >> 3) - (m3 >> 5), -124, 124);
                if (my_tk != TK_EMPTY) {
                    m1 = clamp_i32(m1 + (ap_grad >> 1), -124, 124);
                    m2 = clamp_i32(m2 + (ml_grad >> 1), -124, 124);
                }
            }

            bool wants_bud_z = false;
            u8 bud_child_st = my_st;
            u8 bud_child_bud = 6u;
            u16 bud_child_tag = my_tag;
            i32 bud_m1_shift = 0;
            bool can_divide = (step + 1u < n_steps);
            bool can_diff = (step >= diff_start) || ((my_bud & 0x0fu) <= 1u);
            u16 my_tk_bit = u16(1u << my_tk);

            if (my_tk != TK_EMPTY) {
                i32 best_diff_pri = -1;
                u8 new_tk = my_tk;
                u8 new_tau = my_bud;
                u16 new_tag = my_tag;
                bool do_apop = false;

                for (u32 k_s = 0; k_s < n_sig; ++k_s) {
                    u32 ri = s_sig_idx[k_s];
                    const CARule &rl = s_rules[ri];
                    if (!rule_matches_fast(rl, s_rule_tkm[ri], my_tk_bit, my_st, om0, om1, om2, om3)) continue;
                    u32 ch = rl.arg_a & 3u;
                    i32 dm = i32(rl.param0) >> 1;
                    if (ch == 0u) m0 = clamp_i32(m0 + dm, -124, 124);
                    else if (ch == 1u) m1 = clamp_i32(m1 + dm, -124, 124);
                    else if (ch == 2u) m2 = clamp_i32(m2 + dm, -124, 124);
                    else m3 = clamp_i32(m3 + dm, -124, 124);
                    new_tag |= rl.tag_bits;
                }
                if (n_apop > 0u && step >= diff_start + 1u && nbr_alive <= 2u) {
                    for (u32 k_a = 0; k_a < n_apop; ++k_a) {
                        u32 ri = s_apop_idx[k_a];
                        if (rule_matches_fast(s_rules[ri], s_rule_tkm[ri], my_tk_bit, my_st, om0, om1, om2, om3)) {
                            do_apop = true;
                            break;
                        }
                    }
                }
                if (my_tk == TK_STEM && can_diff && n_diff > 0u) {
                    for (u32 k_d = 0; k_d < n_diff; ++k_d) {
                        u32 ri = s_diff_idx[k_d];
                        const CARule &rl = s_rules[ri];
                        if (!rule_matches_fast(rl, s_rule_tkm[ri], my_tk_bit, my_st, om0, om1, om2, om3)) continue;
                        i32 pri = i32(rl.stage_pri & 15u);
                        if (pri >= best_diff_pri) {
                            best_diff_pri = pri;
                            new_tk = u8(clamp_i32(i32(rl.arg_a), TK_STRUCT, TK_TYPES - 1));
                            // Bits 4..7 of budget store DNA-evolved cell-intrinsic traits:
                            // bit 4 = slow_tau (membrane/apical/elig timescale), bit 5 = fast_plast (STF vs STD)!
                            new_tau = u8((my_bud & 0x0fu) | ((rl.arg_b & 0x0fu) << 4));
                            new_tag |= rl.tag_bits;
                        }
                    }
                }
                if (can_divide && n_bud > 0u && (my_bud & 0x0fu) > 0u && z + 1u < max_layers && step >= 1u) {
                    for (u32 k_b = 0; k_b < n_bud; ++k_b) {
                        u32 ri = s_bud_idx[k_b];
                        const CARule &rl = s_rules[ri];
                        if (!rule_matches_fast(rl, s_rule_tkm[ri], my_tk_bit, my_st, om0, om1, om2, om3)) continue;
                        wants_bud_z = true;
                        bud_child_st = rl.arg_b & 15u;
                        bud_child_bud = (rl.param0 > 0) ? u8(clamp_i32(i32(rl.param0 & 15), 2, 14))
                                                        : u8(max_u32(2u, u32(my_bud & 0x0fu)));
                        bud_child_tag = rl.tag_bits | 0x0020u;
                        bud_m1_shift = i32(rl.param1) >> 1;
                        break;
                    }
                }

                if (do_apop) {
                    s_nxt[tid] = 0ull;
                } else {
                    s_nxt[tid] = pack_tissue(new_tk, my_st, new_tau, new_tag, i8(m0), i8(m1), i8(m2), i8(m3));
                }
            } else if (can_divide && nbr_div > 0u && n_mit > 0u) {
                // Uniform pull-based horizontal mitosis strictly governed by DNA OP_MITOSIS rules!
                bool spawned = false;
                for (u32 d = 0; d < 4u; ++d) {
                    i32 nid = (d == 0u) ? ((ux + 1u < TISSUE_W) ? i32(tid + 1u) : -1)
                            : (d == 1u) ? ((ux > 0u) ? i32(tid - 1u) : -1)
                            : (d == 2u) ? ((uy + 1u < TISSUE_H) ? i32(tid + TISSUE_W) : -1)
                                        : ((uy > 0u) ? i32(tid - TISSUE_W) : -1);
                    if (nid < 0) continue;
                    u64 pt = s_tis[nid];
                    u8 ptk = tis_kind(pt);
                    if (ptk == TK_EMPTY || (tis_budget(pt) & 0x0fu) == 0u) continue;
                    u16 ptk_bit = u16(1u << ptk);
                    u8 pst = tis_state(pt);
                    i32 pm0 = tis_m(pt, 0u), pm1 = tis_m(pt, 1u), pm2 = tis_m(pt, 2u), pm3 = tis_m(pt, 3u);
                    u32 opp_bit = (d == 0u) ? 2u : (d == 1u ? 1u : (d == 2u ? 8u : 4u));
                    for (u32 k_m = 0; k_m < n_mit; ++k_m) {
                        u32 ri = s_mit_idx[k_m];
                        const CARule &rl = s_rules[ri];
                        if ((rl.dir_mask & opp_bit) == 0u) continue;
                        if (!rule_matches_fast(rl, s_rule_tkm[ri], ptk_bit, pst, pm0, pm1, pm2, pm3)) continue;
                        u8 child_st = rl.arg_b & 15u;
                        u8 child_bud = u8(clamp_i32(i32(tis_budget(pt) & 0x0fu) - 1, 0, 14));
                        if (rl.param0 > 0) child_bud = u8(min_u32(child_bud, u32(rl.param0 & 15)));
                        i8 cm0 = i8(clamp_i32(pm0 - 6, -124, 124));
                        i8 cm1 = i8(clamp_i32(pm1 + (i32(rl.param1) >> 1), -124, 124));
                        i8 cm2 = i8(clamp_i32(pm2 + ((d <= 1u) ? 10 : 0), -124, 124));
                        i8 cm3 = i8(clamp_i32(pm3 + ((rl.dir_mask & 0x10u) ? 8 : -4), -124, 124));
                        s_nxt[tid] = pack_tissue(TK_STEM, child_st, child_bud, tis_tag(pt) | rl.tag_bits, cm0, cm1, cm2, cm3);
                        spawned = true;
                        break;
                    }
                    if (spawned) break;
                }
            }
            // Update parent state/budget uniformly whenever it divided into an adjacent empty site
            u64 res = s_nxt[tid];
            bool had_empty_nbr = (nbr_alive < 4u);
            if (my_tk != TK_EMPTY && tis_kind(res) != TK_EMPTY && (my_bud & 0x0fu) > 0u && had_empty_nbr) {
                bool dec_ok = false;
                for (u32 k_m = 0; k_m < n_mit; ++k_m) {
                    u32 ri = s_mit_idx[k_m];
                    const CARule &rl = s_rules[ri];
                    if (rule_matches_fast(rl, s_rule_tkm[ri], my_tk_bit, my_st, om0, om1, om2, om3)) {
                        u8 da_st = rl.arg_a & 15u;
                        u8 nbud = u8((tis_budget(res) & 0xf0u) | (u32(my_bud & 0x0fu) - 1u));
                        res = pack_tissue(tis_kind(res), da_st, nbud, tis_tag(res),
                                          i8(tis_m(res, 0u)), i8(tis_m(res, 1u)), i8(tis_m(res, 2u)), i8(tis_m(res, 3u)));
                        dec_ok = true;
                        break;
                    }
                }
                if (!dec_ok && n_bud > 0u) {
                    for (u32 k_b = 0; k_b < n_bud; ++k_b) {
                        u32 ri = s_bud_idx[k_b];
                        const CARule &rl = s_rules[ri];
                        if ((rl.dir_mask & 0x0fu) != 0u) continue; // Already tested above!
                        if (rule_matches_fast(rl, s_rule_tkm[ri], my_tk_bit, my_st, om0, om1, om2, om3)) {
                            u8 da_st = rl.arg_a & 15u;
                            u8 nbud = u8((tis_budget(res) & 0xf0u) | (u32(my_bud & 0x0fu) - 1u));
                            res = pack_tissue(tis_kind(res), da_st, nbud, tis_tag(res),
                                              i8(tis_m(res, 0u)), i8(tis_m(res, 1u)), i8(tis_m(res, 2u)), i8(tis_m(res, 3u)));
                            break;
                        }
                    }
                }
            }
            if (bilateral) {
                s_nxt[tid] = res;
                sync_block();
                if (ux > 8u) {
                    u32 mir = uy * TISSUE_W + (16u - ux);
                    if (mir < TISSUE_CELLS) res = s_nxt[mir];
                }
            }

            bool birth = my_tk == TK_EMPTY && tis_kind(res) != TK_EMPTY;
            u32 losses = warp_ballot(my_tk != TK_EMPTY && tis_kind(res) == TK_EMPTY);
            if (losses && lane_id() == 0u) atomic_add_gen_u32(&sm.lost_cells, popc_u32(losses));
            u32 phase = dev_seed + 13u * step + 7u * z + (tid >> 5);
            bool funded = fund_division(sm.available_cells, birth, phase);
            if (birth && !funded) res = 0ull;
            wants_bud_z = wants_bud_z && tis_kind(res) != TK_EMPTY;

            // Left/Right spatial polarity tag (bit 8 = Left, bit 9 = Right)
            if (tis_kind(res) != TK_EMPTY) {
                u16 lr_tag = (tis_tag(res) & ~u16(0x0300u)) | (ux < 8u ? u16(0x0100u) : (ux > 8u ? u16(0x0200u) : u16(0u)));
                res = pack_tissue(tis_kind(res), tis_state(res), tis_budget(res), lr_tag,
                                  i8(tis_m(res, 0u)), i8(tis_m(res, 1u)), i8(tis_m(res, 2u)), i8(tis_m(res, 3u)));
            }
            if (res != my_t) pool.tissue[u64(sl) * TISSUE_CELLS + tid] = res;

            // Vertical Layer Budding (+z): Lock-free GPU slab allocation + radial migration across all embryogenic steps!
            if (warp_ballot(wants_bud_z) && lane_id() == 0u) {
                atomic_or_gen_u32(&s_bud_flag, 1u);
            }
            sync_block();

            bool budded_cell = false;
            if (s_bud_flag > 0u && z + 1u < max_layers) {
                if (tid == 0u) {
                    u32 nsl = cr.layer_slabs[z + 1u];
                    s_just_alloc = 0u;
                    if (nsl == INVALID_SLAB) {
                        nsl = alloc_slab(pool.layer_bitmap, pool.max_layers, dev_seed + z * 37u);
                        if (nsl != INVALID_SLAB) {
                            cr.layer_slabs[z + 1u] = nsl;
                            if (z + 2u > cr.num_layers) cr.num_layers = u16(z + 2u);
                            for (u32 st = 0; st < MAX_STRIPES_PER_LAYER; ++st)
                                pool.layer_syn_slabs[u64(nsl) * MAX_STRIPES_PER_LAYER + st] = INVALID_SLAB;
                            pool.layer_n_act[nsl] = 0u;
                            pool.layer_active[nsl] = 0u;
                            pool.layer_active_next[nsl] = 0u;
                            s_just_alloc = 1u;
                        }
                    }
                    s_new_slab = nsl;
                }
                sync_block();
                u32 nsl = s_new_slab;
                if (nsl != INVALID_SLAB) {
                    if (s_just_alloc) {
                        pool.tissue[u64(nsl) * TISSUE_CELLS + tid] = 0ull;
                        pool.neurons[u64(nsl) * TISSUE_CELLS + tid] = 0ull;
                        pool.spike_ring[u64(nsl) * TISSUE_CELLS + tid] = 0u;
                        pool.spike_ring_next[u64(nsl) * TISSUE_CELLS + tid] = 0u;
                        st_syn_quad(pool.cell_stripe_meta + u64(nsl) * TISSUE_CELLS + tid, 0u, 0u, 0u, 0u);
                        pool.layer_pos_to_c[u64(nsl) * TISSUE_CELLS + tid] = 255u;
                    }
                    u64 existing = pool.tissue[u64(nsl) * TISSUE_CELLS + tid];
                    if (fund_division(sm.available_cells, tis_kind(existing) == TK_EMPTY && wants_bud_z, phase + 17u)) {
                        u64 child_z = pack_tissue(TK_STEM, bud_child_st, bud_child_bud, bud_child_tag,
                                                  i8(clamp_i32(m0, -124, 124)),
                                                  i8(clamp_i32(m1 + bud_m1_shift, -124, 124)),
                                                  i8(clamp_i32(m2, -124, 124)),
                                                  i8(clamp_i32(m3 + 12, -124, 124)));
                        pool.tissue[u64(nsl) * TISSUE_CELLS + tid] = child_z;
                        budded_cell = true;
                    }
                }
                sync_block();
            }

            if (snap_out && z == 0u) {
                u8 st_tk = tis_kind(res);
                if (step == 2u) snap_out->step3[tid] = st_tk;
                else if (step == 5u) snap_out->step6[tid] = st_tk;
                else if (step + 1u == n_steps) snap_out->step9[tid] = st_tk;
            }
            if (warp_ballot(res != my_t || budded_cell) && lane_id() == 0u) {
                atomic_or_gen_u32(&s_tz_room, 1u);
            }
        }
        sync_block();
        u32 step_chg = s_tz_room;
        sync_block();
        if (!snap_out && step_chg == 0u) {
            if (step > diff_start) break;
            if (step >= 5u && step + 1u < diff_start) step = diff_start - 1u; // Skip idle post-growth mitosis wait!
        }
    }

    sync_block();
    if (tid == 0u) {
        u32 divisions = sm.initial_cells - sm.available_cells;
        float used = float(divisions) * CELL_MATERIAL;
        float inherited = clampf(used, 0.0f, cr.carry_a);
        cr.carry_a -= inherited;
        cr.atp -= float(divisions) * CELL_ASSEMBLY_ATP;
        float returned = (sm.mineral_drawn - (used - inherited)) + float(sm.lost_cells) * CELL_MATERIAL;
        if (medium.chem) deposit_chem(medium, sm.tile, 0u, returned);
        else cr.carry_a += returned;
    }

    // 3. Prune Empty Deep Slabs, Assign Deterministic Compact Active Indices (0..n_act-1) & Init Neurons!
    if (tid < MAX_LAYERS_PER_CREATURE) s_cr_slabs[tid] = cr.layer_slabs[tid];
    sync_block();
    u32 final_L = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
    u32 live_L = 1u;
    for (u32 z = 0; z < final_L; ++z) {
        u32 sl = s_cr_slabs[z];
        if (sl == INVALID_SLAB) continue;
        u64 t = pool.tissue[u64(sl) * TISSUE_CELLS + tid];
        u8 tk = tis_kind(t);
        bool exc = tk_is_excitable(tk);
        u32 exc_bm = warp_ballot(exc);
        u32 w_off = popc_u32(exc_bm & ((1u << lane_id()) - 1u));
        if (lane_id() == 0u) s_warp_h[tid >> 5] = popc_u32(exc_bm);
        sync_block();
        if (tid == 0u) {
            u32 tot = 0u;
            #pragma unroll
            for (u32 w = 0; w < 8u; ++w) { u32 cnt = s_warp_h[w]; s_warp_h[w] = tot; tot += cnt; }
            s_bud_flag = tot;
        }
        sync_block();
        u32 tot_exc = s_bud_flag;
        if (z > 0u) {
            if (tot_exc == 0u && !__nvvm_bar0_or(tk != TK_EMPTY)) {
                if (tid == 0u) {
                    for (u32 st = 0; st < MAX_STRIPES_PER_LAYER; ++st) {
                        u32 ss = pool.layer_syn_slabs[u64(sl) * MAX_STRIPES_PER_LAYER + st];
                        if (ss != INVALID_SLAB) {
                            free_slab(pool.syn_bitmap, ss);
                            pool.layer_syn_slabs[u64(sl) * MAX_STRIPES_PER_LAYER + st] = INVALID_SLAB;
                        }
                    }
                    pool.layer_n_act[sl] = 0u;
                    pool.layer_active[sl] = 0u;
                    pool.layer_active_next[sl] = 0u;
                    free_slab(pool.layer_bitmap, sl);
                    cr.layer_slabs[z] = INVALID_SLAB;
                    s_cr_slabs[z] = INVALID_SLAB;
                }
                sync_block();
                continue;
            }
            live_L = z + 1u;
        }
        if (z == 0u) {
            body.surface[tid] = tk;
            if (snap_out) snap_out->step9[tid] = tk;
        }
        // Record target-layer presence (any neuron or effector) to build layer-parallel wire queue!
        u32 b_tgt = warp_ballot(tk_is_neuron(tk) || tk_is_effector(tk));
        if (lane_id() == 0u && b_tgt != 0u) {
            if (z < 32u) atomic_or_gen_u32(&s_tgt_lo, 1u << z);
            else atomic_or_gen_u32(&s_tgt_hi, 1u << (z - 32u));
        }
        // Pure DNA-evolved per-cell biophysical traits (from OP_DIFF arg_b — identical on every layer 0..63!)
        u32 slow_tau = (tis_budget(t) >> 4) & 1u;
        u32 fast_plast = (tis_budget(t) >> 5) & 1u;
        if (!is_maturation) {
            if (tid == 0u) {
                pool.layer_n_act[sl] = u16(tot_exc);
                pool.layer_active[sl] = 0u;
                pool.layer_active_next[sl] = 0u;
            }
            if (exc) {
                u32 c = s_warp_h[tid >> 5] + w_off;
                pool.layer_act_pos[u64(sl) * TISSUE_CELLS + c] = u8(tid);
                pool.layer_pos_to_c[u64(sl) * TISSUE_CELLS + tid] = u8(c);
                pool.neurons[u64(sl) * TISSUE_CELLS + c] = pack_neuron(0, 0, 0u, 0u, 16u, tk, 0u, 0u, slow_tau, fast_plast);
                pool.spike_ring[u64(sl) * TISSUE_CELLS + c] = 0u;
                pool.spike_ring_next[u64(sl) * TISSUE_CELLS + c] = 0u;
                st_syn_quad(pool.cell_stripe_meta + u64(sl) * TISSUE_CELLS + c, 0u, 0u, 0u, 0u);
            } else {
                pool.layer_pos_to_c[u64(sl) * TISSUE_CELLS + tid] = 255u;
            }
        } else {
            // Post-natal maturation: preserve EVERY existing compact index c; append newly differentiated cells at end!
            u32 old_n = layer_nact_cnt(pool.layer_n_act[sl]);
            u8 old_c = pool.layer_pos_to_c[u64(sl) * TISSUE_CELLS + tid];
            bool had_c = (u32(old_c) < old_n && pool.layer_act_pos[u64(sl) * TISSUE_CELLS + old_c] == u8(tid));
            if (had_c) {
                if (!exc) {
                    pool.neurons[u64(sl) * TISSUE_CELLS + old_c] = 0ull;
                    pool.spike_ring[u64(sl) * TISSUE_CELLS + old_c] = 0u;
                    pool.spike_ring_next[u64(sl) * TISSUE_CELLS + old_c] = 0u;
                } else {
                    u64 old_nw = pool.neurons[u64(sl) * TISSUE_CELLS + old_c];
                    if (neu_tk(old_nw) != tk) {
                        pool.neurons[u64(sl) * TISSUE_CELLS + old_c] = pack_neuron(0, 0, 0u, 0u, 16u, tk, 0u, 0u, slow_tau, fast_plast);
                        pool.spike_ring[u64(sl) * TISSUE_CELLS + old_c] = 0u;
                        pool.spike_ring_next[u64(sl) * TISSUE_CELLS + old_c] = 0u;
                    }
                }
            }
            bool need_new = (exc && !had_c);
            u32 nbm = warp_ballot(need_new);
            u32 nw_off = popc_u32(nbm & ((1u << lane_id()) - 1u));
            if (lane_id() == 0u) s_warp_h[tid >> 5] = popc_u32(nbm);
            sync_block();
            if (tid == 0u) {
                u32 tot_n = 0u;
                #pragma unroll
                for (u32 w = 0; w < 8u; ++w) { u32 cnt = s_warp_h[w]; s_warp_h[w] = tot_n; tot_n += cnt; }
                s_bud_flag = tot_n;
                u32 fin_n = min_u32(TISSUE_CELLS, old_n + tot_n);
                pool.layer_n_act[sl] = u16(fin_n);
            }
            sync_block();
            if (need_new) {
                u32 c = old_n + s_warp_h[tid >> 5] + nw_off;
                if (c < TISSUE_CELLS) {
                    pool.layer_act_pos[u64(sl) * TISSUE_CELLS + c] = u8(tid);
                    pool.layer_pos_to_c[u64(sl) * TISSUE_CELLS + tid] = u8(c);
                    pool.neurons[u64(sl) * TISSUE_CELLS + c] = pack_neuron(0, 0, 0u, 0u, 16u, tk, 0u, 0u, slow_tau, fast_plast);
                    pool.spike_ring[u64(sl) * TISSUE_CELLS + c] = 0u;
                    pool.spike_ring_next[u64(sl) * TISSUE_CELLS + c] = 0u;
                    st_syn_quad(pool.cell_stripe_meta + u64(sl) * TISSUE_CELLS + c, 0u, 0u, 0u, 0u);
                }
            }
        }
        sync_block();
    }
    if (tid == 0u) cr.num_layers = u16(live_L);
    sync_block();
    out_final_L = live_L;
    out_tgt_mask = u64(s_tgt_lo) | (u64(s_tgt_hi) << 32);
    out_has_cones = (n_cone > 0u);
}

// ---------------------------------------------------------------------------
// Stage 2: Layer-Parallel 256-Thread 3D Crawling Axon Growth Cones (1 CTA per target layer tz!)
// ---------------------------------------------------------------------------
AX_FN void develop_wire_target_layer(const GenesisDNA &dna, BodyPhenotype &body, const CreatureState &cr,
                                     TissuePool pool, u32 tz, bool is_maturation, u32 dev_seed, WireSmem &sm) {
    u32 tid = tid_x();
    u32 final_L = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
    if (tz >= final_L) return;
    u32 t_sl = cr.layer_slabs[tz];
    if (t_sl == INVALID_SLAB) return;

    auto &s_rules = sm.rules;
    auto &s_tis = sm.tis;
    auto &s_nxt = sm.nxt;
    auto &s_in_cnt = sm.in_cnt;
    auto &s_in_syn = sm.in_syn;
    auto &s_t_state = sm.t_state;
    auto &s_cr_slabs = sm.cr_slabs;
    auto &s_l_nact = sm.l_nact;
    auto &s_t_lss = sm.t_lss;
    auto &s_rule_tkm = sm.rule_tkm;
    auto &s_cone_idx = sm.cone_idx;
    auto &s_sz_cones = sm.sz_cones;
    auto &s_ctrl = sm.ctrl;

    u32 n_rules = min_u32(u32(dna.num_rules), MAX_DNA_RULES);
    u32 stage_flag = is_maturation ? 1u : 0u;
    if (tid < n_rules) {
        s_rules[tid] = dna.rules[tid];
        s_rule_tkm[tid] = rule_tk_mask(s_rules[tid].match_tk);
    }
    if (tid < final_L) {
        u32 sl = cr.layer_slabs[tid];
        s_cr_slabs[tid] = sl;
        s_l_nact[tid] = (sl != INVALID_SLAB) ? u16(layer_nact_cnt(pool.layer_n_act[sl])) : u16(0u);
    }
    if (tid < MAX_STRIPES_PER_LAYER) s_t_lss[tid] = pool.layer_syn_slabs[u64(t_sl) * MAX_STRIPES_PER_LAYER + tid];
    u64 t_my_word = ld_nc_u64(pool.tissue + u64(t_sl) * TISSUE_CELLS + tid);
    s_nxt[tid] = t_my_word;
    u8 t_my_tk = tis_kind(t_my_word);
    if (tid == 0u) s_ctrl[7] = 0u;
    sync_block();
    if (warp_ballot(tk_is_effector(t_my_tk)) && lane_id() == 0u) atomic_or_gen_u32(&s_ctrl[7], 1u);
    sync_block();

    if (tid == 0u) {
        bool tz_has_eff = (s_ctrl[7] != 0u);
        u32 n_c = 0u, czm = 0u;
        constexpr u16 SRC_OK_MASK = u16((1u << TK_EYE) | (1u << TK_CHEM) | (1u << TK_EAR) |
                                        (1u << TK_NEU_EXC) | (1u << TK_NEU_PV) | (1u << TK_NEU_SST) | (1u << TK_NEU_MOD));
        for (u32 ri = 0; ri < n_rules; ++ri) {
            const CARule &rl = s_rules[ri];
            if (rl.opcode != OP_GROWTH_CONE) continue;
            if (!rule_stage_ok(rl, stage_flag)) continue;
            if ((s_rule_tkm[ri] & SRC_OK_MASK) == 0u) continue;
            if (!tz_has_eff && rl.arg_a == 2u) continue;
            s_cone_idx[n_c++] = u8(ri);
            czm |= 1u | ((rl.dir_mask & 0x10u) ? 2u : 0u) | ((rl.dir_mask & 0x20u) ? 4u : 0u);
        }
        s_ctrl[0] = n_c;
        s_ctrl[1] = czm;
    }
    sync_block();
    u32 n_cone = s_ctrl[0], cone_z_mask = s_ctrl[1];
    if (n_cone == 0u || cone_z_mask == 0u) return;

    u32 t_n_act = u32(s_l_nact[tz]);
    {
        u8 t_my_c = pool.layer_pos_to_c[u64(t_sl) * TISSUE_CELLS + tid];
        bool t_can_recv = (tk_is_neuron(t_my_tk) || tk_is_effector(t_my_tk)) && (u32(t_my_c) < t_n_act);
        u32 my_m0 = 0u, my_m1 = 0u, my_m2 = 0u, my_m3 = 0u;
        if (t_can_recv) ld_syn_quad(pool.cell_stripe_meta + u64(t_sl) * TISSUE_CELLS + t_my_c, my_m0, my_m1, my_m2, my_m3);
        u32 my_st_idx = my_m3 & 0x0fu;
        u32 my_exc_syn_tot = min_u32(((my_m3 >> 4) & 0x0fu) << 3, 511u);
        s_t_state[tid] = u32(t_my_c) | (t_can_recv ? 256u : 0u) | (my_st_idx << 9) | (my_exc_syn_tot << 13);
    }

    // 4. 256-THREAD BRANCH-PARALLEL 3D CRAWLING AXON GROWTH CONES -> WARP-TILED v4.u32 SLABS!
    constexpr i32 SZ_OFFSETS[9] = {0, -1, 1, -2, 2, -3, 3, -4, 4};
    for (u32 oi = 0; oi < 9u; ++oi) {
        i32 sz_i = i32(tz) + SZ_OFFSETS[oi];
        if (sz_i < 0 || sz_i >= i32(final_L)) continue;
        u32 sz = u32(sz_i);
        if (tz > sz && (cone_z_mask & 2u) == 0u) continue;
        if (tz < sz && (cone_z_mask & 4u) == 0u) continue;
        u32 s_sl = s_cr_slabs[sz];
        if (s_sl == INVALID_SLAB) continue;
        u32 s_n_act = u32(s_l_nact[sz]);
        if (s_n_act == 0u) continue;

        bool check_room = (is_maturation || oi >= 2u);
        s_in_cnt[tid] = 0u;
        u64 sz_word = (sz == tz) ? s_nxt[tid] : ld_nc_u64(pool.tissue + u64(s_sl) * TISSUE_CELLS + tid);
        s_tis[tid] = sz_word;
        if (tid == 0u) { s_ctrl[2] = check_room ? 0u : 1u; s_ctrl[6] = 0u; }
        sync_block();
        {
            u32 ts = s_t_state[tid];
            if (check_room && warp_ballot(((ts & 256u) != 0u) && (((ts >> 9) & 0x0fu) < MAX_STRIPES_PER_LAYER)) && lane_id() == 0u)
                atomic_or_gen_u32(&s_ctrl[2], 1u);
        }
        u32 w_sz_tkm = warp_or_u32(1u << tis_kind(sz_word));
        if (lane_id() == 0u) atomic_or_gen_u32(&s_ctrl[6], w_sz_tkm);
        sync_block();
        if (s_ctrl[2] == 0u) break;
        if (tid == 0u) {
            u16 sz_tkm = u16(s_ctrl[6]);
            u32 n_sc = 0u;
            for (u32 k_c = 0u; k_c < n_cone; ++k_c) {
                u8 ridx = s_cone_idx[k_c];
                if ((s_rule_tkm[ridx] & sz_tkm) == 0u) continue;
                const CARule &rl = s_rules[ridx];
                if (tz > sz && (rl.dir_mask & 0x10u) == 0u) continue;
                if (tz < sz && (rl.dir_mask & 0x20u) == 0u) continue;
                s_sz_cones[n_sc++] = ridx;
            }
            s_ctrl[4] = n_sc;
        }
        sync_block();
        u32 n_sz_c = s_ctrl[4];
        if (n_sz_c == 0u) continue;

        // Distribute all active source cells' growth-cone branches across all 256 threads of the CTA!
        u32 tps_sh = (s_n_act <= 16u) ? 4u : (s_n_act <= 32u ? 3u : (s_n_act <= 64u ? 2u : (s_n_act <= 128u ? 1u : 0u)));
        u32 tps_mask = (1u << tps_sh) - 1u;
        u32 my_sc = tid >> tps_sh;
        u32 lane_b = tid & tps_mask;
        if (my_sc < s_n_act) {
            u32 s_pos = u32(ld_nc_u8(pool.layer_act_pos + u64(s_sl) * TISSUE_CELLS + my_sc));
            u32 s_ux = s_pos & 15u;
            u32 s_uy = s_pos >> 4;
            u64 s_t = s_tis[s_pos];
            u8 s_tk = tis_kind(s_t);
            if (tk_is_sensor(s_tk) || tk_is_neuron(s_tk)) {
                u16 s_tk_bit = u16(1u << s_tk);
                u8 s_st = tis_state(s_t);
                i32 sm0 = tis_m(s_t, 0u), sm1 = tis_m(s_t, 1u), sm2 = tis_m(s_t, 2u), sm3 = tis_m(s_t, 3u);
                bool is_inh = tk_is_inhibitory(s_tk);
                u32 base_rng = mix(dev_seed ^ (sz * 0x85ebca6bu) ^ (tz * 0x9e3779b9u) ^ (s_pos * 31337u));
                u32 cones_run = 0u;
                u32 b_id = 0u;

                for (u32 k_c = 0; k_c < n_sz_c && cones_run < 3u; ++k_c) {
                    u32 ri = s_sz_cones[k_c];
                    const CARule &rl = s_rules[ri];
                    if (!rule_matches_fast(rl, s_rule_tkm[ri], s_tk_bit, s_st, sm0, sm1, sm2, sm3)) continue;
                    ++cones_run;

                    u32 n_br = is_maturation ? 2u : (2u + ((u32(rl.arg_b) >> 3) & 3u));
                    u32 max_land = 4u;
                    u32 steer_sh = (rl.arg_b & 3u) << 3;
                    i32 steer_sign = (rl.arg_b & 4u) ? 1 : -1;
                    u32 max_steps = 7u + (u32(rl.param0 < 0 ? -rl.param0 : rl.param0) & 7u);

                    for (u32 br = 0; br < n_br; ++br) {
                        u32 cur_bid = b_id++;
                        if ((cur_bid & tps_mask) != lane_b) continue;
                        u32 rng = mix(base_rng + cur_bid * 997u);
                        i32 cx = i32(s_ux), cy = i32(s_uy), cz = i32(sz);
                        i32 prev_x = -1, prev_y = -1;
                        u32 landed_here = 0u;
                        u16 last_post = 0xffffu;

                        #pragma nounroll
                        for (u32 stp = 0; stp < max_steps && landed_here < max_land; ++stp) {
                            i32 best_dx = 0, best_dy = 0, best_dz = 0;
                            i32 best_g = -100000;
                            u32 n_dirs = (cz != i32(tz)) ? 5u : 4u;
                            u32 step_r = mix(rng + stp * 17u + br * 97u);
                            rng = step_r;
                            #pragma nounroll
                            for (u32 dir = 0; dir < n_dirs; ++dir) {
                                i32 nx = cx, ny = cy, nz = cz;
                                if (dir == 0u) nx += 1;
                                else if (dir == 1u) nx -= 1;
                                else if (dir == 2u) ny += 1;
                                else if (dir == 3u) ny -= 1;
                                else nz += (i32(tz) > cz) ? 1 : -1;
                                if (nx < 0 || nx >= i32(TISSUE_W) || ny < 0 || ny >= i32(TISSUE_H)) continue;
                                if (nz < 0 || nz >= i32(final_L)) continue;
                                u32 npos = u32(ny) * TISSUE_W + u32(nx);
                                u64 nt = (nz == i32(tz)) ? s_nxt[npos] : s_tis[npos];
                                i32 g = bfe_s32(u32(nt >> 32), steer_sh, 8u) * steer_sign;
                                if (tis_kind(nt) != TK_EMPTY) g += 20;
                                if (nx == prev_x && ny == prev_y && nz == cz) g -= 48;
                                if (dir == 4u) g += (nz == i32(tz) ? 48 : 34);
                                if (s_ux != 8u && nx != 8) {
                                    bool same_hemi = ((s_ux < 8u) == (nx < 8));
                                    if (rl.param1 < -6) g += same_hemi ? 22 : -16;
                                    else if (rl.param1 > 6) g += same_hemi ? -16 : 22;
                                }
                                g += i32((step_r >> (dir * 5u)) & 31u) - 16;
                                if (g > best_g) { best_g = g; best_dx = nx - cx; best_dy = ny - cy; best_dz = nz - cz; }
                            }
                            if (best_dx == 0 && best_dy == 0 && best_dz == 0) break;
                            prev_x = cx; prev_y = cy;
                            cx += best_dx; cy += best_dy; cz += best_dz;
                            if (cx == i32(s_ux) && cy == i32(s_uy) && cz == i32(sz)) continue;

                            if (cz == i32(tz)) {
                                u32 post = u32(cy) * TISSUE_W + u32(cx);
                                if (post == u32(last_post)) continue;
                                u64 tgt = s_nxt[post];
                                u8 t_tk = tis_kind(tgt);
                                bool target_ok = rl.arg_a == 1u ? tk_is_neuron(t_tk) :
                                                 rl.arg_a == 2u ? tk_is_effector(t_tk) :
                                                 (tk_is_neuron(t_tk) || tk_is_effector(t_tk));

                                if (target_ok && (rl.tag_bits == 0u || (tis_tag(tgt) & rl.tag_bits) != 0u) &&
                                    s_in_cnt[post] < SYN_PER_STRIPE) {
                                    u32 dst_slot = atomic_add_gen_u32(&s_in_cnt[post], 1u);
                                    if (dst_slot < SYN_PER_STRIPE) {
                                        u32 delay = u32(clamp_i32(i32((stp + 1u) >> 1), 0, 7));
                                        u32 comp = (u32(rl.arg_b) >> 5) & 1u;

                                        i32 raw_m = i32(rl.param0 < 0 ? -rl.param0 : rl.param0) >> 2;
                                        i32 jitter = i32((mix(rng ^ (s_pos * 997u) ^ (post * 313u)) & 15u)) - 7;
                                        i32 mag = clamp_i32(14 + raw_m + jitter, 6, 36);
                                        i32 w = is_inh ? -mag : mag;
                                        u32 rule_id = (u32(rl.stage_pri) >> 6) & 3u;
                                        u32 tgt_stf = (tis_budget(tgt) >> 5) & 1u;
                                        u32 init_stp = (tgt_stf != 0u && !is_inh) ? 2u : 6u;
                                        s_in_syn[post * SYN_PER_STRIPE + dst_slot] =
                                            pack_synapse(my_sc, w, 0, delay, comp, rule_id, init_stp);
                                        last_post = u16(post);
                                        ++landed_here;
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
        if (tid == 0u) s_ctrl[5] = 0u;
        sync_block();
        u32 raw_landed = min_u32(s_in_cnt[tid], SYN_PER_STRIPE);
        if (!__nvvm_bar0_or(raw_landed != 0u)) continue;

        // 5. In-Place Shared-Memory Deduplication & Compact 32-Cell-Tiled v4.u32 SynSlab Commit!
        u32 ts = s_t_state[tid];
        bool t_can_recv = (ts & 256u) != 0u;
        u32 my_st_idx = (ts >> 9) & 0x0fu;
        u32 uniq = 0u;
        u32 exc_landed = 0u;
        u32 base_syn = tid * SYN_PER_STRIPE;
        if (raw_landed > 0u && t_can_recv) {
            for (u32 k = 0; k < raw_landed; ++k) {
                u32 sw = s_in_syn[base_syn + k];
                i32 sw_w = syn_weight(sw);
                if (sw_w == 0) continue;
                u32 p_id = sw & 0xffu;
                bool dup = false;
                for (u32 j = 0; j < uniq; ++j) {
                    if ((s_in_syn[base_syn + j] & 0xffu) == p_id) { dup = true; break; }
                }
                if (!dup && uniq < SYN_PER_STRIPE) {
                    s_in_syn[base_syn + uniq++] = sw;
                    if (sw_w > 0) ++exc_landed;
                }
            }
            for (u32 k = uniq; k < SYN_PER_STRIPE; ++k) s_in_syn[base_syn + k] = 0u;
        }
        u32 landed = uniq;
        bool wants_write = (t_can_recv && landed > 0u && my_st_idx < MAX_STRIPES_PER_LAYER);

        if (wants_write) atomic_or_gen_u32(&s_ctrl[5], 1u << my_st_idx);
        sync_block();
        u32 pass_mask = s_ctrl[5];
        if (pass_mask == 0u) continue;

        u32 st_before = my_st_idx;
        for (u32 st_pass = 0; st_pass < MAX_STRIPES_PER_LAYER; ++st_pass) {
            if ((pass_mask & (1u << st_pass)) == 0u) continue;
            bool me_this = wants_write && (st_before == st_pass);
            if (__nvvm_bar0_or(tid == 0u && s_t_lss[st_pass] == INVALID_SLAB)) {
                if (tid == 0u) {
                    u32 new_ss = alloc_slab(pool.syn_bitmap, pool.max_syn_slabs, dev_seed + tz * 53u + sz * 19u + st_pass);
                    pool.layer_syn_slabs[u64(t_sl) * MAX_STRIPES_PER_LAYER + st_pass] = new_ss;
                    s_t_lss[st_pass] = new_ss;
                }
                sync_block();
                u32 new_ss = s_t_lss[st_pass];
                if (new_ss != INVALID_SLAB && tid < t_n_act) {
                    u64 sb = u64(new_ss) * LAYER_SYN_QUADS;
                    #pragma unroll
                    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g)
                        st_syn_quad(pool.syn_slabs + sb + syn_quad_idx(tid, g), 0u, 0u, 0u, 0u);
                }
                sync_block();
            }

            if (me_this) {
                u32 ss = s_t_lss[st_pass];
                if (ss != INVALID_SLAB) {
                    u64 sb = u64(ss) * LAYER_SYN_QUADS;
                    u32 tc = ts & 0xffu;
                    #pragma unroll
                    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
                        st_syn_quad(pool.syn_slabs + sb + syn_quad_idx(tc, g),
                                    s_in_syn[base_syn + g * 4u + 0u], s_in_syn[base_syn + g * 4u + 1u],
                                    s_in_syn[base_syn + g * 4u + 2u], s_in_syn[base_syn + g * 4u + 3u]);
                    }
                    u32 m0 = 0u, m1 = 0u, m2 = 0u, m3 = 0u;
                    ld_syn_quad(pool.cell_stripe_meta + u64(t_sl) * TISSUE_CELLS + tc, m0, m1, m2, m3);
                    meta_set_st(m0, m1, m2, st_pass, sz | 0x40u);
                    u32 exc_tot = min_u32(((ts >> 13) & 0x1ffu) + exc_landed, 511u);
                    u32 exc_q = min_u32(15u, (exc_tot + 4u) >> 3);
                    if (exc_tot > 0u && exc_q == 0u) exc_q = 1u;
                    u32 next_st = st_pass + 1u;
                    m3 = (exc_q << 4) | (next_st & 0x0fu);
                    st_syn_quad(pool.cell_stripe_meta + u64(t_sl) * TISSUE_CELLS + tc, m0, m1, m2, m3);
                    u32 c_land = min_u32((ts >> 22) + landed, 1023u);
                    ts = (ts & 0x1ffu) | (next_st << 9) | (exc_tot << 13) | (c_land << 22);
                    s_t_state[tid] = ts;
                }
            }
            sync_block();
        }
    }
    if (tid == 0u) s_ctrl[3] = 0u;
    sync_block();
    u32 w_cones = warp_add_u32(s_t_state[tid] >> 22);
    if (lane_id() == 0u && w_cones != 0u) atomic_add_gen_u32(&s_ctrl[3], w_cones);
    sync_block();
    if (tid == 0u && s_ctrl[3] != 0u) atomic_add_u32(&body.cones_landed, s_ctrl[3]);
    sync_block();
}

// ---------------------------------------------------------------------------
// Stage 3: 256-Thread Biomechanical Phenotype & Exact Layer-Tier Reduction!
// ---------------------------------------------------------------------------
AX_FN void develop_finish_organism(BodyPhenotype &body, const CreatureState &cr, TissuePool pool, FinishSmem &sm) {
    u32 tid = tid_x();
    u32 ux = tid & 15u;
    u32 uy = tid >> 4;
    if (cr.layer_slabs[0] == INVALID_SLAB) return;
    u32 final_L = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);

    auto &s_cr_slabs = sm.cr_slabs;
    auto &s_l_nact = sm.l_nact;
    auto &s_in_cnt = sm.in_cnt;
    auto &s_tk_cnt = sm.tk_cnt;
    auto &s_stat_u = sm.stat_u;
    auto &s_stat_f = sm.stat_f;
    auto &s_warp_h = sm.warp_h;
    auto &s_scratch = sm.scratch;

    if (tid < TK_TYPES) {
        s_tk_cnt[tid] = 0u;
        sm.surface_cnt[tid] = 0u;
    }
    if (tid < 8u) s_stat_u[tid] = 0u;
    if (tid < 9u) s_stat_f[tid] = 0.0f;
    if (tid < final_L) {
        u32 sl = cr.layer_slabs[tid];
        s_cr_slabs[tid] = sl;
        u32 zn = (sl != INVALID_SLAB) ? layer_nact_cnt(pool.layer_n_act[sl]) : 0u;
        s_l_nact[tid] = u16(zn);
        // Exact 4-tier bits: 0=warp (z<=32 && src<=128), 1=b64 (z<=64), 2=b128 (z<=128), 3=dense (z>128 ONLY!)
        s_in_cnt[tid] = (zn > 128u) ? 4u : (zn > 64u ? 2u : (zn > 32u ? 1u : 0u));
    }
    sync_block();

    float px = float(i32(ux) - 8);
    float py = float(i32(uy) - 8);
    u32 my_cells = 0u, my_neu = 0u, my_syn = 0u, my_mxf = 0u;
    float my_mass = 0.0f, my_cx = 0.0f, my_cy = 0.0f;
    u32 my_bhash = 0u, my_nhash = 0u;
    u8 surf_tk = body.surface[tid];
    if (surf_tk != TK_EMPTY) atomic_add_gen_u32(&sm.surface_cnt[surf_tk], 1u);

    for (u32 z = 0; z < final_L; ++z) {
        u32 sl = s_cr_slabs[z];
        if (sl == INVALID_SLAB) continue;
        u32 z_nact = u32(s_l_nact[z]);
        u8 tk = tis_kind(ld_nc_u64(pool.tissue + u64(sl) * TISSUE_CELLS + tid));
        u32 st_c = 0u;
        u32 my_src_max = z_nact;
        if (tk_is_excitable(tk)) {
            u8 cc = ld_nc_u8(pool.layer_pos_to_c + u64(sl) * TISSUE_CELLS + tid);
            if (u32(cc) < z_nact) {
                u32 qm0, qm1, qm2, qm3;
                ld_syn_quad(pool.cell_stripe_meta + u64(sl) * TISSUE_CELLS + cc, qm0, qm1, qm2, qm3);
                st_c = min_u32(qm3 & 0x0fu, MAX_STRIPES_PER_LAYER);
                for (u32 st = 0u; st < st_c; ++st) {
                    u32 src_l = stripe_source(meta_get_st(qm0, qm1, qm2, st));
                    if (src_l < final_L) my_src_max = max_u32(my_src_max, u32(s_l_nact[src_l]));
                }
            }
        }
        // warp handles src<=128, b64 handles ANY src<=256 -> ONLY promote warp->b64 if src>128 (NEVER demote <=64 to dense!)
        if (warp_ballot(my_src_max > 128u) && lane_id() == 0u) {
            atomic_or_gen_u32(&s_in_cnt[z], 1u);
        }
        if (z == 0u && tk != TK_EMPTY) my_bhash ^= mix((tid << 8) | u32(tk) | 0x13579b00u);
        if (tk != TK_EMPTY) {
            my_nhash ^= mix((z << 16) | (tid << 8) | u32(tk) | (st_c << 4));
            ++my_cells;
            if (tk < TK_TYPES) atomic_add_gen_u32(&s_tk_cnt[tk], 1u);
            if (tk_is_neuron(tk)) ++my_neu;
            if (st_c > 0u) {
                u32 fan = st_c * SYN_PER_STRIPE;
                my_syn += fan;
                if (fan > my_mxf) my_mxf = fan;
            }
            float cm = (tk == TK_STRUCT ? 1.80f
                       : (tk == TK_GRASP ? 1.20f
                       : (tk == TK_MUSCLE ? 1.05f
                       : (tk == TK_GLAND ? 0.40f
                       : (tk == TK_STEM ? 0.25f
                       : (tk_is_neuron(tk) ? 0.10f : 0.08f)))))); // Featherweight epithelial sensory cells (eyes/ears/chem)!
            my_mass += cm;
            my_cx += px * cm;
            my_cy += py * cm;
        }
    }
    sync_block();
    if (tid < final_L) {
        u32 sl = s_cr_slabs[tid];
        if (sl != INVALID_SLAB) {
            u32 tf = s_in_cnt[tid];
            u32 tier = (tf & 4u) ? 3u : ((tf & 2u) ? 2u : ((tf & 1u) ? 1u : 0u));
            pool.layer_n_act[sl] = pack_layer_nact(s_l_nact[tid], tier);
        }
    }
    sync_block();

    s_in_cnt[tid] = u32(surf_tk);
    u32 w_cells = warp_add_u32(my_cells);
    u32 w_neu = warp_add_u32(my_neu);
    u32 w_syn = warp_add_u32(my_syn);
    u32 w_surf = warp_add_u32(surf_tk != TK_EMPTY ? 1u : 0u);
    if (lane_id() == 0u) {
        if (w_cells) atomic_add_gen_u32(&s_stat_u[0], w_cells);
        if (w_neu) atomic_add_gen_u32(&s_stat_u[1], w_neu);
        if (w_syn) atomic_add_gen_u32(&s_stat_u[2], w_syn);
        if (w_surf) atomic_add_gen_u32(&s_stat_u[6], w_surf);
    }
    s_scratch[tid] = my_mxf;
    s_scratch[256u + tid] = my_bhash;
    s_scratch[512u + tid] = my_nhash;
    u32 w_mass_q = warp_add_u32(u32(my_mass * 256.0f + 0.5f));
    u32 w_cx_q = warp_add_u32(u32(i32(my_cx * 256.0f)));
    u32 w_cy_q = warp_add_u32(u32(i32(my_cy * 256.0f)));
    if (lane_id() == 0u) {
        s_warp_h[tid >> 5] = w_mass_q;
        s_scratch[768u + (tid >> 5)] = w_cx_q;
        s_scratch[776u + (tid >> 5)] = w_cy_q;
    }
    sync_block();

    u32 sym_m_t = 0u, sym_p_t = 0u;
    if (ux >= 1u && ux < 8u) {
        u8 a = u8(s_in_cnt[tid]);
        u8 b = u8(s_in_cnt[uy * TISSUE_W + (16u - ux)]);
        if (a || b) { sym_p_t = 1u; if (a == b) sym_m_t = 1u; }
    }
    u32 w_sym_m = warp_add_u32(sym_m_t);
    u32 w_sym_p = warp_add_u32(sym_p_t);
    if (lane_id() == 0u) {
        if (w_sym_m) atomic_add_gen_u32(&s_stat_u[4], w_sym_m);
        if (w_sym_p) atomic_add_gen_u32(&s_stat_u[5], w_sym_p);
    }

    if (tid == 0u) {
        u32 mq = 0u; i32 cxq = 0, cyq = 0;
        #pragma unroll
        for (u32 w = 0; w < 8u; ++w) {
            mq += s_warp_h[w];
            cxq += i32(s_scratch[768u + w]);
            cyq += i32(s_scratch[776u + w]);
        }
        float mass = float(mq) * (1.0f / 256.0f);
        if (mass < 1.0f) mass = 1.0f;
        s_stat_f[0] = mass;
        s_stat_f[1] = (float(cxq) * (1.0f / 256.0f)) / mass;
        s_stat_f[2] = (float(cyq) * (1.0f / 256.0f)) / mass;
    }
    sync_block();

    float cx_b = s_stat_f[1], cy_b = s_stat_f[2];
    float my_inert = 0.0f, my_thr = 0.0f, my_trq = 0.0f, my_gr = 0.0f, my_gl = 0.0f, my_ar = 0.0f;
    if (surf_tk != TK_EMPTY) {
        float dx = px - cx_b;
        float dy = py - cy_b;
        float r2 = dx * dx + dy * dy;
        my_inert = (r2 * 0.25f + 0.4f) * (surf_tk == TK_STRUCT ? 1.8f : 1.0f);
        if (surf_tk == TK_MUSCLE) {
            my_thr = 0.36f + (dy > 0.0f ? 0.08f * dy : 0.03f);
            my_trq = 0.26f * fabsf_dev(dx); // Physical lever-arm rotational torque!
        } else if (surf_tk == TK_GRASP) {
            my_gr = 0.45f + (dy < 0.0f ? 0.12f : 0.04f);
        } else if (surf_tk == TK_GLAND) {
            my_gl = 0.50f;
        } else if (surf_tk == TK_STRUCT) {
            my_ar = 0.22f;
        }
    }
    u32 wi = warp_add_u32(u32(my_inert * 256.0f + 0.5f));
    u32 wth = warp_add_u32(u32(my_thr * 256.0f + 0.5f));
    u32 wtr = warp_add_u32(u32(my_trq * 256.0f + 0.5f));
    u32 wgr = warp_add_u32(u32(my_gr * 256.0f + 0.5f));
    u32 wgl = warp_add_u32(u32(my_gl * 256.0f + 0.5f));
    u32 war = warp_add_u32(u32(my_ar * 256.0f + 0.5f));
    if (lane_id() == 0u) {
        u32 w = tid >> 5;
        s_scratch[800u + w] = wi;
        s_scratch[808u + w] = wth;
        s_scratch[816u + w] = wtr;
        s_scratch[824u + w] = wgr;
        s_scratch[832u + w] = wgl;
        s_scratch[840u + w] = war;
    }
    sync_block();

    if (tid == 0u) {
        u32 mx_fan = 0u, bhash = 2166136261u, nhash = 2166136261u;
        for (u32 i = 0; i < TISSUE_CELLS; ++i) {
            if (s_scratch[i] > mx_fan) mx_fan = s_scratch[i];
            bhash ^= s_scratch[256u + i];
            nhash ^= s_scratch[512u + i];
        }
        u32 iq = 0u, thq = 0u, trq = 0u, grq = 0u, glq = 0u, arq = 0u;
        #pragma unroll
        for (u32 w = 0; w < 8u; ++w) {
            iq += s_scratch[800u + w]; thq += s_scratch[808u + w]; trq += s_scratch[816u + w];
            grq += s_scratch[824u + w]; glq += s_scratch[832u + w]; arq += s_scratch[840u + w];
        }
        for (u32 k = 0; k < TK_TYPES; ++k) {
            body.counts[k] = u16(s_tk_cnt[k]);
            body.surface_counts[k] = u16(sm.surface_cnt[k]);
        }
        u32 tot_cells = s_stat_u[0], act_neu = s_stat_u[1], tot_syn = s_stat_u[2];
        u32 sym_m = s_stat_u[4], sym_p = s_stat_u[5], surf_cells = s_stat_u[6];
        float mass = s_stat_f[0];
        float inertia = 1.0f + float(iq) * (1.0f / 256.0f);
        float raw_thr = float(thq) * (1.0f / 256.0f);
        float raw_trq = float(trq) * (1.0f / 256.0f);
        float raw_gr = float(grq) * (1.0f / 256.0f);
        float raw_gl = float(glq) * (1.0f / 256.0f);
        float raw_ar = float(arq) * (1.0f / 256.0f);

        float eff_thr = (raw_thr * 1.48f) / (1.0f + 0.18f * raw_thr);
        float eff_trq = (raw_trq * 1.50f) / (1.0f + 0.14f * raw_trq);
        float eff_gr = (raw_gr * 1.25f) / (1.0f + 0.35f * raw_gr);
        float eff_gl = (raw_gl * 1.30f) / (1.0f + 0.45f * raw_gl);
        float eff_ar = clampf(raw_ar / (1.0f + 0.85f * raw_ar), 0.0f, 0.55f);

        // Clean linear metabolic upkeep strictly proportional to physical tissue mass, cells & synapses (realistic sparse-brain resting cost!)
        u32 deep_cells = (tot_cells > surf_cells) ? (tot_cells - surf_cells) : 0u;
        float bcost = 0.018f + 0.00028f * float(surf_cells) + 0.000002f * float(deep_cells) +
                      0.00000006f * float(tot_syn) + 0.00055f * mass;

        u32 sym_pct = (sym_p >= 3u) ? (100u * sym_m / sym_p) : (35u + sym_p * 15u);

        body.surface_cells = u16(surf_cells);
        body.total_cells = u16(min_u32(65535u, tot_cells));
        body.active_neurons = u16(min_u32(65535u, act_neu));
        body.total_synapses = body.cones_landed;
        body.max_fanin = u16(mx_fan);
        body.grown_layers = u8(final_L);
        body.symmetry_pct = u8(sym_pct);
        body.mass = mass;
        body.inv_mass = 1.0f / mass;
        body.inertia = inertia;
        body.basal_cost = bcost;
        body.com_x = cx_b;
        body.com_y = cy_b;
        body.thrust_cap = eff_thr;
        body.torque_cap = eff_trq;
        body.grasp_power = eff_gr;
        body.gland_power = eff_gl;
        body.armor_factor = eff_ar;
        body.body_hash = bhash;
        body.brain_hash = nhash;
    }
    sync_block();
}

// Single-CTA trace wrapper (used only for visual embryogenesis step0/3/6/9 microscope strip!)
AX_FN void develop_organism_block(const GenesisDNA &dna, BodyPhenotype &body, CreatureState &cr,
                                  TissuePool pool, bool is_maturation, DevSnapshots *snap_out, u32 dev_seed,
                                  TraceSmem &tsm) {
    u32 final_L = 0u;
    u64 tgt_mask = 0ull;
    bool has_cones = false;
    develop_grow_organism(dna, body, cr, pool, is_maturation, snap_out, dev_seed, WorldBuffers{}, tsm.g, final_L, tgt_mask, has_cones);
    if (has_cones && tgt_mask != 0ull) {
        for (u32 tz = 0u; tz < final_L; ++tz) {
            if (tgt_mask & (1ull << tz))
                develop_wire_target_layer(dna, body, cr, pool, tz, is_maturation, dev_seed, tsm.w);
        }
    }
    develop_finish_organism(body, cr, pool, tsm.f);
}

} // namespace axion::genesis::gpu
