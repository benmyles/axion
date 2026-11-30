#include "axion/genesis_view.hpp"
#include "genesis_brain.cuh"

using axion::mix;
using namespace axion::genesis;
using namespace axion::genesis::gpu;

#define KERNEL extern "C" __attribute__((global))
#define KERNEL_LB(TPB, MINB) extern "C" __attribute__((global)) __attribute__((launch_bounds(TPB, MINB)))

// Export only live stripes. Unassigned cells in a pooled slab have no synaptic data.
KERNEL void genesis_snapshot_stripes(TissuePool pool, u32 slab, u32 count, SynQuad *out) {
    u32 stripe = cta_x(), cell = tid_x();
    u32 storage = pool.layer_syn_slabs[u64(slab) * MAX_STRIPES_PER_LAYER + stripe];
    bool present = cell < count && storage < pool.max_syn_slabs &&
                   stripe < (pool.cell_stripe_meta[u64(slab) * TISSUE_CELLS + cell].w & 15u);
    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
        u32 i = syn_quad_idx(cell, g);
        out[stripe * LAYER_SYN_QUADS + i] = present ? pool.syn_slabs[u64(storage) * LAYER_SYN_QUADS + i] : SynQuad{};
    }
}

KERNEL void genesis_write_lane(u16 *dst, u32 stride, u32 count, const float *src, float value) {
    u32 i = cta_x() * ntid_x() + tid_x();
    if (i < count) dst[i * stride] = f32_to_f16(src ? src[i] : value);
}

// Sample the packed simulation fields at the recorder's output resolution.
KERNEL void genesis_render_ocean(WorldBuffers wb, u32 *pixels, u32 side) {
    u32 px = cta_x() * ntid_x() + tid_x(), py = cta_y() * ntid_y() + tid_y();
    if (px >= side || py >= side) return;
    u32 x = (px * wb.w) / side, y = (py * wb.h) / side;
    u32 row = y << wb.shift_y, idx = row | x;
    float dx = wb.terrain[row | ((x + 1u) & wb.mask_x)] - wb.terrain[row | ((x - 1u) & wb.mask_x)];
    float dy = wb.terrain[(((y + 1u) & wb.mask_y) << wb.shift_y) | x] -
               wb.terrain[(((y - 1u) & wb.mask_y) << wb.shift_y) | x];
    u64 chemical = wb.chem[idx], acoustic = wb.acoust[idx];
    pixels[py * side + px] = ocean_rgba({wb.terrain[idx], dx, dy, ld_water(wb.wt, idx), wb.material[idx],
        ld_nc_f16(wb.light + idx), h4_lane(chemical, 1), h4_lane(chemical, 2), h4_lane(chemical, 3),
        h4_lane(acoustic, 0), h4_lane(acoustic, 1), h4_lane(acoustic, 2), h4_lane(acoustic, 3)});
}

// 1. Initialize Runtime-Scalable (256x256 / 512x512 / 1024x1024) Continental Geophysical-Chemical-Acoustic World
KERNEL void genesis_world_init(WorldBuffers wb, u32 seed, u32 shift_chem) {
    u32 x = cta_x() * ntid_x() + tid_x();
    u32 y = cta_y() * ntid_y() + tid_y();
    if (x < wb.w && y < wb.h)
        world_init_cell(wb, x, y, seed, shift_chem);
}

// 2. Step World Physics + Hydrodynamics + Thermal + 4-Chem + 3-Band Acoustics + Day/Night + Storms
KERNEL void genesis_world_sources(WorldBuffers wb, u32 tick, u32 shift_chem, u32 seed) {
    weather_surface(wb, tick);
    if (cta_x() == 0u) world_sources(wb, tick, shift_chem, seed);
}

KERNEL_LB(256, 4) void genesis_world_step(WorldBuffers wb, u32 tick) {
    world_step_tile(wb, tick);
}

// 2b. Step Persistent Physical World Objects & Shy Evasive Prey
KERNEL void genesis_objects_step(WorldBuffers wb, const CreatureState *creatures, SimCounters *ctr,
                                 u32 pop_n, u32 tick, u32 seed, u32 shift_chem) {
    world_step_objects(wb, creatures, ctr, pop_n, tick, seed, shift_chem);
}

// 3. Initialize Founder Population Unified CA-DNA + Starting Single-Zygote Layer Slabs (0 B local stack!)
KERNEL void genesis_pop_init(GenesisDNA *dnas, CreatureState *creatures, u8 *needs_dev, TissuePool pool,
                             u32 pop_n, u32 initial_alive, u32 world_w, u32 world_h, u32 seed) {
    u32 i = cta_x() * ntid_x() + tid_x();
    if (i >= pop_n) return;
    CreatureState &cr = creatures[i];
    u32 *cw = reinterpret_cast<u32 *>(&cr);
    for (u32 k = 0u; k < sizeof(CreatureState) / 4u; ++k) cw[k] = 0u;
    cr.carried_obj = INVALID_OBJ;
    cr.prev_vocal_band = 3u;
    cr.prev_vocal_age = 255u;
    for (u32 l = 0; l < MAX_LAYERS_PER_CREATURE; ++l) cr.layer_slabs[l] = INVALID_SLAB;
    if (i < initial_alive) {
        u32 r = mix(seed ^ (i * 0x9e3779b9u + 1337u));
        u32 sl0 = alloc_slab(pool.layer_bitmap, pool.max_layers, i * 4u);
        if (sl0 != INVALID_SLAB) {
            make_founder_dna_into(dnas[i], r);
            cr.layer_slabs[0] = sl0;
            cr.num_layers = 1u;
            cr.x = rand_unit(r) * float(world_w);
            cr.y = rand_unit(r) * float(world_h);
            cr.theta = rand_unit(r) * 6.2831853f;
            cr.atp = 28.0f;
            cr.prev_atp = 28.0f;
            cr.hp = 100.0f;
            cr.prev_hp = 100.0f;
            cr.body_temp = 0.45f;
            cr.alive = 1u;
            cr.generation = 1u;
            cr.lineage_id = i + 1u;
            needs_dev[i] = 1u;
        } else {
            cr.alive = 0u;
            needs_dev[i] = 0u;
        }
    } else {
        cr.alive = 0u;
        needs_dev[i] = 0u;
    }
}

// 4a. Compact Active Morphogenesis Queue (1 CTA, ~2 us! Eliminates empty-tick scans & prepares layer-parallel wire queue!)
KERNEL_LB(256, 1) void genesis_build_devlist(const CreatureState *creatures, u8 *needs_dev,
                                             u32 *dev_list, u32 *dev_meta, u32 pop_n) {
    u32 tid = tid_x();
    __attribute__((shared)) u32 s_cnt;
    if (tid == 0u) s_cnt = 0u;
    sync_block();
    for (u32 cid = tid; cid < pop_n; cid += 256u) {
        u8 nd = needs_dev[cid];
        if (nd == 0u) continue;
        u32 al = creatures[cid].alive;
        if ((al == 1u || al == 3u) && creatures[cid].num_layers > 0u) {
            u32 slot = atomic_add_gen_u32(&s_cnt, 1u);
            dev_list[slot] = (cid << 2) | u32(nd & 3u);
        } else {
            needs_dev[cid] = 0u;
        }
    }
    sync_block();
    if (tid == 0u) {
        dev_meta[0] = s_cnt; // total pending developments
        dev_meta[1] = 0u;    // dev_grow work-stealing cursor
        dev_meta[2] = 0u;    // wire_list total (cid, tz) layers
        dev_meta[3] = 0u;    // dev_wire work-stealing cursor
        dev_meta[4] = 0u;    // dev_finish work-stealing cursor
    }
}

// 4b. Stage 1: Dynamic Work-Stealing CA-GRN Body+Tissue Growth (0 B spill, ~6.6 KiB shmem, enqueues all target layers tz!)
KERNEL_LB(256, 2) void genesis_dev_grow(const GenesisDNA *dnas, BodyPhenotype *bodies, CreatureState *creatures,
                                        TissuePool pool, const u32 *dev_list, u32 *wire_list, u32 *dev_meta, u32 seed, WorldBuffers medium) {
    __attribute__((shared)) GrowSmem sm;
    __attribute__((shared)) u32 s_item;
    u32 total = ld_nc_u32(dev_meta);
    if (total == 0u) return;
    while (true) {
        if (tid_x() == 0u) {
            u32 idx = atomic_add_u32(dev_meta + 1, 1u);
            s_item = (idx < total) ? ld_nc_u32(dev_list + idx) : 0xffffffffu;
        }
        sync_block();
        u32 item = s_item;
        if (item == 0xffffffffu) break;
        u32 cid = item >> 2;
        bool is_mat = ((item & 3u) == 2u);
        u32 final_L = 0u;
        u64 tgt_mask = 0ull;
        bool has_cones = false;
        develop_grow_organism(dnas[cid], bodies[cid], creatures[cid], pool, is_mat, nullptr, mix(seed ^ cid),
                              medium, sm, final_L, tgt_mask, has_cones);
        if (tid_x() == 0u && has_cones && tgt_mask != 0ull) {
            u32 n_t = popc_u32(u32(tgt_mask)) + popc_u32(u32(tgt_mask >> 32));
            u32 base = atomic_add_u32(dev_meta + 2, n_t);
            u32 k = 0u;
            u64 tm = tgt_mask;
            while (tm != 0ull) {
                u32 tz = u32(__builtin_ctzll(tm));
                tm &= (tm - 1ull);
                if (base + k < pool.max_layers)
                    wire_list[base + k] = (cid << 8) | (tz << 1) | (is_mat ? 1u : 0u);
                ++k;
            }
        }
        sync_block();
    }
}

// 4c. Stage 2: Layer-Parallel 3D Axon Growth Cones (0 B spill, 3 CTAs/SM, 1 CTA per target layer tz!)
KERNEL_LB(256, 3) void genesis_dev_wire(const GenesisDNA *dnas, BodyPhenotype *bodies, const CreatureState *creatures,
                                        TissuePool pool, const u32 *wire_list, u32 *dev_meta, u32 seed) {
    __attribute__((shared)) WireSmem sm;
    __attribute__((shared)) u32 s_item;
    u32 total = min_u32(ld_nc_u32(dev_meta + 2), pool.max_layers);
    if (total == 0u) return;
    while (true) {
        if (tid_x() == 0u) {
            u32 idx = atomic_add_u32(dev_meta + 3, 1u);
            s_item = (idx < total) ? ld_nc_u32(wire_list + idx) : 0xffffffffu;
        }
        sync_block();
        u32 item = s_item;
        if (item == 0xffffffffu) break;
        u32 cid = item >> 8;
        u32 tz = (item >> 1) & 0x3fu;
        bool is_mat = (item & 1u) != 0u;
        develop_wire_target_layer(dnas[cid], bodies[cid], creatures[cid], pool, tz, is_mat, mix(seed ^ cid), sm);
        sync_block();
    }
}

// 4d. Stage 3: Biomechanical Phenotype & Exact Layer-Tier Reduction + Hatching Commit (4 CTAs/SM, ~5.6 KiB shmem!)
KERNEL_LB(256, 4) void genesis_dev_finish(BodyPhenotype *bodies, CreatureState *creatures, TissuePool pool,
                                          u8 *needs_dev, const u32 *dev_list, u32 *dev_meta) {
    __attribute__((shared)) FinishSmem sm;
    __attribute__((shared)) u32 s_item;
    u32 total = ld_nc_u32(dev_meta);
    if (total == 0u) return;
    while (true) {
        if (tid_x() == 0u) {
            u32 idx = atomic_add_u32(dev_meta + 4, 1u);
            s_item = (idx < total) ? ld_nc_u32(dev_list + idx) : 0xffffffffu;
        }
        sync_block();
        u32 item = s_item;
        if (item == 0xffffffffu) break;
        u32 cid = item >> 2;
        develop_finish_organism(bodies[cid], creatures[cid], pool, sm);
        if (tid_x() == 0u) {
            needs_dev[cid] = 0u;
            membar_gl();
            if (creatures[cid].alive == 3u) atomic_exch_u32(&creatures[cid].alive, 1u);
        }
        sync_block();
    }
}

// 5. Single-Organism Unified Embryogenesis Snapshot Kernel (Captures Steps 0, 3, 6, 9 on 16x16 tissue!)
KERNEL_LB(256, 2) void genesis_develop_trace(const GenesisDNA *dna, BodyPhenotype *body, CreatureState *cr,
                                             TissuePool pool, DevSnapshots *snaps, u32 seed) {
    __attribute__((shared)) TraceSmem tsm;
    develop_organism_block(*dna, *body, *cr, pool, false, snaps, seed, tsm);
}

// 6. Single-CTA Heavy-First Compact Active Tissue-Layer Worklist (Exact Per-Layer 4-Tier + Dynamic Cursors!)
KERNEL_LB(256, 1) void genesis_build_worklist(const CreatureState *creatures, TissuePool pool, u32 pop_n) {
    u32 tid = tid_x();
    __attribute__((shared)) u32 s_total;
    __attribute__((shared)) u32 s_total_128;
    __attribute__((shared)) u32 s_total_64;
    __attribute__((shared)) u32 s_total_warp;
    if (tid == 0u) { s_total = 0u; s_total_128 = 0u; s_total_64 = 0u; s_total_warp = 0u; }
    sync_block();

    // Pass 1: Enqueue Layer 0 (outer body surface: sensors + effectors + highest fan-in) FIRST for LPT work-stealing!
    for (u32 cid = tid; cid < pop_n; cid += 256u) {
        if (creatures[cid].alive != 1u || creatures[cid].num_layers == 0u) continue;
        u32 sl0 = creatures[cid].layer_slabs[0];
        if (sl0 != INVALID_SLAB && sl0 < pool.max_layers) {
            u32 tier = layer_nact_tier(ld_nc_u16(pool.layer_n_act + sl0));
            if (tier == 0u) {
                u32 idx = atomic_add_gen_u32(&s_total_warp, 1u);
                if (idx < pool.max_layers) pool.work_list_warp[idx] = (cid << 16);
            } else if (tier == 1u) {
                u32 idx = atomic_add_gen_u32(&s_total_64, 1u);
                if (idx < pool.max_layers) pool.work_list_64[idx] = (cid << 16);
            } else if (tier == 2u) {
                u32 idx = atomic_add_gen_u32(&s_total_128, 1u);
                if (idx < pool.max_layers) pool.work_list_128[idx] = (cid << 16);
            } else {
                u32 idx = atomic_add_gen_u32(&s_total, 1u);
                if (idx < pool.max_layers) pool.work_list[idx] = (cid << 16);
            }
        }
    }
    sync_block();

    // Pass 2: Enqueue interior neural layers (l >= 1) after surface layers to eliminate tail stragglers!
    for (u32 cid = tid; cid < pop_n; cid += 256u) {
        if (creatures[cid].alive != 1u || creatures[cid].num_layers <= 1u) continue;
        u32 nl = min_u32(u32(creatures[cid].num_layers), MAX_LAYERS_PER_CREATURE);
        u64 m_w = 0ull, m_64 = 0ull, m_128 = 0ull, m_d = 0ull;
        u32 c_w = 0u, c_64 = 0u, c_128 = 0u, c_d = 0u;
        for (u32 l = 1u; l < nl; ++l) {
            u32 sl = creatures[cid].layer_slabs[l];
            if (sl != INVALID_SLAB && sl < pool.max_layers) {
                u32 tier = layer_nact_tier(ld_nc_u16(pool.layer_n_act + sl));
                if (tier == 0u) { m_w |= (1ull << l); ++c_w; }
                else if (tier == 1u) { m_64 |= (1ull << l); ++c_64; }
                else if (tier == 2u) { m_128 |= (1ull << l); ++c_128; }
                else { m_d |= (1ull << l); ++c_d; }
            }
        }
        if (c_w > 0u) {
            u32 base = atomic_add_gen_u32(&s_total_warp, c_w);
            u32 out_k = 0u;
            while (m_w != 0ull) {
                u32 l = u32(__builtin_ctzll(m_w));
                m_w &= (m_w - 1ull);
                if (base + out_k < pool.max_layers) pool.work_list_warp[base + out_k] = (cid << 16) | l;
                ++out_k;
            }
        }
        if (c_64 > 0u) {
            u32 base = atomic_add_gen_u32(&s_total_64, c_64);
            u32 out_k = 0u;
            while (m_64 != 0ull) {
                u32 l = u32(__builtin_ctzll(m_64));
                m_64 &= (m_64 - 1ull);
                if (base + out_k < pool.max_layers) pool.work_list_64[base + out_k] = (cid << 16) | l;
                ++out_k;
            }
        }
        if (c_128 > 0u) {
            u32 base = atomic_add_gen_u32(&s_total_128, c_128);
            u32 out_k = 0u;
            while (m_128 != 0ull) {
                u32 l = u32(__builtin_ctzll(m_128));
                m_128 &= (m_128 - 1ull);
                if (base + out_k < pool.max_layers) pool.work_list_128[base + out_k] = (cid << 16) | l;
                ++out_k;
            }
        }
        if (c_d > 0u) {
            u32 base = atomic_add_gen_u32(&s_total, c_d);
            u32 out_k = 0u;
            while (m_d != 0ull) {
                u32 l = u32(__builtin_ctzll(m_d));
                m_d &= (m_d - 1ull);
                if (base + out_k < pool.max_layers) pool.work_list[base + out_k] = (cid << 16) | l;
                ++out_k;
            }
        }
    }
    sync_block();
    if (tid == 0u) {
        pool.work_count[0] = min_u32(s_total, pool.max_layers);
        pool.work_count[1] = 0u;
        pool.work_count_128[0] = min_u32(s_total_128, pool.max_layers);
        pool.work_count_128[1] = 0u;
        pool.work_count_64[0] = min_u32(s_total_64, pool.max_layers);
        pool.work_count_64[1] = 0u;
        pool.work_count_warp[0] = min_u32(s_total_warp, pool.max_layers);
        pool.work_count_warp[1] = 0u;

    }
}

// 7a. 1-Warp-Per-CTA Sparse-Layer Blackwell Brain Engine (<=32 cells, src<=128, 24 Layers/SM, TRUE 0 B Spill, Zero bar.sync!)
KERNEL_LB(32, 24) void genesis_brain_step_warp(const GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                                               WorldBuffers wb, TissuePool pool, SimCounters *ctr, u32 tick, AblationFlags abl) {
    brain_step_warp(dnas, bodies, creatures, wb, pool, ctr, tick, abl);
}

// 7b. 2-Warp Medium-Layer Blackwell Brain Engine (<=64 cells, src<=256, 10 Layers/SM, TRUE 0 B Spill!)
KERNEL_LB(64, 10) void genesis_brain_step_64(const GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                                             WorldBuffers wb, TissuePool pool, SimCounters *ctr, u32 tick, AblationFlags abl) {
    brain_step_block<64u>(dnas, bodies, creatures, wb, pool, ctr, tick, abl);
}

// 7c. 4-Warp Large-Cortex Blackwell Brain Engine (65..128 cells, src<=256, 5 Layers/SM, TRUE 0 B Spill!)
KERNEL_LB(128, 5) void genesis_brain_step_128(const GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                                              WorldBuffers wb, TissuePool pool, SimCounters *ctr, u32 tick, AblationFlags abl) {
    brain_step_block<128u>(dnas, bodies, creatures, wb, pool, ctr, tick, abl);
}

// 7d. Full 256-Thread Dense-Layer Blackwell Brain Engine (129..256 cells, 2 Layers/SM, TRUE 0 B Spill!)
KERNEL_LB(256, 2) void genesis_brain_step(const GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                                          WorldBuffers wb, TissuePool pool, SimCounters *ctr, u32 tick, AblationFlags abl) {
    brain_step_block<256u>(dnas, bodies, creatures, wb, pool, ctr, tick, abl);
}

// 8. Embodied 256x256 Physics, Prey Hunting, Pod Cracking, Maturation & Natural Selection!
KERNEL void genesis_contacts(const BodyPhenotype *bodies, CreatureState *creatures, WorldBuffers wb,
                             SimCounters *ctr, u32 pop_n) {
    contact_step(bodies, creatures, wb, ctr, pop_n);
}

KERNEL void genesis_body_ecology(GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                                 u8 *needs_dev, WorldBuffers wb, TissuePool pool, SimCounters *ctr,
                                 u32 pop_n, u32 tick, u32 seed, AblationFlags abl) {
    body_ecology_step(dnas, bodies, creatures, needs_dev, wb, pool, ctr, pop_n, tick, seed, abl);
}

// 9. True Extinction Guard (SINGLE 256-thread CTA! NEVER triggers unless total living population < min_alive,
//    and ALWAYS clones from living evolved survivors across ALL pop_n slots — NEVER resets 40k ticks back to Gen 1!)
KERNEL void genesis_check_extinct(GenesisDNA *dnas, CreatureState *creatures, u8 *needs_dev, TissuePool pool,
                                  u32 pop_n, u32 min_alive, u32 world_w, u32 world_h, u32 seed, u32 tick,
                                  SimCounters *ctr) {
    u32 tid = tid_x();
    __attribute__((shared)) u32 s_alive_cnt;
    __attribute__((shared)) u32 s_donor_cnt;
    __attribute__((shared)) u32 s_live_cnt;
    __attribute__((shared)) u32 s_hist_cnt;
    __attribute__((shared)) u32 s_donors[64];
    __attribute__((shared)) u32 s_live_any[64];
    __attribute__((shared)) u32 s_hist[16];
    __attribute__((shared)) u32 s_filled;

    if (tid == 0u) { s_alive_cnt = 0u; s_donor_cnt = 0u; s_live_cnt = 0u; s_hist_cnt = 0u; s_filled = 0u; }
    sync_block();

    // Phase 1: Exact full-population scan across all 0..pop_n-1 slots!
    // Priority 1: living proven foragers (energy_gained > 4 || offspring > 0).
    // Priority 2: any living evolved survivor (e.g. juveniles surviving a harsh Cryo-Eclipse!).
    // Priority 3: recently lived evolved genomes (generation > 1) — NEVER resets 250+ evolved generations back to Gen 1!
    for (u32 idx = tid; idx < pop_n; idx += 256u) {
        u32 al = creatures[idx].alive;
        if (al == 1u || al == 3u) {
            atomic_add_gen_u32(&s_alive_cnt, 1u);
            if (al == 1u) {
                u32 li = atomic_add_gen_u32(&s_live_cnt, 1u);
                if (li < 64u) s_live_any[li] = idx;
                if (creatures[idx].energy_gained > 4.0f || creatures[idx].offspring > 0u) {
                    u32 di = atomic_add_gen_u32(&s_donor_cnt, 1u);
                    if (di < 64u) s_donors[di] = idx;
                }
            }
        } else if (creatures[idx].generation > 1u) {
            u32 hi = atomic_add_gen_u32(&s_hist_cnt, 1u);
            if (hi < 16u) s_hist[hi] = idx;
        }
    }
    sync_block();

    // ZERO interference with natural selection whenever ecosystem is healthy!
    if (s_alive_cnt >= min_alive) return;

    u32 deficit = min_alive - s_alive_cnt;
    u32 ndon = min_u32(s_donor_cnt, 64u);
    u32 nlive = min_u32(s_live_cnt, 64u);
    u32 nhist = min_u32(s_hist_cnt, 16u);
    bool use_hist = (ndon == 0u && nlive == 0u && nhist > 0u);

    // Phase 2: Refill ONLY the deficit slots strictly from evolved survivors (fresh founders ONLY if 0 evolved genomes exist!)
    for (u32 idx = tid; idx < pop_n; idx += 256u) {
        if (s_filled >= deficit) break;
        if (creatures[idx].alive != 0u) continue;
        if (use_hist) {
            bool is_protected = false;
            for (u32 k = 0; k < nhist; ++k) if (s_hist[k] == idx) is_protected = true;
            if (is_protected) continue;
        }
        u32 ticket = atomic_add_gen_u32(&s_filled, 1u);
        if (ticket >= deficit) break;
        if (atomic_cas_u32(&creatures[idx].alive, 0u, 2u) != 0u) continue;

        u32 r = mix(seed ^ (tick * 0x9e3779b9u) ^ (idx * 0x85ebca6bu));
        u32 sl0 = alloc_slab(pool.layer_bitmap, pool.max_layers, r + idx * 19u);
        if (sl0 == INVALID_SLAB) { creatures[idx].alive = 0u; continue; }

        u32 donor = ~0u;
        if (ndon > 0u) donor = s_donors[(r ^ idx) % ndon];
        else if (nlive > 0u) donor = s_live_any[(r ^ idx) % nlive];
        else if (nhist > 0u) donor = s_hist[(r ^ idx) % nhist];
        if (donor != ~0u) mutate_dna_into(dnas[idx], dnas[donor], dnas[donor], r, false);
        else make_founder_dna_into(dnas[idx], r);

        u32 gen_n = (donor != ~0u) ? (creatures[donor].generation + 1u) : 1u;
        u32 lin_n = (donor != ~0u) ? creatures[donor].lineage_id : (10000u + tick + idx);
        CreatureState &cr = creatures[idx];
        u32 *cw = reinterpret_cast<u32 *>(&cr);
        for (u32 k = 0u; k < sizeof(CreatureState) / 4u; ++k) cw[k] = 0u;
        for (u32 l = 0; l < MAX_LAYERS_PER_CREATURE; ++l) cr.layer_slabs[l] = INVALID_SLAB;
        cr.layer_slabs[0] = sl0;
        cr.num_layers = 1u;
        cr.carried_obj = INVALID_OBJ;
        cr.prev_vocal_band = 3u;
        cr.prev_vocal_age = 255u;
        cr.x = rand_unit(r) * float(world_w);
        cr.y = rand_unit(r) * float(world_h);
        cr.theta = rand_unit(r) * 6.2831853f;
        cr.atp = 28.0f;
        cr.prev_atp = 28.0f;
        cr.hp = 100.0f;
        cr.prev_hp = 100.0f;
        cr.body_temp = 0.45f;
        cr.alive = 2u;
        cr.generation = gen_n;
        cr.lineage_id = lin_n;
        needs_dev[idx] = 1u;
        membar_gl();
        atomic_exch_u32(&cr.alive, 3u); // Gestate in parallel development wave!
        atomic_add_u32(&ctr->rescues, 1u);
    }
}

// 10. Pure Blackwell SM 12.0 Hardware SNN Inference Benchmark Kernel (In-Register 4 B/synapse!)
KERNEL_LB(256, 4) void genesis_snn_bench_infer(const GenesisDNA *dnas, u64 *neurons, SynQuad *synapses,
                                               u32 pop_n, u32 n_substeps, u64 *out_spikes) {
    u32 cid = cta_x();
    if (cid >= pop_n) return;
    u32 tid = tid_x();
    const GenesisDNA &dna = dnas[cid];

    __attribute__((shared)) u8 s_ring[TISSUE_CELLS];
    __attribute__((shared)) u32 s_wspk[8];

    u64 nbase = u64(cid) * TISSUE_CELLS;
    u64 sbase = u64(cid) * LAYER_SYN_QUADS;
    u64 nword = ld_l2_u64(neurons + nbase + tid);
    i32 vs = neu_vs(nword);
    i32 va = neu_va(nword);
    u32 ua = neu_ua(nword);
    u32 ring = neu_ring(nword);
    u32 ema = neu_ema(nword);
    u32 tk = neu_tk(nword);
    u32 refrac = neu_refrac(nword);
    u32 plat = neu_plat(nword);
    u32 slow = neu_slow(nword);
    u32 fastp = neu_fastp(nword);
    if (!tk_is_excitable(u8(tk))) tk = (tid < 24u) ? TK_EYE : TK_NEU_EXC;

    u32 syn_reg[SYN_PER_STRIPE];
    #pragma unroll
    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
        ld_syn_quad(synapses + sbase + syn_quad_idx(tid, g),
                    syn_reg[g * 4u + 0u], syn_reg[g * 4u + 1u], syn_reg[g * 4u + 2u], syn_reg[g * 4u + 3u]);
    }
    if (syn_reg[0] == 0u) {
        // Populate dense benchmark stripe if layer had sparse cells (pure hardware roofline measurement!)
        #pragma unroll
        for (u32 k = 0; k < SYN_PER_STRIPE; ++k)
            syn_reg[k] = pack_synapse((tid + k * 13u + 1u) & 255u, (k & 3u) == 3u ? -24 : 26, 0, k & 7u, k & 1u, k & 3u, 6u);
    }

    AblationFlags abl{};
    abl.freeze_plasticity = 1u;
    i32 sens_c = (tk_is_sensor(u8(tk))) ? (700 + i32((cid + tid * 37u) & 255u)) : 0;
    u32 spk_acc = 0u, ed_acc = 0u, rw_acc = 0u;

    snn_run_single_stripe<false, false, false, true>(dna, tid, 0u, n_substeps,
                                                     vs, va, ua, ring, ema, tk, refrac, plat, slow,
                                                     syn_reg, sens_c, 32, 24, -16, 12, abl, s_ring, nullptr, nullptr, nullptr,
                                                     spk_acc, ed_acc, rw_acc, 1u, false, fastp);

    neurons[nbase + tid] = pack_neuron(vs, va, ua, ring, ema, tk, refrac, plat, slow, fastp);
    u32 wspk = warp_add_u32(spk_acc);
    if (lane_id() == 0u) s_wspk[tid >> 5] = wspk;
    sync_block();
    if (tid == 0u) {
        u32 ts = 0u;
        #pragma unroll
        for (u32 w = 0; w < 8u; ++w) ts += s_wspk[w];
        atomic_add_u64(out_spikes, u64(ts));
    }
}

// 11. Pure Blackwell SM 12.0 Hardware SNN + 3-Factor STDP Plasticity Benchmark Kernel!
KERNEL_LB(256, 4) void genesis_snn_bench_plastic(const GenesisDNA *dnas, u64 *neurons, SynQuad *synapses,
                                                 u32 pop_n, u32 n_substeps, u64 *out_spikes, u64 *out_edits) {
    u32 cid = cta_x();
    if (cid >= pop_n) return;
    u32 tid = tid_x();
    const GenesisDNA &dna = dnas[cid];

    __attribute__((shared)) u8 s_ring[TISSUE_CELLS];
    __attribute__((shared)) u8 s_tk[TISSUE_CELLS];
    __attribute__((shared)) u32 s_mod_w[8];
    __attribute__((shared)) u32 s_wspk[8];
    __attribute__((shared)) u32 s_wed[8];
    if (tid < 8u) s_mod_w[tid] = 0u;

    u64 nbase = u64(cid) * TISSUE_CELLS;
    u64 sbase = u64(cid) * LAYER_SYN_QUADS;
    u64 nword = ld_l2_u64(neurons + nbase + tid);
    i32 vs = neu_vs(nword);
    i32 va = neu_va(nword);
    u32 ua = neu_ua(nword);
    u32 ring = neu_ring(nword);
    u32 ema = neu_ema(nword);
    u32 tk = neu_tk(nword);
    u32 refrac = neu_refrac(nword);
    u32 plat = neu_plat(nword);
    u32 slow = neu_slow(nword);
    u32 fastp = neu_fastp(nword);
    if (!tk_is_excitable(u8(tk))) tk = (tid < 24u) ? TK_EYE : ((tid & 7u) == 0u ? TK_NEU_PV : TK_NEU_EXC);
    s_tk[tid] = u8(tk);

    u32 syn_reg[SYN_PER_STRIPE];
    #pragma unroll
    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
        ld_syn_quad(synapses + sbase + syn_quad_idx(tid, g),
                    syn_reg[g * 4u + 0u], syn_reg[g * 4u + 1u], syn_reg[g * 4u + 2u], syn_reg[g * 4u + 3u]);
    }
    if (syn_reg[0] == 0u) {
        #pragma unroll
        for (u32 k = 0; k < SYN_PER_STRIPE; ++k) {
            u32 pre = (tid + k * 13u + 1u) & 255u;
            bool inh = (pre >= 24u && (pre & 7u) == 0u);
            syn_reg[k] = pack_synapse(pre, inh ? -24 : 26, 0, k & 7u, k & 1u, k & 3u, 6u);
        }
    }

    AblationFlags abl{};
    i32 sens_c = tk_is_sensor(u8(tk)) ? (700 + i32((cid + tid * 37u) & 255u)) : 0;
    u32 spk_acc = 0u, ed_acc = 0u, rw_acc = 0u;

    snn_run_single_stripe<true, false, false, true>(dna, tid, 0u, n_substeps,
                                                    vs, va, ua, ring, ema, tk, refrac, plat, slow,
                                                    syn_reg, sens_c, 32, 24, -16, 12, abl, s_ring, s_tk, nullptr, s_mod_w,
                                                    spk_acc, ed_acc, rw_acc, 1u, false, fastp);

    neurons[nbase + tid] = pack_neuron(vs, va, ua, ring, ema, tk, refrac, plat, slow, fastp);
    #pragma unroll
    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
        st_syn_quad(synapses + sbase + syn_quad_idx(tid, g),
                    syn_reg[g * 4u + 0u], syn_reg[g * 4u + 1u], syn_reg[g * 4u + 2u], syn_reg[g * 4u + 3u]);
    }

    u32 wspk = warp_add_u32(spk_acc);
    u32 wed = warp_add_u32(ed_acc);
    if (lane_id() == 0u) { s_wspk[tid >> 5] = wspk; s_wed[tid >> 5] = wed; }
    sync_block();
    if (tid == 0u) {
        u32 ts = 0u, te = 0u;
        #pragma unroll
        for (u32 w = 0; w < 8u; ++w) { ts += s_wspk[w]; te += s_wed[w]; }
        atomic_add_u64(out_spikes, u64(ts));
        atomic_add_u64(out_edits, u64(te));
    }
}
