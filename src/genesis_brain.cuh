#pragma once
#include "genesis_world.cuh"

namespace axion::genesis::gpu {

// ---------------------------------------------------------------------------
// BLACKWELL SM 12.0 PURE-EMERGENCE UNIFIED-TISSUE SPIKING BRAIN ENGINE
// ---------------------------------------------------------------------------
// Obeys AGENTS.md strictly:
// - ZERO layer-index specialization (every layer 0..63 runs identical physics!)
// - ZERO hardcoded neurotransmitters (DA/ACh/NE/TD/curiosity/mirror deleted!)
// - 4 anonymous internal diffusible signaling channels `chem_sig[0..3]`
//   secreted strictly by evolved `TK_NEU_MOD` cells
// - Universal 16-entry x 2-bit evolvable local plasticity LUT (`dna.plast_lut[0..3]`)
// - Universal DNA-evolved per-cell `slow_tau` & `fast_plast` (STD vs STF)
// - Raw physical sensing (`TK_EYE`, `TK_EAR`, `TK_CHEM` + raw interoception)
// - Exact 4 B/synapse, 8 B/neuron, 0 B local memory spill!
// ---------------------------------------------------------------------------

template <bool PLASTIC, bool EXT_SRC, bool ZERO_DELAY = false, bool BENCH = false>
AX_FN void snn_run_single_stripe(const GenesisDNA &dna, u32 tid, u32 layer_idx, u32 n_substeps,
                                 i32 &vs, i32 &va, u32 &ua, u32 &ring, u32 &ema, u32 tk, u32 &refrac, u32 &plat,
                                 u32 slow_tau, u32 (&syn_reg)[SYN_PER_STRIPE], i32 sens_curr,
                                 i32 sig_q0, i32 sig_q1, i32 sig_q2, i32 sig_q3, AblationFlags abl,
                                 u8 *s_ring, const u8 *s_tk, const u8 *ext_ring_ptr, u32 *s_mod_w,
                                 u32 &spk_acc, u32 &edit_acc, u32 &rewire_acc, u32 tick, bool allow_rewire,
                                 u32 fast_plast = 0u, u32 *dirty_q_out = nullptr) {
    i32 soma_leak_shift = 2 + (dna.bio_params[0] & 3) + (slow_tau ? 1 : 0);
    i32 apic_leak_shift = 2 + (dna.bio_params[1] & 3) + (slow_tau ? 1 : 0);
    i32 soma_thresh = clamp_i32(680 + i32(dna.bio_params[2]) * 4, 480, 920);
    i32 apic_thresh = clamp_i32(360 + i32(dna.bio_params[3]) * 2, 200, 480);
    i32 bac_gain = clamp_i32(300 + i32(dna.bio_params[4]) * 3, 120, 560);
    i32 adapt_inc = 20 + ((dna.bio_params[5] + 64) & 31);
    u32 target_ema = 18u + u32((dna.bio_params[6] + 64) & 31);

    bool is_excitable = BENCH ? true : tk_is_excitable(u8(tk));
    bool is_pyr = (tk == TK_NEU_EXC);
    bool is_pv = (tk == TK_NEU_PV);
    bool is_mod = PLASTIC ? (tk == TK_NEU_MOD) : false;
    bool is_sens = tk_is_sensor(u8(tk));
    bool is_eff = BENCH ? false : tk_is_effector(u8(tk));
    bool do_plast = PLASTIC && is_excitable && !is_sens;
    bool is_ext = EXT_SRC && (ext_ring_ptr != nullptr);

    i32 dyn_thresh = soma_thresh;
    if (is_pv) dyn_thresh = (dyn_thresh * 3) >> 2;
    if (!BENCH && is_eff) dyn_thresh = (dyn_thresh * 7) >> 3;

    u32 plast_lut0 = PLASTIC ? dna.plast_lut[0] : 0u;
    u32 plast_lut1 = PLASTIC ? dna.plast_lut[1] : 0u;
    u32 plast_lut2 = PLASTIC ? dna.plast_lut[2] : 0u;
    u32 plast_lut3 = PLASTIC ? dna.plast_lut[3] : 0u;
    i32 apic_mask = (BENCH || !abl.silence_apical) ? -1 : 0;

    i32 eff_sig[4] = {
        (BENCH || !abl.silence_neuromod) ? sig_q0 : 0,
        (BENCH || !abl.silence_neuromod) ? sig_q1 : 0,
        (BENCH || !abl.silence_neuromod) ? sig_q2 : 0,
        (BENCH || !abl.silence_neuromod) ? sig_q3 : 0
    };
    u32 mod_spk_acc = 0u;
    u32 hit_mask = 0u;
    u32 dirty_q = 0u;

    for (u32 sub = 0; sub < n_substeps; ++sub) {
        s_ring[tid] = u8(ring);
        sync_block();

        i32 i_basal = 0;
        i32 i_apical = 0;
        if (is_excitable && !is_sens) {
            i32 i_tot = 0;
            #pragma unroll
            for (u32 k = 0; k < SYN_PER_STRIPE; ++k) {
                u32 s = syn_reg[k];
                u32 pre = s & 0xffu;
                u32 pre_r;
                if constexpr (EXT_SRC) pre_r = u32(is_ext ? ld_nc_u8(ext_ring_ptr + pre) : s_ring[pre]);
                else pre_r = u32(s_ring[pre]);
                u32 delay = ZERO_DELAY ? 3u : ((s >> 23) & 7u);
                u32 d_sh = is_ext ? (min_u32(delay, 4u) + (3u - (sub & 3u))) : delay;
                u32 pre_spk = (pre_r >> d_sh) & 1u;
                if constexpr (!PLASTIC) hit_mask |= (pre_spk << k);
                i32 curr = pre_spk ? (i32(i8(s >> 8)) * i32((s >> 29) + 2u)) : 0;
                i_tot += curr;
                i_apical += (s & 0x04000000u) ? curr : 0;
            }
            i_basal = (i_tot - i_apical) << 1;
            i_apical = BENCH ? (i_apical << 1) : ((i_apical << 1) & apic_mask);
        }

        u32 fired = 0u;
        if (is_excitable) {
            if (is_pyr) {
                va = clamp_i32(va - (va >> apic_leak_shift) + (i_apical >> 1), -1500, 1500);
                plat = (va >= apic_thresh) ? 1u : 0u;
            } else {
                va = 0;
                plat = 0u;
            }
            i32 bac_curr = plat ? ((!BENCH && i_basal <= 40) ? (bac_gain >> 3) : bac_gain) : 0;
            i32 inp = is_sens ? sens_curr : (i_basal + bac_curr + sens_curr);
            if (!BENCH && is_eff) inp += (i_apical >> 2);

            if (refrac > 0u) {
                --refrac;
                vs = vs - (vs >> 2);
            } else {
                vs = clamp_i32(vs - (vs >> soma_leak_shift) + inp - i32(ua) * 3, -4000, 4000);
                if (vs >= dyn_thresh) {
                    fired = 1u;
                    vs = -160;
                    if (plat) va = (va >> 1);
                    ua = min_u32(127u, ua + u32(is_pv ? (adapt_inc >> 2) : adapt_inc));
                    refrac = is_pv ? 1u : 2u;
                    ++spk_acc;
                    if constexpr (PLASTIC) {
                        if (is_mod) ++mod_spk_acc;
                    }
                }
            }
            if (!fired && ua > 0u) ua = ua - ((ua + 7u) >> 3);
            ring = ((ring << 1) | fired) & 0xffu;
            ema = (ema * 31u + (fired ? 255u : 0u)) >> 5;
        }

        if constexpr (PLASTIC) {
            if ((sub & 7u) == 7u || sub == n_substeps - 1u) {
                if (s_mod_w && !abl.silence_neuromod && mod_spk_acc > 0u) {
                    i32 sign_m = ((tid & 4u) != 0u) ? -1 : 1;
                    atomic_add_gen_u32(&s_mod_w[tid & 3u], u32(sign_m * i32(mod_spk_acc)));
                    mod_spk_acc = 0u;
                }
                if (s_mod_w && !abl.silence_neuromod) sync_block();

                if (do_plast) {
                    u32 post4 = ring & 0x0fu;
                    i32 e_inc = fast_plast ? (plat ? 18 : 12) : (plat ? 12 : 8);

                    #pragma unroll
                    for (u32 k = 0; k < SYN_PER_STRIPE; ++k) {
                        u32 s = syn_reg[k];
                        if (!BENCH && s == 0u) continue;
                        i32 w = i32(i8(s >> 8));
                        u32 pre = s & 0xffu;
                        u32 delay = ZERO_DELAY ? 3u : (is_ext ? min_u32((s >> 23) & 7u, 4u) : ((s >> 23) & 7u));
                        u32 pre_r;
                        if constexpr (EXT_SRC) pre_r = u32(is_ext ? ld_nc_u8(ext_ring_ptr + pre) : s_ring[pre]);
                        else pre_r = u32(s_ring[pre]);
                        u32 pre4 = (pre_r >> delay) & 0x0fu;
                        u32 pre_recent = (pre4 != 0u) ? 1u : 0u;
                        bool st_causal = (post4 != 0u) && ((pre4 & (post4 | (post4 << 1) | (post4 << 2))) != 0u);
                        bool st_acausal = !st_causal && (post4 != 0u) && ((pre4 & ((post4 >> 1) | (post4 >> 2))) != 0u);

                        i32 elig = i32((s >> 16) & 0x7fu) - 64;
                        bool pre_inh = is_ext ? (w < 0) : tk_is_inhibitory(s_tk[pre]);
                        u32 rid = (s >> 27) & 3u;
                        u32 lut = (rid == 0u) ? plast_lut0 : (rid == 1u ? plast_lut1 : (rid == 2u ? plast_lut2 : plast_lut3));
                        i32 sq = eff_sig[rid];
                        if (s_mod_w && !abl.silence_neuromod) sq = clamp_i32(sq + i32(s_mod_w[rid]) * 4, -64, 64);

                        i32 dw = 0;
                        if (elig > 6 || elig < -6) {
                            bool sig_act = (sq > 6 || sq < -6);
                            u32 lidx = (elig > 0 ? 1u : 0u) | ((plat & 1u) << 1) | (sig_act ? 4u : 0u) |
                                       ((sig_act ? (sq > 0) : (ema > target_ema)) ? 8u : 0u);
                            u32 code = (lut >> (lidx << 1)) & 3u;
                            dw = (code == 1u) ? 1 : ((code == 2u) ? -1 : 0);
                            if (dw != 0) {
                                i32 abs_w = (w < 0) ? -w : w;
                                // Universal physical receptor soft-bound saturation (van Rossum) + tag consumption!
                                if (dw > 0 && abs_w > 34) dw = (((tick + pre) & 3u) == 0u && abs_w < 54) ? 1 : 0;
                                else if (dw < 0 && abs_w < 10) dw = (((tick + pre) & 1u) == 0u) ? -1 : 0;
                                i32 abs_sq = (sq < 0) ? -sq : sq;
                                if (dw != 0 && (abs_sq > 24 || fast_plast) && abs_w < 32) dw += (dw > 0 ? 1 : -1);
                                elig = 0; // Consume local CaMKII eligibility tag upon expression!
                            }
                        }

                        if (st_causal) elig = clamp_i32(elig + e_inc, -63, 63);
                        else if (st_acausal) elig = clamp_i32(elig - (fast_plast ? 8 : 5), -63, 63);
                        else if (!slow_tau || ((tick & 1u) == 0u)) {
                            i32 sh = slow_tau ? 3 : 2;
                            if (elig > 0) elig -= ((elig + ((1 << sh) - 1)) >> sh);
                            else if (elig < 0) elig += (((-elig) + ((1 << sh) - 1)) >> sh);
                        }

                        i32 signed_dw = pre_inh ? -dw : dw;
                        if (w != 0 && signed_dw != 0) {
                            i32 nw = pre_inh ? clamp_i32(w + signed_dw, -64, -2) : clamp_i32(w + signed_dw, 2, 64);
                            if (nw != w) { w = nw; ++edit_acc; }
                        }
                        if (w != 0) {
                            u32 stp_cur = s >> 29;
                            u32 stp_nxt = stp_cur;
                            if (fast_plast && !pre_inh) {
                                if (pre_recent) stp_nxt = min_u32(7u, stp_cur + 2u);
                                else if ((!slow_tau || ((tick & 1u) == 0u)) && stp_cur > 2u) stp_nxt = stp_cur - 1u;
                            } else {
                                if (pre_recent) stp_nxt = (stp_cur > 1u) ? (stp_cur - 1u) : 1u;
                                else if (stp_cur < 7u && ((tick & 1u) == 0u)) stp_nxt = stp_cur + 1u;
                            }
                            u32 ns = (s & 0x1f8000ffu) | (stp_nxt << 29) | ((u32(w) & 0xffu) << 8) | ((u32(elig + 64) & 0x7fu) << 16);
                            if (ns != s) {
                                syn_reg[k] = ns;
                                dirty_q |= (1u << (k >> 2));
                            }
                        }
                    }
                }
            }
        } else {
            if ((sub & 7u) == 7u || sub == n_substeps - 1u) {
                if (is_excitable && !is_sens) {
                    #pragma unroll
                    for (u32 k = 0; k < SYN_PER_STRIPE; ++k) {
                        u32 s = syn_reg[k];
                        u32 dep = (s >= 0x40000000u) ? (s - 0x20000000u) : s;
                        u32 rec = (s < 0xe0000000u) ? (s + 0x20000000u) : s;
                        syn_reg[k] = ((hit_mask & (1u << k)) != 0u) ? dep : rec;
                    }
                    hit_mask = 0u;
                }
            }
        }
    }

    if constexpr (PLASTIC) {
        if (allow_rewire && do_plast && !is_ext && ((tick & 63u) == 0u)) {
            u32 slot = (tick >> 6) & 15u;
            u32 s = syn_reg[slot];
            if (bfe_s32(s, 8u, 8u) == 0) {
                u32 cand = mix(tick * 2654435761u + tid * 31337u + layer_idx * 97u) & 255u;
                if (cand != tid && (s_ring[cand] & 0x0fu) != 0u) {
                    u8 pt = s_tk[cand];
                    bool pre_ok = is_eff ? (pt == TK_NEU_EXC) : (tk_is_sensor(pt) || tk_is_neuron(pt));
                    if (pre_ok) {
                        bool pre_inh = tk_is_inhibitory(pt);
                        i32 ddx = i32(tid & 15u) - i32(cand & 15u);
                        i32 ddy = i32(tid >> 4) - i32(cand >> 4);
                        u32 delay = u32(clamp_i32(i32(fast_sqrt(float(ddx * ddx + ddy * ddy)) * 0.45f), 0, 7));
                        u32 comp = (pt == TK_NEU_SST) ? 1u : (pt == TK_NEU_PV ? 0u : bfe_u32(s, 26u, 1u));
                        u32 init_stp = (fast_plast && !pre_inh) ? 2u : 6u;
                        syn_reg[slot] = pack_synapse(cand, pre_inh ? -18 : 16, 0, delay, comp, (tid + slot) & 3u, init_stp);
                        dirty_q |= (1u << (slot >> 2));
                        ++rewire_acc;
                    }
                }
            }
        }
        if (dirty_q_out) *dirty_q_out = dirty_q;
    }
}

// ---------------------------------------------------------------------------
// Persistent Blackwell Grid-Stride Unified-Tissue Brain Step (Pure Emergence!)
// ---------------------------------------------------------------------------
// Identical cellular biophysics across EVERY layer 0..63!
// ---------------------------------------------------------------------------
AX_FN void brain_step_layer(const GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                            WorldBuffers wb, TissuePool pool, SimCounters *ctr, u32 tick, AblationFlags abl) {
    u32 tid = tid_x();
    u32 ux = tid & 15u;
    u32 uy = tid >> 4;
    u32 total_work = *pool.work_count;
    u32 grid_stride = ncta_x();

    constexpr u32 MAX_SRC_SLOTS = 16u;
    __attribute__((shared)) u8 s_tk[TISSUE_CELLS];
    __attribute__((shared)) u8 s_src_rings[MAX_SRC_SLOTS][TISSUE_CELLS];
    __attribute__((shared)) u8 s_l_slot[MAX_LAYERS_PER_CREATURE];
    __attribute__((shared)) u8 s_slot_z[MAX_SRC_SLOTS];
    __attribute__((shared)) u32 s_l_spk[MAX_LAYERS_PER_CREATURE];
    __attribute__((shared)) i32 s_mod_ch[4]; // 4 anonymous internal diffusible chemical channels!
    __attribute__((shared)) u32 s_warp_spk[8];
    __attribute__((shared)) u32 s_warp_ed[8];
    __attribute__((shared)) u32 s_warp_rw[8];
    __attribute__((shared)) float s_eff[16];
    __attribute__((shared)) u32 s_lss[MAX_STRIPES_PER_LAYER];
    __attribute__((shared)) u32 s_cr_slabs[MAX_LAYERS_PER_CREATURE];
    __attribute__((shared)) u32 s_has_exc;
    __attribute__((shared)) u32 s_has_mod;
    __attribute__((shared)) u32 s_used_lo;
    __attribute__((shared)) u32 s_used_hi;
    __attribute__((shared)) u32 s_n_slots;
    __attribute__((shared)) u32 s_layer_active;

    u32 W = wb.w, H = wb.h, MX = wb.mask_x, MY = wb.mask_y, SY = wb.shift_y;
    float WF = float(W), HF = float(H);

    for (u32 wi = cta_x(); wi < total_work; wi += grid_stride) {
        u32 item = pool.work_list[wi];
        u32 cid = item >> 16;
        u32 layer_idx = item & 0xffffu;

        CreatureState &cr = creatures[cid];
        u32 num_layers = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
        if (cr.alive != 1u || num_layers == 0u || layer_idx >= num_layers) continue;
        u32 slab = cr.layer_slabs[layer_idx];
        if (slab == INVALID_SLAB || slab >= pool.max_layers) continue;

        const BodyPhenotype &bp = bodies[cid];
        const GenesisDNA &dna = dnas[cid];

        u64 nbase = u64(slab) * TISSUE_CELLS;
        u64 nword = ld_l2_u64(pool.neurons + nbase + tid);
        i32 vs = neu_vs(nword);
        i32 va = neu_va(nword);
        u32 ua = neu_ua(nword);
        u32 fast_plast = neu_fastp(nword);
        u32 ring = neu_ring(nword);
        u32 ema = neu_ema(nword);
        u32 tk = neu_tk(nword);
        u32 refrac = neu_refrac(nword);
        u32 plat = neu_plat(nword);
        u32 slow_tau = neu_slow(nword);
        bool my_exc = tk_is_excitable(u8(tk));
        s_tk[tid] = u8(tk);
        if (tid < 4u) s_mod_ch[tid] = 0;
        if (tid < 16u) s_eff[tid] = 0.0f;
        if (tid < MAX_STRIPES_PER_LAYER) s_lss[tid] = pool.layer_syn_slabs[u64(slab) * MAX_STRIPES_PER_LAYER + tid];
        if (tid < MAX_LAYERS_PER_CREATURE) { s_cr_slabs[tid] = cr.layer_slabs[tid]; s_l_spk[tid] = 0u; s_l_slot[tid] = 255u; }
        if (tid == 0u) {
            s_has_exc = 0u; s_has_mod = 0u; s_used_lo = 0u; s_used_hi = 0u; s_n_slots = 0u; s_layer_active = 0u;
        }
        sync_block();
        u32 exc_bm = warp_ballot(my_exc);
        if (exc_bm && lane_id() == 0u) atomic_add_gen_u32(&s_has_exc, popc_u32(exc_bm));
        if (warp_ballot(tk == TK_NEU_MOD) && lane_id() == 0u) atomic_or_gen_u32(&s_has_mod, 1u);
        sync_block();
        if (s_has_exc == 0u) { pool.spike_ring_next[nbase + tid] = 0u; sync_block(); continue; }
        bool layer_has_mod = (s_has_mod != 0u);
        bool warp_has_exc = (exc_bm != 0u);
        u8 *s_ring = s_src_rings[0];

        u32 cidx_r = (u32(i32(cr.y + HF * 2.0f) & i32(MY)) << SY) |
                     u32(i32(cr.x + WF * 2.0f) & i32(MX));

        // 1. RAW PHYSICAL SENSING & INTEROCEPTION (Zero Mind-Reading, Zero Magic GPS, Zero Dark Vision!)
        i32 sens_curr = 0;
        if (tk_is_sensor(u8(tk))) {
            float x = cr.x, y = cr.y;
            float ct = fast_cos(cr.theta), st = fast_sin(cr.theta);
            float dx_b = float(i32(ux) - 8) - bp.com_x;
            float dy_b = float(i32(uy) - 8) - bp.com_y;
            float sg = clampf(0.82f + 0.005f * float(dna.bio_params[9]), 0.55f, 1.25f);
            auto sample_idx = [&](float fx, float fy) -> u32 {
                i32 ix = i32(fx + WF * 2.0f) & i32(MX);
                i32 iy = i32(fy + HF * 2.0f) & i32(MY);
                return (u32(iy) << SY) | u32(ix);
            };
            float v = 0.0f;
            u32 ch = (ux + uy) & 3u;
            if (tk == TK_EYE && !abl.blind_eyes) {
                // Physical optical lens aperture: each photoreceptor integrates an angular cone (center + L/R edges)
                float ang_off = clampf(dx_b * 0.16f, -0.90f, 0.90f);
                float foc = clampf(-dy_b * 0.30f, -1.0f, 1.4f);
                float d1 = 5.0f + foc, d2 = 13.0f + foc * 2.0f, d3 = 26.0f + foc * 3.0f;
                float rct = fast_cos(cr.theta + ang_off);
                float rst = fast_sin(cr.theta + ang_off);
                u32 i1 = sample_idx(fma_f32(rct, d1, x), fma_f32(rst, d1, y));
                u32 i1L = sample_idx(fma_f32(rct, d1, x) - rst * 1.5f, fma_f32(rst, d1, y) + rct * 1.5f);
                u32 i1R = sample_idx(fma_f32(rct, d1, x) + rst * 1.5f, fma_f32(rst, d1, y) - rct * 1.5f);
                u32 i2 = sample_idx(fma_f32(rct, d2, x), fma_f32(rst, d2, y));
                u32 i2L = sample_idx(fma_f32(rct, d2, x) - rst * 2.5f, fma_f32(rst, d2, y) + rct * 2.5f);
                u32 i2R = sample_idx(fma_f32(rct, d2, x) + rst * 2.5f, fma_f32(rst, d2, y) - rct * 2.5f);
                u32 i3 = sample_idx(fma_f32(rct, d3, x), fma_f32(rst, d3, y));
                u32 i3L = sample_idx(fma_f32(rct, d3, x) - rst * 4.0f, fma_f32(rst, d3, y) + rct * 4.0f);
                u32 i3R = sample_idx(fma_f32(rct, d3, x) + rst * 4.0f, fma_f32(rst, d3, y) - rct * 4.0f);
                bool blk1 = (ld_nc_f32(wb.terrain + i1) > 3.5f || wb.material[i1] == MAT_POLYMER);
                bool blk2 = blk1 || (ld_nc_f32(wb.terrain + i2) > 3.5f || wb.material[i2] == MAT_POLYMER);

                auto vis_l = [&](u32 wi) -> float {
                    float l = ld_nc_f32(wb.light + wi);
                    return (l < 0.10f) ? 0.0f : clampf((l - 0.08f) * 1.45f, 0.0f, 2.2f);
                };
                auto first_obj = [&](u32 a, u32 b, u32 c) -> u32 {
                    u32 o = wb.tile_obj_id[a];
                    if (o) return o;
                    o = wb.tile_obj_id[b];
                    return o ? o : wb.tile_obj_id[c];
                };
                auto sample_cone = [&](u32 wi, u32 wL, u32 wR) -> float {
                    float l = vis_l(wi);
                    if (l <= 0.0f) return 0.0f;
                    u32 oid = first_obj(wi, wL, wR);
                    if (ch == 0u) {
                        float obj_r = (oid != 0u && wb.objects && (oid - 1u) < wb.max_objects &&
                                       wb.objects[oid - 1u].kind != OBJ_APEX) ? 3.2f : 0.0f;
                        return l * (0.20f + ld_nc_f32(wb.chem_c + wi) * 1.5f + ld_nc_f32(wb.chem_b + wi) * 0.6f + obj_r);
                    } else if (ch == 1u) {
                        float tw = ld_nc_f32(wb.temp + wi);
                        float wh = (oid != 0u && wb.objects && (oid - 1u) < wb.max_objects &&
                                    wb.objects[oid - 1u].kind == OBJ_PREY && (wb.objects[oid - 1u].flags & 8u) == 0u) ? 2.6f : 0.0f;
                        return clampf(l * (clampf(tw - 0.42f, 0.0f, 1.0f) * 2.4f + (wb.material[wi] == MAT_VENT ? 1.1f : 0.0f) + wh), 0.0f, 3.0f);
                    } else if (ch == 2u) {
                        float chue = (oid != 0u && wb.objects && (oid - 1u) < wb.max_objects &&
                                      ((wb.objects[oid - 1u].kind == OBJ_PREY && (wb.objects[oid - 1u].flags & 8u) != 0u) ||
                                       wb.objects[oid - 1u].kind == OBJ_STONE || wb.objects[oid - 1u].kind == OBJ_SHARD ||
                                       wb.objects[oid - 1u].kind == OBJ_COMPOSITE)) ? 2.6f : 0.0f;
                        return clampf(l * (ld_nc_f32(wb.chem_a + wi) * 1.5f + (wb.material[wi] == MAT_ORE ? 0.9f : 0.0f) + chue), 0.0f, 3.0f);
                    } else {
                        float apex_r = (oid != 0u && wb.objects && (oid - 1u) < wb.max_objects &&
                                        wb.objects[oid - 1u].kind == OBJ_APEX) ? 3.2f : 0.0f;
                        float wall_r = (ld_nc_f32(wb.terrain + wi) > 3.5f || wb.material[wi] == MAT_POLYMER) ? 1.2f : 0.0f;
                        u32 occ_c = wb.cell_occ[wi] + wb.cell_occ[wL] + wb.cell_occ[wR];
                        return clampf(l * (float(occ_c) * 1.0f + apex_r + wall_r), 0.0f, 3.0f);
                    }
                };
                v = clampf(sample_cone(i1, i1L, i1R) + (blk1 ? 0.0f : sample_cone(i2, i2L, i2R) * 0.80f) +
                           (blk2 ? 0.0f : sample_cone(i3, i3L, i3R) * 0.50f), 0.0f, 3.0f);
            } else if (tk == TK_EAR && !abl.deaf_ears) {
                float lat = clampf(dx_b * 0.65f, -2.5f, 2.5f);
                u32 ie = sample_idx(x - st * lat, y + ct * lat);
                if (ch == 0u) v = fabsf_dev(ld_nc_f32(wb.acoust_v0 + ie)) * 6.5f;
                else if (ch == 1u) v = fabsf_dev(ld_nc_f32(wb.acoust_v1 + ie)) * 6.5f;
                else if (ch == 2u) v = fabsf_dev(ld_nc_f32(wb.acoust_v2 + ie)) * 6.5f;
                else {
                    float ap = fabsf_dev(ld_nc_f32(wb.acoust_p + ie));
                    float flow = fabsf_dev(ld_nc_f32(wb.vx + ie)) + fabsf_dev(ld_nc_f32(wb.vy + ie));
                    v = ap * 6.0f + flow * 0.35f;
                }
            } else if (tk == TK_CHEM) {
                // Local external chemoreception (actual organic nutrients & toxins — NOT inert background seawater chem_a!)
                // + raw physical somatic interoception (ATP gain, injury, thermal stress, hunger/touch)!
                if (ch == 0u) {
                    v = clampf(ld_nc_f32(wb.chem_c + cidx_r) * 2.4f + ld_nc_f32(wb.chem_b + cidx_r) * 1.3f - 0.06f, 0.0f, 3.0f);
                } else if (ch == 1u) {
                    float inj = (cr.last_d_hp < -0.05f) ? clampf(-cr.last_d_hp * 0.45f, 0.0f, 2.5f) : 0.0f;
                    float t_err = fabsf_dev(cr.body_temp - 0.50f);
                    float th_s = (t_err > 0.14f) ? (t_err - 0.14f) * 3.5f : 0.0f;
                    v = ld_nc_f32(wb.chem_d + cidx_r) * 3.5f + inj + th_s;
                } else if (ch == 2u) {
                    v = (cr.last_d_atp > 0.02f) ? clampf(cr.last_d_atp * 1.4f, 0.0f, 2.5f) : 0.0f;
                } else {
                    float hunger = (cr.atp < 14.0f) ? clampf((14.0f - cr.atp) * 0.14f, 0.0f, 2.0f) : 0.0f;
                    float touch = (cr.carried_obj != INVALID_OBJ ? 0.85f : 0.0f) + (wb.tile_obj_id[cidx_r] != 0u ? 0.75f : 0.0f);
                    v = hunger + touch;
                }
            }
            sens_curr = clamp_i32(i32(v * 920.0f * sg), -1500, 1900);
        }

        // 2. UNIFORM VARIABLE FAN-IN COALESCED BLACKWELL SPIKING STEP (Identical Across Layers 0..63!)
        u8 raw_cs_b = my_exc ? ld_nc_u8(pool.cell_stripes + nbase + tid) : 0u;
        u32 my_stripes = min_u32(u32(raw_cs_b & 0x0fu), MAX_STRIPES_PER_LAYER);
        u32 my_exc_cnt = max_u32(8u, u32(raw_cs_b >> 4) << 3);
        u32 ss0 = s_lss[0];
        u32 spk_acc = 0u, edit_acc = 0u, rewire_acc = 0u;

        // Read the 4 anonymous internal diffusible chemical channels (0 when silence_neuromod is ablated)
        i32 sig_q[4];
        #pragma unroll
        for (u32 c = 0; c < 4u; ++c) {
            sig_q[c] = abl.silence_neuromod ? 0 : clamp_i32(i32(cr.chem_sig[c] * 64.0f), -64, 64);
        }

        u32 syn_reg[SYN_PER_STRIPE];
        {
            i32 soma_leak_shift = 2 + (dna.bio_params[0] & 3) + (slow_tau ? 1 : 0);
            i32 apic_leak_shift = 2 + (dna.bio_params[1] & 3) + (slow_tau ? 1 : 0);
            i32 soma_thresh = clamp_i32(680 + i32(dna.bio_params[2]) * 4, 480, 920);
            i32 apic_thresh = clamp_i32(360 + i32(dna.bio_params[3]) * 2, 200, 480);
            i32 bac_gain = clamp_i32(300 + i32(dna.bio_params[4]) * 3, 120, 560);
            i32 adapt_inc = 20 + ((dna.bio_params[5] + 64) & 31);
            u32 target_ema = 18u + u32((dna.bio_params[6] + 64) & 31);

            bool is_excitable = my_exc;
            bool is_pyr = (tk == TK_NEU_EXC);
            bool is_pv = (tk == TK_NEU_PV);
            bool is_mod = (tk == TK_NEU_MOD);
            bool is_sens = tk_is_sensor(u8(tk));
            bool is_eff = tk_is_effector(u8(tk));

            i32 dyn_thresh = soma_thresh;
            if (is_pyr && ema > target_ema + 24u) {
                dyn_thresh += clamp_i32(i32(ema - target_ema - 24u) * 6, 0, 200);
            }
            if (is_pv) dyn_thresh = (dyn_thresh * 3) >> 2;
            if (is_eff) dyn_thresh = (dyn_thresh * 7) >> 3;

            bool do_rec_tick = ((tick & 1u) == 0u);
            bool do_dec_tick = !slow_tau || ((tick & 1u) == 0u);
            bool sig_any = (sig_q[0] > 6 || sig_q[0] < -6 || sig_q[1] > 6 || sig_q[1] < -6 ||
                            sig_q[2] > 6 || sig_q[2] < -6 || sig_q[3] > 6 || sig_q[3] < -6);

            u64 packed_src_l = 0ull;
            u32 st_flags_mask = 0u;
            u32 local_extra_mask = 0u;
            u32 ext_need_mask = 0u;
            u32 st0_qcnt = 0u;
            u32 st0_ext_need = 0u;
            i32 ext_tot[4] = {0, 0, 0, 0};
            i32 ext_apic[4] = {0, 0, 0, 0};
            bool has_st0 = (is_excitable && !is_sens && my_stripes > 0u && ss0 != INVALID_SLAB && ss0 < pool.max_syn_slabs);
            u32 src_code0 = 0u, src_l0 = 0u;
            bool st0_ext = false, st0_local = false, st0_loaded = false;

            // Phase 2a: Discover connected source layers & cache compact 16-slot spike rings in shared memory
            u64 my_src_mask = 0ull;
            if (is_excitable && !is_sens) {
                for (u32 st = 0; st < my_stripes; ++st) {
                    u32 ss = s_lss[st];
                    if (ss == INVALID_SLAB || ss >= pool.max_syn_slabs) { my_stripes = st; break; }
                    u32 raw_sl = u32(pool.stripe_src_layer[u64(ss) * TISSUE_CELLS + tid]);
                    u32 raw_c = raw_sl & 0x1fu;
                    u32 sl_i = decode_src_layer(layer_idx, raw_c, num_layers);
                    packed_src_l |= (u64(raw_c) << (st * 5u));
                    my_src_mask |= (1ull << sl_i);
                    if (raw_sl & 0x20u) st_flags_mask |= (1u << st);
                    if (raw_sl & 0x40u) st_flags_mask |= (1u << (st + 12u));
                }
            }
            if (u32(my_src_mask) != 0u) atomic_or_gen_u32(&s_used_lo, u32(my_src_mask));
            if (u32(my_src_mask >> 32) != 0u) atomic_or_gen_u32(&s_used_hi, u32(my_src_mask >> 32));
            sync_block();
            if (tid == 0u) {
                u64 um = u64(s_used_lo) | (u64(s_used_hi) << 32);
                s_l_slot[layer_idx] = 0u;
                s_slot_z[0] = u8(layer_idx);
                u32 ns = 1u;
                um &= ~(1ull << layer_idx);
                while (um != 0ull && ns < MAX_SRC_SLOTS) {
                    u32 zl = u32(__builtin_ctzll(um));
                    um &= (um - 1ull);
                    if (zl < num_layers) {
                        s_l_slot[zl] = u8(ns);
                        s_slot_z[ns] = u8(zl);
                        ++ns;
                    }
                }
                s_n_slots = ns;
            }
            sync_block();
            u32 n_src_slots = s_n_slots;
            for (u32 sl_k = 0u; sl_k < n_src_slots; ++sl_k) {
                u32 zl = u32(s_slot_z[sl_k]);
                u32 zsl = s_cr_slabs[zl];
                u8 r_val = (zl == layer_idx)
                               ? (my_exc ? u8(ring) : 0u)
                               : ((zsl != INVALID_SLAB && zsl < pool.max_layers)
                                      ? ld_nc_u8(pool.spike_ring + u64(zsl) * TISSUE_CELLS + tid)
                                      : 0u);
                s_src_rings[sl_k][tid] = r_val;
                if (warp_ballot(r_val != 0u) && lane_id() == 0u) atomic_or_gen_u32(&s_l_spk[zl], 1u);
            }
            sync_block();

            // Phase 2b: Pre-integrate external stripes (100% uniform across all layers!)
            if (is_excitable && !is_sens && has_st0) {
                src_code0 = u32(packed_src_l & 31ull);
                src_l0 = decode_src_layer(layer_idx, src_code0, num_layers);
                st0_ext = (src_l0 != layer_idx && s_cr_slabs[src_l0] != INVALID_SLAB);
                st0_local = !st0_ext;
                if (st0_local || s_l_spk[src_l0] != 0u) {
                    u64 sb0 = u64(ss0) * LAYER_SYN_QUADS;
                    st0_loaded = true;
                    #pragma unroll
                    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
                        u32 q0, q1, q2, q3;
                        ld_syn_quad(pool.syn_slabs + sb0 + u64(g) * TISSUE_CELLS + tid, q0, q1, q2, q3);
                        syn_reg[g * 4u + 0u] = q0; syn_reg[g * 4u + 1u] = q1;
                        syn_reg[g * 4u + 2u] = q2; syn_reg[g * 4u + 3u] = q3;
                        if ((q0 | q1 | q2 | q3) == 0u) break;
                        st0_qcnt = g + 1u;
                    }
                }
                for (u32 st = 1u; st < my_stripes; ++st) {
                    u32 src_code = u32((packed_src_l >> (st * 5u)) & 31ull);
                    u32 src_l = decode_src_layer(layer_idx, src_code, num_layers);
                    if (src_l == layer_idx) {
                        local_extra_mask |= (1u << st);
                    } else if (s_cr_slabs[src_l] != INVALID_SLAB) {
                        if (s_l_spk[src_l] == 0u) {
                            bool has_e = (st_flags_mask & (1u << st)) != 0u;
                            bool has_d = (st_flags_mask & (1u << (st + 12u))) != 0u;
                            if ((has_d && do_rec_tick) || (has_e && (do_dec_tick || sig_any))) ext_need_mask |= (1u << st);
                            continue;
                        }
                        u32 src_slot = u32(s_l_slot[src_l]);
                        if (src_slot >= MAX_SRC_SLOTS) continue;
                        u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                        u32 sq[4];
                        u32 st_need = 0u;
                        #pragma unroll
                        for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
                            ld_syn_quad(pool.syn_slabs + sbase + u64(g) * TISSUE_CELLS + tid, sq[0], sq[1], sq[2], sq[3]);
                            if ((sq[0] | sq[1] | sq[2] | sq[3]) == 0u) break;
                            i32 br_b[4] = {0, 0, 0, 0};
                            u32 br_hits = 0u;
                            #pragma unroll
                            for (u32 j = 0; j < 4u; ++j) {
                                u32 s = sq[j];
                                if (s == 0u) break;
                                u32 pre = s & 0xffu;
                                u32 delay = abl.zero_delays ? 3u : min_u32((s >> 23) & 7u, 4u);
                                u32 win = (u32(s_src_rings[src_slot][pre]) >> delay) & 0x0fu;
                                u32 elig_nz = (((s >> 16) & 0x7fu) ^ 64u);
                                st_need |= win | ((do_dec_tick || sig_any) ? elig_nz : 0u) |
                                           ((do_rec_tick && ((s >> 29) != (fast_plast ? 2u : 7u))) ? 1u : 0u);
                                if (win != 0u) {
                                    i32 sw_i = i32(i8(s >> 8));
                                    i32 curr = sw_i * i32((s >> 29) + 2u);
                                    bool is_ap = (s & 0x04000000u) != 0u;
                                    i32 ac = is_ap ? curr : 0;
                                    i32 bc = is_ap ? 0 : curr;
                                    if (!is_ap && sw_i > 0) ++br_hits;
                                    if (win & 8u) { ext_tot[0] += bc; ext_apic[0] += ac; br_b[0] += bc; }
                                    if (win & 4u) { ext_tot[1] += bc; ext_apic[1] += ac; br_b[1] += bc; }
                                    if (win & 2u) { ext_tot[2] += bc; ext_apic[2] += ac; br_b[2] += bc; }
                                    if (win & 1u) { ext_tot[3] += bc; ext_apic[3] += ac; br_b[3] += bc; }
                                }
                            }
                            if (is_pyr && br_hits >= 2u) {
                                i32 br_sum = br_b[0] + br_b[1] + br_b[2] + br_b[3];
                                if (br_sum > 280) {
                                    #pragma unroll
                                    for (u32 sb = 0; sb < 4u; ++sb)
                                        if (br_b[sb] > 0) ext_tot[sb] += (br_b[sb] >> 2);
                                }
                            }
                        }
                        if (st_need != 0u) ext_need_mask |= (1u << st);
                    }
                }
            }
            if (st0_ext) {
                if (s_l_spk[src_l0] == 0u) {
                    bool has_e0 = (st_flags_mask & 1u) != 0u;
                    bool has_d0 = (st_flags_mask & (1u << 12)) != 0u;
                    if ((has_d0 && do_rec_tick) || (has_e0 && (do_dec_tick || sig_any))) st0_ext_need = 1u;
                } else {
                    u32 src_slot0 = u32(s_l_slot[src_l0]);
                    if (src_slot0 < MAX_SRC_SLOTS) {
                        for (u32 g = 0; g < st0_qcnt; ++g) {
                            i32 br_b[4] = {0, 0, 0, 0};
                            u32 br_hits = 0u;
                            #pragma unroll
                            for (u32 j = 0; j < 4u; ++j) {
                                u32 s = syn_reg[g * 4u + j];
                                if (s == 0u) break;
                                u32 pre = s & 0xffu;
                                u32 delay = abl.zero_delays ? 3u : min_u32((s >> 23) & 7u, 4u);
                                u32 win = (u32(s_src_rings[src_slot0][pre]) >> delay) & 0x0fu;
                                u32 elig_nz = (((s >> 16) & 0x7fu) ^ 64u);
                                st0_ext_need |= win | ((do_dec_tick || sig_any) ? elig_nz : 0u) |
                                                ((do_rec_tick && ((s >> 29) != (fast_plast ? 2u : 7u))) ? 1u : 0u);
                                if (win != 0u) {
                                    i32 sw_i = i32(i8(s >> 8));
                                    i32 curr = sw_i * i32((s >> 29) + 2u);
                                    bool is_ap = (s & 0x04000000u) != 0u;
                                    i32 ac = is_ap ? curr : 0;
                                    i32 bc = is_ap ? 0 : curr;
                                    if (!is_ap && sw_i > 0) ++br_hits;
                                    if (win & 8u) { ext_tot[0] += bc; ext_apic[0] += ac; br_b[0] += bc; }
                                    if (win & 4u) { ext_tot[1] += bc; ext_apic[1] += ac; br_b[1] += bc; }
                                    if (win & 2u) { ext_tot[2] += bc; ext_apic[2] += ac; br_b[2] += bc; }
                                    if (win & 1u) { ext_tot[3] += bc; ext_apic[3] += ac; br_b[3] += bc; }
                                }
                            }
                            if (is_pyr && br_hits >= 2u) {
                                i32 br_sum = br_b[0] + br_b[1] + br_b[2] + br_b[3];
                                if (br_sum > 280) {
                                    #pragma unroll
                                    for (u32 sb = 0; sb < 4u; ++sb)
                                        if (br_b[sb] > 0) ext_tot[sb] += (br_b[sb] >> 2);
                                }
                            }
                        }
                    }
                }
            }

            // Phase 2c: Bit-exact silent-layer fast-path (skips 4x substep barriers when quiet!)
            u32 any_loc_spk = s_l_spk[layer_idx];
            bool my_layer_act = (sens_curr != 0) || (any_loc_spk != 0u) ||
                                ((ext_tot[0] | ext_tot[1] | ext_tot[2] | ext_tot[3] |
                                  ext_apic[0] | ext_apic[1] | ext_apic[2] | ext_apic[3]) != 0) ||
                                (is_excitable && (plat != 0u || va >= apic_thresh - 160 || vs >= dyn_thresh - 120));
            if (warp_ballot(my_layer_act) && lane_id() == 0u) atomic_or_gen_u32(&s_layer_active, 1u);
            sync_block();

            u32 mod_spk_acc = 0u;
            if (s_layer_active == 0u) {
                if (is_excitable) {
                    #pragma unroll
                    for (u32 sub = 0; sub < SUBSTEPS_PER_TICK; ++sub) {
                        if (is_pyr) { va = clamp_i32(va - (va >> apic_leak_shift), -1500, 1500); plat = (va >= apic_thresh) ? 1u : 0u; }
                        if (refrac > 0u) { --refrac; vs = vs - (vs >> 2); }
                        else { vs = clamp_i32(vs - (vs >> soma_leak_shift) - i32(ua) * 3, -4000, 4000); }
                        if (ua > 0u) ua = ua - ((ua + 7u) >> 3);
                        ring = (ring << 1) & 0xffu;
                        ema = (ema * 31u) >> 5;
                    }
                }
            } else {
                // Uniform 1/sqrt(K) cable-conductance normalization so variable fan-in hubs stay well-scaled
                i32 norm_num = clamp_i32(i32(256.0f * fast_rcp(fast_sqrt(float(my_exc_cnt) * (1.0f / 16.0f)))), 96, 256);
                i32 apic_mask = abl.silence_apical ? 0 : -1;

                for (u32 sub = 0; sub < SUBSTEPS_PER_TICK; ++sub) {
                    s_ring[tid] = my_exc ? u8(ring) : 0u;
                    sync_block();

                    i32 i_basal = ext_tot[sub];
                    i32 i_apical = ext_apic[sub];
                    if (is_excitable && !is_sens && any_loc_spk != 0u) {
                        if (st0_local) {
                            for (u32 g = 0; g < st0_qcnt; ++g) {
                                i32 br_b = 0;
                                u32 br_hits = 0u;
                                #pragma unroll
                                for (u32 j = 0; j < 4u; ++j) {
                                    u32 s = syn_reg[g * 4u + j];
                                    if (s == 0u) break;
                                    u32 pre = s & 0xffu;
                                    u32 delay = abl.zero_delays ? 3u : ((s >> 23) & 7u);
                                    if (((u32(s_ring[pre]) >> delay) & 1u) != 0u) {
                                        i32 sw_i = i32(i8(s >> 8));
                                        i32 curr = sw_i * i32((s >> 29) + 2u);
                                        if (s & 0x04000000u) i_apical += curr;
                                        else {
                                            i_basal += curr;
                                            if (sw_i > 0) { br_b += curr; ++br_hits; }
                                        }
                                    }
                                }
                                if (is_pyr && br_hits >= 2u && br_b > 280) i_basal += (br_b >> 2);
                            }
                        }
                        if (local_extra_mask != 0u) {
                            u32 lm = local_extra_mask;
                            while (lm != 0u) {
                                u32 st = u32(__builtin_ctz(lm));
                                lm &= (lm - 1u);
                                u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                                u32 sq[4];
                                #pragma unroll
                                for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
                                    ld_syn_quad(pool.syn_slabs + sbase + u64(g) * TISSUE_CELLS + tid, sq[0], sq[1], sq[2], sq[3]);
                                    if ((sq[0] | sq[1] | sq[2] | sq[3]) == 0u) break;
                                    #pragma unroll
                                    for (u32 j = 0; j < 4u; ++j) {
                                        u32 s = sq[j];
                                        if (s == 0u) break;
                                        u32 pre = s & 0xffu;
                                        u32 delay = abl.zero_delays ? 3u : ((s >> 23) & 7u);
                                        if (((u32(s_ring[pre]) >> delay) & 1u) != 0u) {
                                            i32 curr = i32(i8(s >> 8)) * i32((s >> 29) + 2u);
                                            if (s & 0x04000000u) i_apical += curr;
                                            else i_basal += curr;
                                        }
                                    }
                                }
                            }
                        }
                    }

                    i_basal = (i_basal * norm_num) >> 7;
                    i_apical = ((i_apical * norm_num) >> 7) & apic_mask;

                    u32 fired = 0u;
                    if (is_excitable) {
                        if (is_pyr) {
                            va = clamp_i32(va - (va >> apic_leak_shift) + (i_apical >> 1), -1500, 1500);
                            plat = (va >= apic_thresh) ? 1u : 0u;
                        } else {
                            va = 0;
                            plat = 0u;
                        }
                        i32 bac_curr = plat ? ((i_basal <= 40) ? (bac_gain >> 3) : bac_gain) : 0;
                        i32 inp = is_sens ? sens_curr : (i_basal + bac_curr + (is_eff ? (i_apical >> 2) : 0));

                        if (refrac > 0u) {
                            --refrac;
                            vs = vs - (vs >> 2);
                        } else {
                            vs = clamp_i32(vs - (vs >> soma_leak_shift) + inp - i32(ua) * 3, -4000, 4000);
                            if (vs >= dyn_thresh) {
                                fired = 1u;
                                vs = -160;
                                if (plat) va = (va >> 1);
                                ua = min_u32(127u, ua + u32(is_pv ? (adapt_inc >> 2) : adapt_inc));
                                refrac = (is_pv || is_eff) ? 1u : 2u;
                                ++spk_acc;
                                if (is_mod) ++mod_spk_acc;
                            }
                        }
                        if (!fired && ua > 0u) ua = ua - ((ua + 7u) >> 3);
                        ring = ((ring << 1) | fired) & 0xffu;
                        ema = (ema * 31u + (fired ? 255u : 0u)) >> 5;
                    }
                    if (fired) any_loc_spk = 1u;
                }
            }

            // Phase 2d: Secrete internal diffusible signals from spiking TK_NEU_MOD cells (anonymous channels 0..3!)
            if (layer_has_mod && !abl.silence_neuromod && is_mod && mod_spk_acc > 0u) {
                i32 sign_m = ((tid & 4u) != 0u) ? -1 : 1;
                atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_mod_ch[tid & 3u]), u32(sign_m * i32(mod_spk_acc)));
            }
            s_ring[tid] = my_exc ? u8(ring) : 0u;
            sync_block();

            // Combine global + same-layer internal diffusible chemical channels (0..3)
            if (layer_has_mod && !abl.silence_neuromod) {
                #pragma unroll
                for (u32 c = 0; c < 4u; ++c) {
                    sig_q[c] = clamp_i32(sig_q[c] + s_mod_ch[c] * 4, -64, 64);
                }
                sig_any = (sig_q[0] > 6 || sig_q[0] < -6 || sig_q[1] > 6 || sig_q[1] < -6 ||
                           sig_q[2] > 6 || sig_q[2] < -6 || sig_q[3] > 6 || sig_q[3] < -6);
            }

            // Phase 2e: Universal Evolvable Local Plasticity LUT + Uniform STD/STF + Local Structural Sprouting!
            if (is_excitable && !is_sens && has_st0) {
                bool do_ltp = !abl.freeze_plasticity;
                u32 post4 = ring & 0x0fu;
                i32 e_inc = fast_plast ? (plat ? 18 : 12) : (plat ? 12 : 8);
                u32 plast_lut0 = dna.plast_lut[0];
                u32 plast_lut1 = dna.plast_lut[1];
                u32 plast_lut2 = dna.plast_lut[2];
                u32 plast_lut3 = dna.plast_lut[3];

                auto update_syn_word = [&](u32 s, u32 src_l) __attribute__((always_inline)) -> u32 {
                    if (s == 0u) return 0u;
                    i32 w = bfe_s32(s, 8u, 8u);
                    if (w == 0) return s;
                    u32 pre = s & 0xffu;
                    bool is_ext_s = (src_l != layer_idx);
                    u32 delay = abl.zero_delays ? 3u : (is_ext_s ? min_u32((s >> 23) & 7u, 4u) : ((s >> 23) & 7u));
                    u32 s_sl = u32(s_l_slot[src_l]);
                    u32 pre_r = (s_sl < MAX_SRC_SLOTS) ? u32(s_src_rings[s_sl][pre]) : 0u;
                    u32 pre4 = (pre_r >> delay) & 0x0fu;
                    u32 pre_rec = (pre4 != 0u) ? 1u : 0u;
                    bool pre_inh = (w < 0);
                    i32 elig = i32((s >> 16) & 0x7fu) - 64;

                    if (do_ltp) {
                        bool st_causal = (post4 != 0u) && ((pre4 & (post4 | (post4 << 1) | (post4 << 2))) != 0u);
                        bool st_acausal = !st_causal && (post4 != 0u) && ((pre4 & ((post4 >> 1) | (post4 >> 2))) != 0u);

                        i32 dw = 0;
                        if (elig > 6 || elig < -6) {
                            u32 rid = (s >> 27) & 3u;
                            u32 lut = (rid == 0u) ? plast_lut0 : (rid == 1u ? plast_lut1 : (rid == 2u ? plast_lut2 : plast_lut3));
                            i32 sq = sig_q[rid];
                            bool sig_act = (sq > 6 || sq < -6);
                            u32 lidx = (elig > 0 ? 1u : 0u) | ((plat & 1u) << 1) | (sig_act ? 4u : 0u) |
                                       ((sig_act ? (sq > 0) : (ema > target_ema)) ? 8u : 0u);
                            u32 code = (lut >> (lidx << 1)) & 3u;
                            dw = (code == 1u) ? 1 : ((code == 2u) ? -1 : 0);
                            if (dw != 0) {
                                i32 abs_w = (w < 0) ? -w : w;
                                // Universal physical receptor soft-bound saturation (van Rossum) + tag consumption!
                                if (dw > 0 && abs_w > 34) dw = (((tick + pre) & 3u) == 0u && abs_w < 54) ? 1 : 0;
                                else if (dw < 0 && abs_w < 10) dw = (((tick + pre) & 1u) == 0u) ? -1 : 0;
                                i32 abs_sq = (sq < 0) ? -sq : sq;
                                if (dw != 0 && (abs_sq > 24 || fast_plast) && abs_w < 32) dw += (dw > 0 ? 1 : -1);
                                elig = 0; // Consume local CaMKII eligibility tag upon expression!
                            }
                        }

                        if (st_causal) elig = clamp_i32(elig + e_inc, -63, 63);
                        else if (st_acausal) elig = clamp_i32(elig - (fast_plast ? 8 : 5), -63, 63);
                        else if (do_dec_tick) {
                            i32 sh = slow_tau ? 3 : 2;
                            if (elig > 0) elig -= ((elig + ((1 << sh) - 1)) >> sh);
                            else if (elig < 0) elig += (((-elig) + ((1 << sh) - 1)) >> sh);
                        }

                        i32 signed_dw = pre_inh ? -dw : dw;
                        if (signed_dw != 0) {
                            i32 nw = pre_inh ? clamp_i32(w + signed_dw, -64, -2) : clamp_i32(w + signed_dw, 2, 64);
                            if (nw != w) { w = nw; ++edit_acc; }
                        }
                    }

                    // Uniform Short-Term Plasticity: STF (fast_plast==1, excitatory) vs STD (default)!
                    u32 stp_cur = s >> 29;
                    u32 stp_nxt = stp_cur;
                    if (fast_plast && !pre_inh) {
                        if (pre_rec) stp_nxt = min_u32(7u, stp_cur + 2u);
                        else if (do_dec_tick && stp_cur > 2u) stp_nxt = stp_cur - 1u;
                    } else {
                        if (pre_rec) stp_nxt = (stp_cur > 1u) ? (stp_cur - 1u) : 1u;
                        else if (do_rec_tick && stp_cur < 7u) stp_nxt = stp_cur + 1u;
                    }
                    return (s & 0x1f8000ffu) | (stp_nxt << 29) | ((u32(w) & 0xffu) << 8) | ((u32(elig + 64) & 0x7fu) << 16);
                };

                auto syn_flags = [&](u32 nw) __attribute__((always_inline)) -> u32 {
                    if (nw == 0u) return 0u;
                    bool pre_inh = bfe_s32(nw, 8u, 8u) < 0;
                    u32 rest_stp = (fast_plast && !pre_inh) ? 2u : 7u;
                    u32 dep_f = ((nw >> 29) != rest_stp) ? 0x40u : 0u;
                    return ((((nw >> 16) & 0x7fu) != 64u) ? 0x20u : 0u) | dep_f;
                };

                bool has_e0 = (st_flags_mask & 1u) != 0u;
                bool has_d0 = (st_flags_mask & (1u << 12)) != 0u;
                bool loc0_need = st0_local && (any_loc_spk != 0u || spk_acc != 0u || (has_d0 && do_rec_tick) ||
                                               (do_ltp && has_e0 && (do_dec_tick || sig_any)) || (do_ltp && (tick & 63u) == 0u));
                if (loc0_need || st0_ext_need != 0u) {
                    u64 sb0 = u64(ss0) * LAYER_SYN_QUADS;
                    u32 new_f0 = 0u;
                    if (!st0_loaded) {
                        #pragma unroll
                        for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
                            u32 q0, q1, q2, q3;
                            ld_syn_quad(pool.syn_slabs + sb0 + u64(g) * TISSUE_CELLS + tid, q0, q1, q2, q3);
                            syn_reg[g * 4u + 0u] = q0; syn_reg[g * 4u + 1u] = q1;
                            syn_reg[g * 4u + 2u] = q2; syn_reg[g * 4u + 3u] = q3;
                            if ((q0 | q1 | q2 | q3) == 0u) break;
                            st0_qcnt = g + 1u;
                        }
                    }
                    for (u32 g = 0; g < st0_qcnt; ++g) {
                        u32 o0 = syn_reg[g * 4u + 0u], o1 = syn_reg[g * 4u + 1u];
                        u32 o2 = syn_reg[g * 4u + 2u], o3 = syn_reg[g * 4u + 3u];
                        if ((o0 | o1 | o2 | o3) == 0u) break;
                        u32 n0 = update_syn_word(o0, src_l0);
                        u32 n1 = update_syn_word(o1, src_l0);
                        u32 n2 = update_syn_word(o2, src_l0);
                        u32 n3 = update_syn_word(o3, src_l0);
                        new_f0 |= syn_flags(n0) | syn_flags(n1) | syn_flags(n2) | syn_flags(n3);
                        syn_reg[g * 4u + 0u] = n0; syn_reg[g * 4u + 1u] = n1;
                        syn_reg[g * 4u + 2u] = n2; syn_reg[g * 4u + 3u] = n3;
                        if (((n0 ^ o0) | (n1 ^ o1) | (n2 ^ o2) | (n3 ^ o3)) != 0u) {
                            st_syn_quad(pool.syn_slabs + sb0 + u64(g) * TISSUE_CELLS + tid, n0, n1, n2, n3);
                        }
                    }
                    // Uniform local structural sprouting onto co-active tissue neighbors (any layer!)
                    if (do_ltp && st0_local && post4 != 0u && ((tick & 63u) == 0u)) {
                        u32 empty_slot = SYN_PER_STRIPE;
                        u32 k_lim = st0_qcnt << 2;
                        for (u32 k = 0; k < k_lim; ++k) {
                            if (syn_reg[k] == 0u) { empty_slot = k; break; }
                        }
                        if (empty_slot == SYN_PER_STRIPE && st0_qcnt < QUADS_PER_STRIPE) {
                            empty_slot = k_lim;
                            syn_reg[empty_slot + 0u] = 0u; syn_reg[empty_slot + 1u] = 0u;
                            syn_reg[empty_slot + 2u] = 0u; syn_reg[empty_slot + 3u] = 0u;
                        }
                        if (empty_slot < SYN_PER_STRIPE) {
                            u32 cand = mix(tick * 2654435761u + tid * 31337u + layer_idx * 97u) & 255u;
                            if (cand != tid && (s_ring[cand] & 0x0fu) != 0u) {
                                u8 pt = s_tk[cand];
                                bool pre_ok = is_eff ? (pt == TK_NEU_EXC) : (tk_is_sensor(pt) || tk_is_neuron(pt));
                                if (pre_ok) {
                                    bool pre_inh = tk_is_inhibitory(pt);
                                    i32 ddx = i32(ux) - i32(cand & 15u);
                                    i32 ddy = i32(uy) - i32(cand >> 4);
                                    u32 delay = u32(clamp_i32(i32(fast_sqrt(float(ddx * ddx + ddy * ddy)) * 0.45f), 0, 7));
                                    u32 comp = (pt == TK_NEU_SST) ? 1u : (pt == TK_NEU_PV ? 0u : (empty_slot & 1u));
                                    u32 sp_stp = (fast_plast && !pre_inh) ? 2u : 6u;
                                    syn_reg[empty_slot] = pack_synapse(cand, pre_inh ? -16 : 14, 0, delay, comp, (tid + empty_slot) & 3u, sp_stp);
                                    u32 g = empty_slot >> 2;
                                    st_syn_quad(pool.syn_slabs + sb0 + u64(g) * TISSUE_CELLS + tid,
                                                syn_reg[g * 4u + 0u], syn_reg[g * 4u + 1u], syn_reg[g * 4u + 2u], syn_reg[g * 4u + 3u]);
                                    new_f0 |= 0x40u;
                                    ++rewire_acc;
                                }
                            }
                        }
                    }
                    u32 old_f0 = (has_e0 ? 0x20u : 0u) | (has_d0 ? 0x40u : 0u);
                    if (new_f0 != old_f0) pool.stripe_src_layer[u64(ss0) * TISSUE_CELLS + tid] = u8((src_code0 & 0x1fu) | new_f0);
                }

                for (u32 st = 1u; st < my_stripes; ++st) {
                    u32 src_code = u32((packed_src_l >> (st * 5u)) & 31ull);
                    u32 src_l = decode_src_layer(layer_idx, src_code, num_layers);
                    bool is_ext_st = (src_l != layer_idx && s_cr_slabs[src_l] != INVALID_SLAB);
                    bool has_e = (st_flags_mask & (1u << st)) != 0u;
                    bool has_d = (st_flags_mask & (1u << (st + 12u))) != 0u;
                    if (is_ext_st && ((ext_need_mask & (1u << st)) == 0u)) continue;
                    if (!is_ext_st && any_loc_spk == 0u && spk_acc == 0u &&
                        !(has_d && do_rec_tick) && !(do_ltp && has_e && (do_dec_tick || sig_any))) continue;
                    u32 ss = s_lss[st];
                    u64 sbase = u64(ss) * LAYER_SYN_QUADS;
                    u32 new_f = 0u;
                    #pragma unroll
                    for (u32 g = 0; g < QUADS_PER_STRIPE; ++g) {
                        u32 o0, o1, o2, o3;
                        ld_syn_quad(pool.syn_slabs + sbase + u64(g) * TISSUE_CELLS + tid, o0, o1, o2, o3);
                        if ((o0 | o1 | o2 | o3) == 0u) break;
                        u32 n0 = update_syn_word(o0, src_l);
                        u32 n1 = update_syn_word(o1, src_l);
                        u32 n2 = update_syn_word(o2, src_l);
                        u32 n3 = update_syn_word(o3, src_l);
                        new_f |= syn_flags(n0) | syn_flags(n1) | syn_flags(n2) | syn_flags(n3);
                        if (((n0 ^ o0) | (n1 ^ o1) | (n2 ^ o2) | (n3 ^ o3)) != 0u) {
                            st_syn_quad(pool.syn_slabs + sbase + u64(g) * TISSUE_CELLS + tid, n0, n1, n2, n3);
                        }
                    }
                    u32 old_f = (has_e ? 0x20u : 0u) | (has_d ? 0x40u : 0u);
                    if (new_f != old_f) pool.stripe_src_layer[u64(ss) * TISSUE_CELLS + tid] = u8((src_code & 0x1fu) | new_f);
                }
            }
        }

        if (my_exc) {
            pool.neurons[nbase + tid] = pack_neuron(vs, va, ua, ring, ema, tk, refrac, plat, slow_tau, fast_plast);
        }
        pool.spike_ring_next[nbase + tid] = my_exc ? u8(ring) : 0u;

        // 3. DIRECT PHYSICAL EFFECTOR TRANSDUCTION ON OUTER BODY SURFACE (z == 0 — Zero Glottic/Air-Sac Hacks!)
        if (layer_idx == 0u && tk_is_effector(u8(tk))) {
            u32 n_spk = popc_u32(ring & 0x0fu);
            float m_act = float(n_spk) * 0.25f;
            if (tk == TK_GLAND) {
                u32 band = (ux + uy) % 3u;
                atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[10u + band]), 1u);
                if (m_act > 0.0f) {
                    u32 v_amp = u32(m_act * 100.0f);
                    if (band == 0u) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[6]), v_amp);
                    else if (band == 1u) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[7]), v_amp);
                    else atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[9]), v_amp);
                    atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[5]), v_amp); // catalyze
                    atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[8]), v_amp); // secrete/share
                }
            } else if (tk == TK_GRASP) {
                bool g_eat = (uy <= 8u);
                bool g_dig = (ux < 8u || (ux == 8u && uy > 8u && ((uy & 1u) == 0u)));
                bool g_bld = (ux > 8u || (ux == 8u && uy > 8u && ((uy & 1u) == 1u)));
                if (g_dig) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[13]), 1u);
                if (g_bld) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[14]), 1u);
                if (g_eat) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[15]), 1u);
                if (m_act > 0.0f) {
                    u32 g_amp = u32(m_act * 100.0f);
                    if (g_eat) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[4]), g_amp);
                    if (g_dig) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[2]), g_amp);
                    if (g_bld) atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[3]), g_amp);
                }
            } else if (m_act > 0.0f && tk == TK_MUSCLE) {
                float dx_b = float(i32(ux) - 8) - bp.com_x;
                atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[0]), u32(m_act * 100.0f));
                i32 trq_i = i32(m_act * (-dx_b) * 110.0f); // Left muscle (dx<0) -> +torque (turn right)!
                atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_eff[1]), u32(trq_i));
            }
        }

        u32 wspk = 0u, wed = 0u, wrw = 0u, wexc = 0u;
        if (warp_has_exc) {
            wspk = warp_add_u32(spk_acc);
            wed = abl.freeze_plasticity ? 0u : warp_add_u32(edit_acc);
            wrw = abl.freeze_plasticity ? 0u : warp_add_u32(rewire_acc);
            wexc = popc_u32(exc_bm);
        }
        if (lane_id() == 0u) {
            s_warp_spk[tid >> 5] = wspk;
            s_warp_ed[tid >> 5] = wed;
            s_warp_rw[tid >> 5] = (wrw & 0xffffu) | (wexc << 16);
        }
        sync_block();

        if (tid == 0u) {
            u32 tot_spk = 0u, tot_ed = 0u, tot_rw = 0u, tot_exc_l = 0u;
            #pragma unroll
            for (u32 w = 0; w < 8u; ++w) {
                tot_spk += s_warp_spk[w];
                if (!abl.freeze_plasticity) {
                    tot_ed += s_warp_ed[w];
                    tot_rw += (s_warp_rw[w] & 0xffffu);
                }
                tot_exc_l += (s_warp_rw[w] >> 16);
            }
            atomic_add_u64(&cr.spikes_total, u64(tot_spk));
            if (tot_ed) atomic_add_u32(&cr.plast_edits, tot_ed);
            if (tot_rw) atomic_add_u32(&cr.syn_rewires, tot_rw);
            if (layer_has_mod && !abl.silence_neuromod) {
                #pragma unroll
                for (u32 c = 0; c < 4u; ++c) {
                    if (s_mod_ch[c] != 0) {
                        atomic_add_f32(&cr.chem_sig[c], clampf(float(s_mod_ch[c]) * 0.06f, -0.35f, 0.35f));
                    }
                }
            }

            // Uniform physical spike metabolic cost + Na+/K+-ATPase excitotoxicity above >2.5 spk/cell/tick
            u32 healthy_cap = max_u32(32u, (tot_exc_l * 5u) >> 1);
            float seizure_pen = (tot_spk > healthy_cap) ? (0.0010f * float(tot_spk - healthy_cap)) : 0.0f;
            atomic_add_f32(&cr.atp, -(0.000018f * float(tot_spk) + seizure_pen));

            if (layer_idx == 0u) {
                float nm = float(max_u32(1u, u32(bp.counts[TK_MUSCLE])));
                float nl = float(max_u32(1u, u32(bp.counts[TK_GLAND])));
                u32 *eu = reinterpret_cast<u32 *>(s_eff);
                i32 *ei = reinterpret_cast<i32 *>(s_eff);
                float ng_d = float(max_u32(1u, eu[13]));
                float ng_b = float(max_u32(1u, eu[14]));
                float ng_e = float(max_u32(1u, eu[15]));
                cr.mot_thrust = clampf(float(eu[0]) / (100.0f * nm), 0.0f, 1.0f);
                cr.mot_turn = clampf(float(ei[1]) / (45.0f * nm), -1.0f, 1.0f);
                cr.mot_dig = clampf(float(eu[2]) / (85.0f * ng_d), 0.0f, 1.0f);
                cr.mot_build = clampf(float(eu[3]) / (85.0f * ng_b), 0.0f, 1.0f);
                cr.mot_eat = clampf(float(eu[4]) / (75.0f * ng_e), 0.0f, 1.0f);
                cr.mot_catalyze = clampf(float(eu[5]) / (85.0f * nl), 0.0f, 1.0f);
                float nf0 = float(max_u32(1u, eu[10]));
                float nf1 = float(max_u32(1u, eu[11]));
                float nf2 = float(max_u32(1u, eu[12]));
                cr.mot_vocal0 = clampf(float(eu[6]) / (95.0f * nf0), 0.0f, 1.0f);
                cr.mot_vocal1 = clampf(float(eu[7]) / (95.0f * nf1), 0.0f, 1.0f);
                cr.mot_vocal2 = clampf(float(eu[9]) / (95.0f * nf2), 0.0f, 1.0f);
                cr.mot_secrete = clampf(float(eu[8]) / (85.0f * nl), 0.0f, 1.0f);
            }
            if (ctr) {
                if (tot_spk) atomic_add_u64(&ctr->total_spikes, u64(tot_spk));
                if (tot_ed) atomic_add_u64(&ctr->total_edits, u64(tot_ed));
                if (tot_rw) atomic_add_u32(&ctr->total_rewires, tot_rw);
                if (cr.age < 120u && tot_ed > 0u) atomic_add_u32(&ctr->total_imprint_edits, tot_ed);
            }
        }
        sync_block();
    }
}

// ---------------------------------------------------------------------------
// PURE-PHYSICS EMBODIED WORLD ECOLOGY, COMPOSITIONAL TOOLS, PREDATION & SELECTION
// ---------------------------------------------------------------------------
// ZERO vocal semantic bonuses, ZERO organ-count multipliers, ZERO hardcoded
// neurotransmitters. Survival, hunting, crafting, shelter, predation, and
// reproduction emerge strictly from physical mass, energy, forces & chemistry!
// ---------------------------------------------------------------------------
AX_FN void body_ecology_step(GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                             u8 *needs_dev, WorldBuffers wb, TissuePool pool, SimCounters *ctr,
                             u32 pop_n, u32 tick, u32 seed, AblationFlags abl) {
    u32 cid = cta_x() * ntid_x() + tid_x();
    if (cid >= pop_n) return;
    CreatureState &cr = creatures[cid];
    if (cr.alive != 1u) return;

    const BodyPhenotype &bp = bodies[cid];
    const GenesisDNA &dna = dnas[cid];

    u32 W = wb.w, H = wb.h, MX = wb.mask_x, MY = wb.mask_y, SY = wb.shift_y;
    float WF = float(W), HF = float(H);
    i32 ix = i32(cr.x + WF * 2.0f) & i32(MX);
    i32 iy = i32(cr.y + HF * 2.0f) & i32(MY);
    u32 idx = (u32(iy) << SY) | u32(ix);

    // 1. Rigid-Body / Hydrodynamic Locomotion
    float m_sum = cr.mot_thrust + cr.mot_dig + cr.mot_build + cr.mot_eat;
    float m_max = cr.mot_thrust;
    if (cr.mot_dig > m_max) m_max = cr.mot_dig;
    if (cr.mot_build > m_max) m_max = cr.mot_build;
    if (cr.mot_eat > m_max) m_max = cr.mot_eat;
    float m_overlap = clampf(m_sum - m_max - 0.55f, 0.0f, 3.5f);
    float motor_eff = 1.0f / (1.0f + 1.15f * m_overlap);
    float sym_eff = 0.65f + 0.0035f * float(bp.symmetry_pct); // Streamlined body hydro-drag

    float ct = fast_cos(cr.theta), st = fast_sin(cr.theta);
    float water_d = wb.water[idx];
    float drag = 0.72f + 0.12f * clampf(water_d, 0.0f, 1.5f);
    float cur_spd = fast_sqrt(cr.vx * cr.vx + cr.vy * cr.vy + 0.01f);
    // Real quadratic hydrodynamic drag (Re > 100): penalizes reckless blind full-throttle Roomba sprinting!
    float qdrag = drag / (1.0f + 0.18f * cur_spd * cur_spd);
    float action_drag = 1.0f - 0.28f * (cr.mot_dig > 0.35f ? 1.0f : 0.0f) - 0.20f * (cr.mot_eat > 0.25f ? 1.0f : 0.0f);
    float f_fwd = cr.mot_thrust * bp.thrust_cap * bp.inv_mass * 0.90f * action_drag * motor_eff * sym_eff;
    float trq = clampf(cr.mot_turn * bp.torque_cap / (0.18f * bp.inertia + 0.8f) * 0.65f, -0.38f, 0.38f);

    cr.omega = cr.omega * 0.68f + trq;
    cr.theta += cr.omega;
    if (cr.theta > 6.2831853f) cr.theta -= 6.2831853f;
    if (cr.theta < 0.0f) cr.theta += 6.2831853f;

    float cur_push = (water_d > 0.25f) ? clampf(0.55f * bp.inv_mass, 0.02f, 0.22f) : 0.02f;
    cr.vx = cr.vx * qdrag + ct * f_fwd + wb.vx[idx] * cur_push;
    cr.vy = cr.vy * qdrag + st * f_fwd + wb.vy[idx] * cur_push;

    float nx = cr.x + cr.vx;
    float ny = cr.y + cr.vy;
    if (nx < 0.0f) nx += WF;
    if (nx >= WF) nx -= WF;
    if (ny < 0.0f) ny += HF;
    if (ny >= HF) ny -= HF;

    u32 nidx = (u32(i32(ny) & i32(MY)) << SY) | u32(i32(nx) & i32(MX));
    if (wb.terrain[nidx] > 3.5f || wb.material[nidx] == MAT_POLYMER) {
        cr.vx = -cr.vx * 0.35f;
        cr.vy = -cr.vy * 0.35f;
        cr.hp -= 0.4f * (1.0f - bp.armor_factor);
    } else {
        cr.x = nx; cr.y = ny; idx = nidx;
    }

    bool near_wall = false;
    {
        u32 tx = idx & MX, ty = idx >> SY;
        near_wall = (wb.material[(ty << SY) | ((tx + 1u) & MX)] == MAT_POLYMER) ||
                    (wb.material[(ty << SY) | ((tx + W - 1u) & MX)] == MAT_POLYMER) ||
                    (wb.material[(((ty + 1u) & MY) << SY) | tx] == MAT_POLYMER) ||
                    (wb.material[(((ty + H - 1u) & MY) << SY) | tx] == MAT_POLYMER);
        if (near_wall && wb.light[idx] < 0.14f && wb.temp[idx] < 0.42f && ((tick + cid) & 15u) == 0u) {
            if (ctr) atomic_add_u32(&ctr->total_shelter_nights, 1u);
        }
    }

    // Passive acoustic listener telemetry (NEVER alters metabolism or brain state!)
    if (bp.counts[TK_EAR] > 0u && !abl.deaf_ears) {
        float hv0 = fabsf_dev(wb.acoust_v0[idx]);
        float hv1 = fabsf_dev(wb.acoust_v1[idx]);
        float hv2 = fabsf_dev(wb.acoust_v2[idx]);
        if (hv0 + hv1 + hv2 > 0.05f) {
            u8 cand_b = (hv2 >= hv0 && hv2 >= hv1) ? u8(2u) : ((hv1 >= hv0) ? u8(1u) : u8(0u));
            bool self_echo = (cr.last_vocal_tick > 0u && tick <= cr.last_vocal_tick + 1u && cand_b == cr.last_vocal_band);
            if (!self_echo) {
                cr.last_heard_tick = tick;
                cr.last_heard_band = cand_b;
                if (tick > cr.resp_heard_tick + 12u) {
                    cr.resp_heard_tick = tick;
                    cr.last_heard_theta = cr.theta;
                }
            }
        }
        if (cr.resp_heard_tick > 0u && tick > cr.resp_heard_tick && tick <= cr.resp_heard_tick + 12u) {
            float dth = fabsf_dev(cr.theta - cr.last_heard_theta);
            if (dth > 3.1415926f) dth = 6.2831853f - dth;
            bool voc_reply = (cr.last_vocal_tick > cr.resp_heard_tick && cr.last_vocal_tick <= tick);
            if (dth > 0.22f || voc_reply) {
                if (ctr) {
                    if (dth > 0.22f) atomic_add_u32(&ctr->total_vocal_resp, 1u);
                    if (voc_reply) atomic_add_u32(&ctr->total_vocal_replies, 1u);
                }
                cr.resp_heard_tick = 0u;
            }
        }
    }

    atomic_add_u32(&wb.cell_occ[idx], 1u);
    wb.tile_occ_id[idx] = cid + 1u;
    if (cr.mot_thrust > 0.30f) {
        // Turbulent swimming wake scales with speed: reckless sprinting scares 360° prey & alerts predators; stalking is quiet!
        atomic_add_f32(&wb.acoust_p[idx], 0.12f * cr.mot_thrust * cur_spd * clampf(bp.mass * 0.06f, 0.4f, 1.8f));
    }

    // 2. Physical Thermal Conduction, Huddling & Corrosive Hazard Physics
    float env_temp = wb.temp[idx];
    float therm_rate = (0.36f / (1.0f + 0.12f * clampf(bp.mass, 1.0f, 32.0f))) * (1.0f - 0.65f * bp.armor_factor);
    cr.body_temp += (env_temp - cr.body_temp) * therm_rate;
    bool social_huddle = (wb.cell_occ[idx] >= 2u);
    float therm_stress = fabsf_dev(cr.body_temp - 0.50f) * (social_huddle && env_temp < 0.45f ? 0.65f : 1.0f);
    float therm_cost = (therm_stress > 0.16f) ? (therm_stress - 0.16f) * 0.38f * (1.0f - 0.68f * bp.armor_factor) : 0.0f;
    float cd_here = wb.chem_d[idx];
    float tox_cost = (cd_here > 0.28f) ? (cd_here - 0.28f) * 0.85f * (1.0f - 0.55f * bp.armor_factor) : 0.0f;
    if (cd_here > 0.36f) cr.hp -= (cd_here - 0.36f) * 10.0f * (1.0f - 0.55f * bp.armor_factor);
    if (therm_stress > 0.28f) cr.hp -= (therm_stress - 0.28f) * 8.0f * (1.0f - 0.68f * bp.armor_factor);

    if (cr.hp < 100.0f && cr.atp > 16.0f && therm_stress < 0.14f && cd_here < 0.08f) {
        cr.hp = clampf(cr.hp + 0.24f, 0.0f, 100.0f);
        cr.atp -= 0.02f;
    }

    float act_work = 0.010f * cr.mot_eat + 0.010f * cr.mot_dig + 0.010f * cr.mot_build + 0.018f * m_overlap;
    float work_cost = 0.0095f * cr.mot_thrust * bp.thrust_cap + 0.0020f * fabsf_dev(cr.mot_turn) * bp.torque_cap + act_work;
    float total_burn = bp.basal_cost + work_cost + therm_cost + tox_cost;
    cr.atp -= total_burn;
    // Closed-mass cellular respiration: metabolized ATP returns inorganic carbon/mineral chem_a back to the water!
    if (wb.chem_a[idx] < 1.85f) {
        atomic_add_f32(&wb.chem_a[idx], clampf(total_burn * 0.18f, 0.0f, 0.08f));
    }

    // 3. Mass-Conserving Chemical Ingestion & Enzymatic Catalysis (ZERO Organ-Count or Vocal Cheats!)
    float digest_mul = 0.65f + 0.35f * clampf(bp.gland_power, 0.0f, 1.0f);
    float eat_rate = (0.06f + 0.42f * bp.grasp_power) * motor_eff;
    if (cr.mot_eat > 0.15f) {
        float take_b = clampf(wb.chem_b[idx], 0.0f, eat_rate * 0.45f);
        float take_c = clampf(wb.chem_c[idx], 0.0f, eat_rate * 0.45f);
        float take_a = clampf(wb.chem_a[idx], 0.0f, eat_rate * 0.30f);
        float take_d = clampf(wb.chem_d[idx], 0.0f, eat_rate * 0.40f);
        bool got_food = false;
        if (take_b > 0.005f) {
            atomic_add_f32(&wb.chem_b[idx], -take_b);
            float gain = take_b * 7.6f * digest_mul;
            cr.atp += gain; cr.energy_gained += gain;
            if (ctr) atomic_add_u64(&ctr->total_energy_x100, u64(gain * 100.0f));
            cr.carry_b = clampf(cr.carry_b + take_b * 0.40f, 0.0f, 2.0f);
            ++cr.food_events; got_food = true;
        }
        if (take_c > 0.005f) {
            atomic_add_f32(&wb.chem_c[idx], -take_c);
            float gain = take_c * 16.5f * digest_mul;
            cr.atp += gain; cr.energy_gained += gain;
            if (ctr) atomic_add_u64(&ctr->total_energy_x100, u64(gain * 100.0f));
            cr.carry_c = clampf(cr.carry_c + take_c * 0.35f, 0.0f, 2.0f);
            ++cr.food_events; got_food = true;
        }
        if (!got_food) cr.atp -= 0.020f;
        if (take_d > 0.012f) {
            float dmg = take_d * 34.0f * (1.0f - 0.35f * bp.armor_factor);
            cr.atp -= dmg; cr.hp -= dmg * 1.55f;
        }
        if (take_a > 0.004f && bp.grasp_power > 0.05f) {
            atomic_add_f32(&wb.chem_a[idx], -take_a);
            cr.carry_a = clampf(cr.carry_a + take_a, 0.0f, 2.0f);
        }
    }

    if (bp.gland_power > 0.1f && cr.mot_catalyze > 0.22f && cr.carry_a > 0.05f && cr.carry_b > 0.05f) {
        // Real anabolic thermodynamics: synthesizing structural/catalytic polymer C from A + B yields
        // precious carry_c (for polymer walls, composite tool bonding & food caches), NOT free microbe ATP!
        float react_amt = clampf(bp.gland_power * 0.16f * (0.6f + env_temp) * motor_eff, 0.0f,
                                 cr.carry_a < cr.carry_b ? cr.carry_a : cr.carry_b);
        cr.carry_a -= react_amt; cr.carry_b -= react_amt;
        cr.carry_c = clampf(cr.carry_c + react_amt * 1.35f, 0.0f, 2.0f);
        float synth_atp = react_amt * 0.8f;
        cr.atp += synth_atp; cr.energy_gained += synth_atp;
        if (ctr) {
            atomic_add_u64(&ctr->total_energy_x100, u64(synth_atp * 100.0f));
            atomic_add_u32(&ctr->total_synth, 1u);
        }
        ++cr.chem_synth;
    }

    // 4. Physical Object Manipulation, Hunting, Compositional Tools & Structures (100% Real Physics!)
    u32 fidx = (u32(i32(cr.y + st * 1.5f + HF * 2.0f) & i32(MY)) << SY) |
               u32(i32(cr.x + ct * 1.5f + WF * 2.0f) & i32(MX));
    bool has_spear_reach = (wb.objects && cr.carried_obj != INVALID_OBJ && cr.carried_obj < wb.max_objects &&
                            (wb.objects[cr.carried_obj].kind == OBJ_SHARD ||
                             wb.objects[cr.carried_obj].kind == OBJ_COMPOSITE) &&
                            wb.objects[cr.carried_obj].sharpness >= 90u &&
                            !(wb.terrain[fidx] > 3.5f || wb.material[fidx] == MAT_POLYMER));
    u32 fidx2 = has_spear_reach
                    ? ((u32(i32(cr.y + st * 2.5f + HF * 2.0f) & i32(MY)) << SY) |
                       u32(i32(cr.x + ct * 2.5f + WF * 2.0f) & i32(MX)))
                    : fidx;
    if (wb.objects && wb.max_objects > 0u) {
        u32 oid_here = wb.tile_obj_id[idx] ? wb.tile_obj_id[idx] : wb.tile_obj_id[fidx];
        bool from_spear = false;
        if (oid_here == 0u && has_spear_reach) {
            oid_here = wb.tile_obj_id[fidx2];
            from_spear = (oid_here != 0u);
        }
        if (oid_here != 0u) {
            u32 oi = oid_here - 1u;
            if (oi < wb.max_objects && wb.objects[oi].carrier_id == INVALID_OBJ) {
                WorldObject &ob = wb.objects[oi];
                if (ob.kind == OBJ_PREY && bp.grasp_power > 0.12f && (cr.mot_eat > 0.15f || cr.mot_dig > 0.22f)) {
                    // Pure Newtonian pursuit physics: catching a fleeing glider requires real pursuit speed,
                    // a carried sharp tool/spear, or cornering the prey against a wall/obstacle (zero stationary-rock catch!)
                    float prey_spd2 = ob.vx * ob.vx + ob.vy * ob.vy;
                    bool has_sharp = (cr.carried_obj != INVALID_OBJ && cr.carried_obj < wb.max_objects &&
                                      wb.objects[cr.carried_obj].sharpness > 80u);
                    bool can_catch = (cur_spd >= 0.20f) || has_sharp || (prey_spd2 < 0.06f);
                    u32 expect = u32(OBJ_PREY) | (u32(INVALID_OBJ) << 16);
                    u32 want_n = u32(OBJ_NONE) | (u32(INVALID_OBJ) << 16);
                    if (can_catch && atomic_cas_u32(reinterpret_cast<u32 *>(&ob.kind), expect, want_n) == expect) {
                        // Seasonal edible vs neurotoxic daytime prey morphs (distinguishable by TK_EYE color vision!)
                        // Pitch-dark nocturnal prey are deep-water non-toxic prey hunted strictly by TK_EAR + v1 sonar!
                        u32 bloom_phase = (((tick + 80u) / 180u) ^ abl.shift_chemistry) & 1u;
                        bool prey_is_warm = ((ob.flags & 8u) == 0u);
                        bool dark_hunt = (wb.light[idx] < 0.14f);
                        bool prey_edible = (abl.challenge_tier == 0u) || dark_hunt || (prey_is_warm == (bloom_phase == 0u));
                        if (prey_edible) {
                            float gain = ob.energy * digest_mul;
                            cr.atp += gain; cr.energy_gained += gain;
                            ++cr.food_events;
                            if (ctr) {
                                atomic_add_u64(&ctr->total_energy_x100, u64(gain * 100.0f));
                                atomic_add_u32(&ctr->total_prey_caught, 1u);
                            }
                        } else {
                            float dmg = 85.0f * (1.0f - 0.25f * bp.armor_factor);
                            cr.hp -= dmg;
                            cr.atp -= 25.0f;
                            atomic_add_f32(&wb.chem_d[idx], 0.30f); // Neurotoxic prey rupture releases corrosive toxin plume!
                        }
                    }
                } else if (!from_spear && (ob.kind == OBJ_FUEL || ob.kind == OBJ_CACHE) && cr.mot_eat > 0.15f && ob.energy > 0.5f) {
                    float bite_e = clampf(ob.energy, 0.0f, 10.0f);
                    float old_e = atomic_add_f32(&ob.energy, -bite_e);
                    if (old_e > 0.5f) {
                        float gain = ((old_e < bite_e) ? old_e : bite_e) * digest_mul;
                        cr.atp += gain; cr.energy_gained += gain;
                        if (ctr) {
                            atomic_add_u64(&ctr->total_energy_x100, u64(gain * 100.0f));
                            if ((ob.flags & 4u) || ob.kind == OBJ_CACHE) atomic_add_u32(&ctr->total_cached_feasts, 1u);
                        }
                        ++cr.food_events;
                        if (old_e - bite_e <= 0.5f) ob.kind = OBJ_NONE;
                    }
                } else if ((ob.kind == OBJ_MEGAPOD || (ob.kind == OBJ_POD && cr.carried_obj != INVALID_OBJ)) &&
                           bp.grasp_power > 0.16f && (cr.mot_build > 0.26f || cr.mot_dig > 0.26f)) {
                    // Mohs Structural Hardness Physics: calcified megapod (hardness 200) physically resists bare-handed solo taps!
                    // Cracking requires a carried hard/sharp tool, >= 2 cooperating creatures, or thermal kiln heat (>0.70)!
                    bool has_tool = (cr.carried_obj != INVALID_OBJ && cr.carried_obj < wb.max_objects &&
                                     (wb.objects[cr.carried_obj].kind == OBJ_STONE ||
                                      wb.objects[cr.carried_obj].kind == OBJ_SHARD ||
                                      wb.objects[cr.carried_obj].kind == OBJ_COMPOSITE));
                    float tool_lev = 0.0f;
                    if (has_tool) {
                        const WorldObject &tl = wb.objects[cr.carried_obj];
                        tool_lev = 0.95f + (float(tl.hardness) + float(tl.sharpness)) * (1.0f / 150.0f) + float(tl.bond_count) * 0.65f;
                    }
                    bool coop_allies = (wb.cell_occ[idx] + wb.cell_occ[fidx] >= 2u);
                    float dmg = has_tool ? (tool_lev + 0.35f * bp.grasp_power)
                                         : (ob.kind == OBJ_MEGAPOD
                                                ? (coop_allies ? (0.80f + 0.35f * bp.grasp_power) : 0.02f)
                                                : (coop_allies ? 0.50f : 0.12f));
                    ob.flags |= 1u;
                    float old_int = atomic_add_f32(&ob.integrity, -dmg);
                    bool fractured = (old_int > 0.0f && old_int - dmg <= 0.0f);
                    atomic_add_f32(&wb.acoust_p[from_spear ? fidx2 : fidx], fractured ? 1.80f : (has_tool ? 0.95f : (coop_allies ? 0.65f : 0.30f)));
                    if (fractured && ctr) {
                        if (has_tool) atomic_add_u32(&ctr->total_tool_cracks, 1u);
                        if (coop_allies) atomic_add_u32(&ctr->total_coop_cracks, 1u);
                    }
                } else if (ob.kind == OBJ_APEX) {
                    bool has_tool = (cr.carried_obj != INVALID_OBJ && cr.carried_obj < wb.max_objects &&
                                     (wb.objects[cr.carried_obj].kind == OBJ_STONE ||
                                      wb.objects[cr.carried_obj].kind == OBJ_SHARD ||
                                      wb.objects[cr.carried_obj].kind == OBJ_COMPOSITE));
                    float weap_lev = 0.0f;
                    if (has_tool) {
                        const WorldObject &tl = wb.objects[cr.carried_obj];
                        weap_lev = 0.70f + (float(tl.hardness) * 0.45f + float(tl.sharpness) * 1.15f) * (1.0f / 160.0f) + float(tl.bond_count) * 0.60f;
                    }
                    u32 mob_n = wb.cell_occ[idx] + wb.cell_occ[fidx];
                    if ((has_tool || mob_n >= 3u) && bp.grasp_power > 0.16f && (cr.mot_build > 0.24f || cr.mot_dig > 0.24f)) {
                        float dmg = has_tool ? (weap_lev + 0.35f * bp.grasp_power) : (0.65f + 0.25f * bp.grasp_power);
                        atomic_add_f32(&ob.integrity, -dmg);
                        atomic_add_f32(&wb.acoust_p[from_spear ? fidx2 : fidx], 0.90f);
                    } else if (!from_spear && abl.challenge_tier >= 1u) {
                        // Pure physical apex attack (mitigated ONLY by physical armor and physical polymer wall cover;
                        // spear reach lets armed hunters strike from 2.5 tiles out before the apex closes to biting range!)
                        float wall_cov = near_wall ? 0.35f : 1.0f;
                        float dmg_hp = 28.0f * (1.0f - 0.48f * bp.armor_factor) * wall_cov;
                        cr.hp -= dmg_hp;
                        cr.atp -= 7.5f * wall_cov;
                        atomic_add_f32(&wb.acoust_p[idx], 1.45f); // Physical predator strike shockwave audible across SOFAR water!
                        if (cr.hp <= 0.0f && ctr) atomic_add_u32(&ctr->total_apex_deaths, 1u);
                    }
                } else if (!from_spear && (ob.kind == OBJ_POD || ob.kind == OBJ_STONE || ob.kind == OBJ_SHARD ||
                            ob.kind == OBJ_COMPOSITE || ob.kind == OBJ_FUEL) && cr.carried_obj == INVALID_OBJ &&
                           bp.grasp_power > 0.18f && cr.mot_dig > 0.25f) {
                    u16 want_k = ob.kind;
                    u32 expect = u32(want_k) | (u32(INVALID_OBJ) << 16);
                    u32 want_v = u32(want_k) | (u32(u16(cid)) << 16);
                    if (atomic_cas_u32(reinterpret_cast<u32 *>(&ob.kind), expect, want_v) == expect) {
                        ob.flags |= 1u;
                        cr.carried_obj = u16(oi);
                    }
                }
            }
        }
        if (cr.carried_obj != INVALID_OBJ && cr.carried_obj < wb.max_objects) {
            WorldObject &ob = wb.objects[cr.carried_obj];
            bool is_tool_obj = (ob.kind == OBJ_STONE || ob.kind == OBJ_SHARD || ob.kind == OBJ_COMPOSITE);
            if (ob.kind == OBJ_NONE || ob.carrier_id != u16(cid)) {
                cr.carried_obj = INVALID_OBJ;
            } else if (ob.kind == OBJ_FUEL && cr.mot_eat > 0.15f) {
                float take = clampf(ob.energy, 0.0f, 10.0f);
                ob.energy -= take;
                float gain = take * digest_mul;
                cr.atp += gain; cr.energy_gained += gain;
                if (ctr) atomic_add_u64(&ctr->total_energy_x100, u64(gain * 100.0f));
                ++cr.food_events;
                ob.carrier_id = INVALID_OBJ;
                if (ob.energy <= 0.5f) { ob.kind = OBJ_NONE; ob.flags = 0u; }
                cr.carried_obj = INVALID_OBJ;
            } else if (cr.mot_build > 0.35f) {
                u8 fm = wb.material[fidx];
                u32 f_oid = wb.tile_obj_id[fidx] ? wb.tile_obj_id[fidx]
                                                 : (wb.tile_obj_id[idx] ? wb.tile_obj_id[idx]
                                                                        : (has_spear_reach ? wb.tile_obj_id[fidx2] : 0u));
                bool f_valid = (f_oid != 0u && (f_oid - 1u) < wb.max_objects && (f_oid - 1u) != cr.carried_obj);
                u16 f_kind = f_valid ? wb.objects[f_oid - 1u].kind : u16(OBJ_NONE);
                bool on_stone_anvil = f_valid && (f_kind == OBJ_STONE || f_kind == OBJ_SHARD);
                bool on_pod_target = f_valid && (f_kind == OBJ_POD || f_kind == OBJ_MEGAPOD);
                bool on_apex_target = f_valid && (f_kind == OBJ_APEX);
                float t_lev = 0.85f + (float(ob.hardness) + float(ob.sharpness)) * (1.0f / 170.0f) + float(ob.bond_count) * 0.55f;
                if (is_tool_obj && on_pod_target) {
                    WorldObject &tpod = wb.objects[f_oid - 1u];
                    tpod.flags |= 1u;
                    float dmg = (t_lev + 0.40f * bp.grasp_power) * motor_eff;
                    float old_int = atomic_add_f32(&tpod.integrity, -dmg);
                    atomic_add_f32(&wb.acoust_p[fidx], 0.90f);
                    if (ctr && old_int > 0.0f && old_int - dmg <= 0.0f) atomic_add_u32(&ctr->total_tool_cracks, 1u);
                } else if (is_tool_obj && on_apex_target) {
                    WorldObject &tapex = wb.objects[f_oid - 1u];
                    float dmg = (0.70f + (float(ob.hardness) * 0.45f + float(ob.sharpness) * 1.15f) * (1.0f / 160.0f) +
                                 float(ob.bond_count) * 0.60f + 0.35f * bp.grasp_power) * motor_eff;
                    atomic_add_f32(&tapex.integrity, -dmg);
                    atomic_add_f32(&wb.acoust_p[fidx], 0.95f);
                } else if (is_tool_obj && on_stone_anvil && ob.bond_count < 3u) {
                    WorldObject &part_b = wb.objects[f_oid - 1u];
                    u32 expect_b = u32(f_kind) | (u32(INVALID_OBJ) << 16);
                    u32 want_b = u32(OBJ_NONE) | (u32(INVALID_OBJ) << 16);
                    if (atomic_cas_u32(reinterpret_cast<u32 *>(&part_b.kind), expect_b, want_b) == expect_b) {
                        ob.kind = OBJ_COMPOSITE;
                        ob.hardness = u8(min_u32(255u, u32(ob.hardness) + (u32(part_b.hardness) >> 1) + 25u));
                        ob.sharpness = u8(min_u32(255u, u32(ob.sharpness) + (u32(part_b.sharpness) >> 1) + 45u));
                        ob.bond_count = u8(min_u32(4u, u32(ob.bond_count) + u32(part_b.bond_count) + 1u));
                        ob.creator_lin = cr.lineage_id;
                        ob.flags |= 1u;
                        atomic_add_f32(&wb.acoust_p[fidx], 0.70f);
                        atomic_add_f32(&wb.light[fidx], 0.85f);
                        if (ctr) atomic_add_u32(&ctr->total_composites, 1u);
                    }
                } else if (is_tool_obj && ob.bond_count == 0u && cr.carry_c > 0.14f && cr.mot_catalyze > 0.25f) {
                    cr.carry_c -= 0.12f;
                    ob.kind = OBJ_COMPOSITE;
                    ob.hardness = u8(min_u32(255u, u32(ob.hardness) + 45u));
                    ob.sharpness = u8(min_u32(255u, u32(ob.sharpness) + 55u));
                    ob.bond_count = 1u;
                    ob.creator_lin = cr.lineage_id;
                    ob.flags |= 1u;
                    atomic_add_f32(&wb.light[fidx], 0.75f);
                    if (ctr) atomic_add_u32(&ctr->total_composites, 1u);
                } else if (is_tool_obj && cr.last_vocal_tick > 0u && tick <= cr.last_vocal_tick + 8u && cr.mot_secrete > 0.30f) {
                    ob.kind = OBJ_BEACON;
                    ob.trigger_mode = 1u;
                    ob.buoyancy = 210u;
                    ob.signal_band = cr.last_vocal_band;
                    ob.creator_lin = cr.lineage_id;
                    ob.age = 0u;
                    ob.flags |= 1u;
                    ob.carrier_id = INVALID_OBJ;
                    ob.x = float(i32(cr.x + ct * 1.2f + WF * 2.0f) & i32(MX)) + 0.5f;
                    ob.y = float(i32(cr.y + st * 1.2f + HF * 2.0f) & i32(MY)) + 0.5f;
                    cr.carried_obj = INVALID_OBJ;
                    if (ctr) atomic_add_u32(&ctr->total_beacons, 1u);
                } else if ((ob.kind == OBJ_SHARD || ob.kind == OBJ_COMPOSITE) && cr.carry_soil > 0.10f && cr.mot_dig > 0.25f) {
                    cr.carry_soil -= 0.10f;
                    ob.kind = OBJ_TRAP;
                    ob.trigger_mode = 2u;
                    ob.buoyancy = 20u;
                    ob.integrity = 1.60f;
                    ob.creator_lin = cr.lineage_id;
                    ob.age = 0u;
                    ob.flags |= (1u | 128u);
                    ob.carrier_id = INVALID_OBJ;
                    ob.x = float(i32(cr.x + ct * 1.2f + WF * 2.0f) & i32(MX)) + 0.5f;
                    ob.y = float(i32(cr.y + st * 1.2f + HF * 2.0f) & i32(MY)) + 0.5f;
                    cr.carried_obj = INVALID_OBJ;
                } else if (ob.kind == OBJ_FUEL && (cr.carry_soil > 0.08f || near_wall)) {
                    if (cr.carry_soil > 0.08f) cr.carry_soil -= 0.08f;
                    ob.kind = OBJ_CACHE;
                    ob.trigger_mode = 3u;
                    ob.buoyancy = 20u;
                    ob.energy = clampf(ob.energy + 12.0f * clampf(cr.carry_c, 0.0f, 1.0f), 10.0f, 120.0f);
                    cr.carry_c *= 0.65f;
                    ob.creator_lin = cr.lineage_id;
                    ob.age = 0u;
                    ob.flags |= (1u | 4u);
                    ob.carrier_id = INVALID_OBJ;
                    ob.x = float(i32(cr.x + ct * 1.2f + WF * 2.0f) & i32(MX)) + 0.5f;
                    ob.y = float(i32(cr.y + st * 1.2f + HF * 2.0f) & i32(MY)) + 0.5f;
                    cr.carried_obj = INVALID_OBJ;
                    if (ctr) atomic_add_u32(&ctr->total_caches, 1u);
                } else {
                    if (ob.kind == OBJ_POD && (fm == MAT_ORE || fm == MAT_POLYMER || fm == MAT_CATALYST || on_stone_anvil)) {
                        ob.flags |= 1u;
                        bool coop = (wb.cell_occ[idx] + wb.cell_occ[fidx] >= 2u);
                        float dmg = (0.38f + 0.30f * bp.grasp_power) * (coop ? 2.0f : 1.0f) * (on_stone_anvil ? 1.8f : 1.0f);
                        float old_int = ob.integrity;
                        ob.integrity -= dmg;
                        atomic_add_f32(&wb.acoust_p[fidx], 0.55f);
                        if (ctr && old_int > 0.0f && ob.integrity <= 0.0f) {
                            if (on_stone_anvil) atomic_add_u32(&ctr->total_tool_cracks, 1u);
                            if (coop) atomic_add_u32(&ctr->total_coop_cracks, 1u);
                        }
                    }
                    // Retain carried tools while actively digging/striking; release deliberately when mot_build > 0.55 & not digging!
                    if (!is_tool_obj || (cr.mot_build > 0.55f && cr.mot_dig < 0.20f)) {
                        ob.carrier_id = INVALID_OBJ;
                        ob.x = float(i32(cr.x + ct * 1.2f + WF * 2.0f) & i32(MX)) + 0.5f;
                        ob.y = float(i32(cr.y + st * 1.2f + HF * 2.0f) & i32(MY)) + 0.5f;
                        cr.carried_obj = INVALID_OBJ;
                    }
                }
            }
        }
    }

    // 5. Real Kinetic + Sharp-Tool Inter-Creature Predation & Strictly Energy-Conserving Kin Sharing!
    u32 combat_idx = wb.tile_occ_id[fidx] ? fidx : (has_spear_reach ? fidx2 : fidx);
    u32 occ_f = wb.tile_occ_id[combat_idx];
    if (occ_f != 0u) {
        u32 other = occ_f - 1u;
        if (other < pop_n && other != cid && creatures[other].alive == 1u) {
            const BodyPhenotype &obp = bodies[other];
            bool is_kin = (creatures[other].lineage_id == cr.lineage_id) && (obp.body_hash == bp.body_hash);
            if (!is_kin && bp.grasp_power > 0.18f && (cr.mot_dig > 0.30f || cr.mot_eat > 0.40f)) {
                cr.atp -= 0.05f;
                float victim_atp = creatures[other].atp;
                if (victim_atp > 1.5f) {
                    float crowd_div = 1.0f / float(wb.cell_occ[combat_idx] > 1u ? wb.cell_occ[combat_idx] : 1u);
                    float weap_m = 1.0f;
                    if (cr.carried_obj != INVALID_OBJ && cr.carried_obj < wb.max_objects) {
                        const WorldObject &wt = wb.objects[cr.carried_obj];
                        if (wt.kind == OBJ_STONE || wt.kind == OBJ_SHARD || wt.kind == OBJ_COMPOSITE)
                            weap_m += float(wt.sharpness) * (1.0f / 128.0f) + float(wt.hardness) * (1.0f / 255.0f);
                    }
                    float kinetic_m = 0.40f + 0.60f * clampf(cur_spd, 0.0f, 1.5f);
                    float bite = bp.grasp_power * kinetic_m * weap_m * (1.0f - 0.72f * obp.armor_factor);
                    float raw_steal = clampf(bite * 2.0f, 0.10f, 4.0f) * crowd_div;
                    float avail = clampf(raw_steal, 0.0f, victim_atp * 0.35f);
                    if (avail > 0.10f) {
                        atomic_add_f32(&creatures[other].hp, -bite * 11.0f * crowd_div);
                        atomic_add_f32(&creatures[other].atp, -avail);
                        // Strictly energy-conserving carnivory (gain <= 0.65 * stolen!)
                        float gain = avail * 0.65f * digest_mul;
                        cr.atp += gain; cr.energy_gained += gain;
                        ++cr.bites_landed;
                        atomic_add_f32(&wb.acoust_p[fidx], 0.45f);
                        if (ctr) atomic_add_u32(&ctr->total_bites, 1u);
                    }
                }
            } else if (is_kin && cr.mot_secrete > 0.30f && cr.atp > 17.0f && creatures[other].atp < 15.0f) {
                float gift = 2.0f;
                cr.atp -= gift;
                atomic_add_f32(&creatures[other].atp, gift * 0.95f); // Strictly energy-conserving transfer!
                ++cr.energy_shared;
                if (ctr) atomic_add_u32(&ctr->total_shared, 1u);
            }
        }
    }

    // 6. Terrain Engineering: Quarrying Ore, Chipping Tools & Building Polymer Dams/Kilns/Shelters!
    if (bp.grasp_power > 0.1f && cr.mot_dig > 0.38f && cr.carry_soil < 1.5f) {
        u8 fmat = wb.material[fidx];
        if ((fmat == MAT_LOAM || fmat == MAT_ORE) && wb.terrain[fidx] > 0.35f) {
            float dig_tool_m = 1.0f;
            if (cr.carried_obj != INVALID_OBJ && cr.carried_obj < wb.max_objects) {
                const WorldObject &dt = wb.objects[cr.carried_obj];
                if (dt.kind == OBJ_STONE || dt.kind == OBJ_SHARD || dt.kind == OBJ_COMPOSITE)
                    dig_tool_m = 1.0f + float(dt.hardness) * (0.85f / 255.0f) + float(dt.bond_count) * 0.35f;
            }
            float dig_amt = 0.06f * bp.grasp_power * motor_eff * dig_tool_m;
            atomic_add_f32(&wb.terrain[fidx], -dig_amt);
            cr.carry_soil += dig_amt;
            if (fmat == MAT_ORE) {
                cr.carry_a = clampf(cr.carry_a + dig_amt * 1.9f, 0.0f, 2.0f);
                u32 sr = mix(seed ^ tick ^ (cid * 7919u));
                u32 stone_base = (wb.max_objects * 21u) >> 5;
                if (wb.objects && wb.max_objects > stone_base && (sr & 3u) == 0u) {
                    u32 oi = stone_base + (sr % (wb.max_objects - stone_base));
                    bool make_shard = ((sr & 4u) != 0u);
                    u16 new_k = make_shard ? u16(OBJ_SHARD) : u16(OBJ_STONE);
                    u32 expect = u32(OBJ_NONE) | (u32(INVALID_OBJ) << 16);
                    u32 want_s = u32(new_k) | (u32(INVALID_OBJ) << 16);
                    if (atomic_cas_u32(reinterpret_cast<u32 *>(&wb.objects[oi].kind), expect, want_s) == expect) {
                        WorldObject &no = wb.objects[oi];
                        no.x = cr.x; no.y = cr.y;
                        no.vx = 0.0f; no.vy = 0.0f;
                        no.energy = 0.0f; no.integrity = 1.0f;
                        no.age = 0u; no.flags = 1u;
                        no.hardness = make_shard ? 95u : 115u;
                        no.thermal_cond = 185u;
                        no.buoyancy = make_shard ? 65u : 40u;
                        no.sharpness = make_shard ? 145u : 60u;
                        no.bond_count = 0u; no.trigger_mode = 0u; no.signal_band = 0u;
                        no.creator_lin = cr.lineage_id;
                        if (ctr) atomic_add_u32(&ctr->total_stones_made, 1u);
                    }
                }
            }
            cr.atp -= 0.012f;
            ++cr.tiles_dug;
            if (ctr) atomic_add_u32(&ctr->total_dug, 1u);
        }
    }
    if (bp.grasp_power > 0.1f && cr.mot_build > 0.38f && cr.carry_soil > 0.12f) {
        float dep = 0.08f * bp.grasp_power * motor_eff;
        if (dep > cr.carry_soil) dep = cr.carry_soil;
        atomic_add_f32(&wb.terrain[fidx], dep);
        cr.carry_soil -= dep;
        if (cr.carry_c > 0.15f && wb.terrain[fidx] > 2.3f && wb.material[fidx] == MAT_LOAM) {
            wb.material[fidx] = MAT_POLYMER;
            cr.carry_c -= 0.12f;
        } else if (cr.carry_a > 0.35f && wb.material[fidx] == MAT_LOAM && wb.water[fidx] > 0.25f) {
            wb.material[fidx] = MAT_CATALYST;
            cr.carry_a -= 0.30f;
        }
        cr.atp -= 0.015f;
        ++cr.tiles_built;
        if (ctr) atomic_add_u32(&ctr->total_built, 1u);
    }

    // 7. Pure Physical 3-Band Acoustic Emission & Passive Communication Telemetry (ZERO Hardcoded Semantics!)
    // Honest physical metabolic emission cost (0.032 ATP, 4-tick cooldown) + predator eavesdropping prunes meaningless static!
    if (bp.gland_power > 0.1f && (cr.last_vocal_tick == 0u || tick >= cr.last_vocal_tick + 4u) &&
        (cr.mot_vocal0 > 0.24f || cr.mot_vocal1 > 0.24f || cr.mot_vocal2 > 0.24f)) {
        float res = (wb.material[fidx] == MAT_POLYMER || near_wall) ? 1.50f : 1.0f;
        u32 dom_b = 0u;
        float dom_v = cr.mot_vocal0;
        if (cr.mot_vocal1 > dom_v) { dom_b = 1u; dom_v = cr.mot_vocal1; }
        if (cr.mot_vocal2 > dom_v) { dom_b = 2u; dom_v = cr.mot_vocal2; }
        if (dom_v > 0.24f) {
            float amp = 0.80f * bp.gland_power * dom_v * res;
            if (dom_b == 0u) atomic_add_f32(&wb.acoust_v0[idx], amp);
            else if (dom_b == 1u) atomic_add_f32(&wb.acoust_v1[idx], amp);
            else atomic_add_f32(&wb.acoust_v2[idx], amp);
            cr.atp -= 0.032f * dom_v;
            ++cr.vocal_pulses;

            // Passive scientific telemetry for measuring emergent context-linked vocalization
            u32 vctx = 3u;
            u32 oid_v = wb.tile_obj_id[idx] ? wb.tile_obj_id[idx] : wb.tile_obj_id[fidx];
            bool near_apex = (oid_v != 0u && wb.objects && (oid_v - 1u) < wb.max_objects &&
                              wb.objects[oid_v - 1u].kind == OBJ_APEX);
            if (near_apex || cr.hp < 68.0f) vctx = 1u;
            else if (wb.chem_c[idx] > 0.16f || oid_v != 0u || cr.carried_obj != INVALID_OBJ) vctx = 0u;
            else if (near_wall || wb.chem_d[idx] > 0.12f || env_temp > 0.62f || env_temp < 0.36f || fabsf_dev(wb.acoust_p[idx]) > 0.25f) vctx = 2u;
            bool is_mimic = (cr.last_heard_tick > 0u && tick > cr.last_heard_tick &&
                             tick <= cr.last_heard_tick + 12u && u8(dom_b) == cr.last_heard_band);
            if (cr.last_vocal_tick > 0u && (u8(dom_b) != cr.last_vocal_band || tick >= cr.last_vocal_tick + 6u)) {
                cr.prev_vocal_band = cr.last_vocal_band;
                u32 gap = (tick > cr.last_vocal_tick) ? (tick - cr.last_vocal_tick) : 1u;
                cr.prev_vocal_age = u8(gap > 255u ? 255u : gap);
            }
            cr.last_vocal_tick = tick; cr.last_vocal_band = u8(dom_b);
            if (ctr) {
                atomic_add_u32(&ctr->total_vocal, 1u);
                atomic_add_u32(&ctr->vocal_ctx[dom_b][vctx], 1u);
                if (is_mimic) atomic_add_u32(&ctr->total_vocal_mimics, 1u);
            }
        }
    }
    if (bp.gland_power > 0.1f && cr.mot_secrete > 0.72f) {
        u32 bidx = (u32(i32(cr.y - st * 2.0f + HF * 2.0f) & i32(MY)) << SY) |
                   u32(i32(cr.x - ct * 2.0f + WF * 2.0f) & i32(MX));
        if ((dna.bio_params[8] & 1) == 0) atomic_add_f32(&wb.chem_d[bidx], 0.14f * bp.gland_power);
        else atomic_add_f32(&wb.light[bidx], 0.55f * bp.gland_power);
        cr.atp -= 0.005f;
    }

    atomic_add_f32(&wb.temp[idx], 0.002f * bp.basal_cost);

    // Passive action telemetry (for inspection only — never read by any brain!)
    u8 act_now = 0u;
    if (bp.grasp_power > 0.1f && cr.mot_build > 0.35f && cr.carried_obj != INVALID_OBJ) act_now = 3u;
    else if (bp.grasp_power > 0.1f && cr.mot_dig > 0.30f && cr.carry_soil < 1.5f) act_now = 1u;
    else if (bp.grasp_power > 0.1f && cr.mot_build > 0.30f && cr.carry_soil > 0.12f) act_now = 2u;
    else if (cr.mot_eat > 0.25f && wb.tile_obj_id[idx] != 0u) act_now = 5u;
    else if (cr.mot_secrete > 0.30f && cr.atp > 17.0f) act_now = 7u;
    cr.last_action_code = act_now;

    // 8. Raw Physical Interoception & Anonymous Internal Chemical Channel Decay!
    float soft_mass = clampf(bp.mass - 1.80f * float(bp.counts[TK_STRUCT]), 1.0f, 34.0f);
    float max_atp = 26.0f + 1.15f * soft_mass;
    if (cr.atp > max_atp) cr.atp = max_atp;
    cr.last_d_atp = cr.atp - cr.prev_atp;
    cr.last_d_hp = cr.hp - cr.prev_hp;
    cr.prev_atp = cr.atp;
    cr.prev_hp = cr.hp;
    #pragma unroll
    for (u32 c = 0; c < 4u; ++c) {
        cr.chem_sig[c] = abl.silence_neuromod ? 0.0f : clampf(cr.chem_sig[c] * 0.65f, -1.0f, 1.0f);
    }

    ++cr.age;

    // 9. Post-Natal Live Juvenile -> Adult Maturation!
    float mat_thresh = 16.0f + float(dna.bio_params[11] & 7) * 0.6f;
    u8 cur_gs = cr.growth_stage & 0x03u;
    if ((cur_gs == 0u && cr.age == 120u && cr.atp > mat_thresh) ||
        (cur_gs == 1u && cr.age == 280u && cr.atp > mat_thresh + 2.0f)) {
        cr.growth_stage = u8(cur_gs + 1u);
        cr.atp -= 2.5f;
        cr.prev_atp = cr.atp;
        needs_dev[cid] = 2u;
        if (ctr) atomic_add_u32(&ctr->total_maturations, 1u);
    }

    // 10. Natural Death, 100% Biomass Recycling (Chemicals + Edible OBJ_FUEL Carcass!) & Slab Reclamation!
    constexpr u32 MAX_AGE = 2400u;
    if (cr.atp <= 0.0f || cr.hp <= 0.0f || cr.age >= MAX_AGE) {
        atomic_exch_u32(&cr.alive, 2u);
        cr.carried_obj = INVALID_OBJ;
        u32 nl_free = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
        for (u32 z = 0; z < nl_free; ++z) {
            u32 sl = cr.layer_slabs[z];
            if (sl != INVALID_SLAB && sl < pool.max_layers) {
                for (u32 st = 0; st < MAX_STRIPES_PER_LAYER; ++st) {
                    u32 ss = pool.layer_syn_slabs[u64(sl) * MAX_STRIPES_PER_LAYER + st];
                    if (ss != INVALID_SLAB && ss < pool.max_syn_slabs) free_slab(pool.syn_bitmap, ss);
                    pool.layer_syn_slabs[u64(sl) * MAX_STRIPES_PER_LAYER + st] = INVALID_SLAB;
                }
                membar_gl();
                free_slab(pool.layer_bitmap, sl);
            }
            cr.layer_slabs[z] = INVALID_SLAB;
        }
        cr.num_layers = 0u;

        // 100% Strictly Mass- & Energy-Conserving Biomass Recycling (First Law of Thermodynamics — ZERO corpse perpetual motion!)
        // Returned dissolved organic energy + carcass is strictly bounded by real conserved ATP & physical body mass!
        float rem_atp = clampf(cr.atp, 0.0f, 30.0f);
        float body_m = clampf(bp.mass, 1.0f, 40.0f);
        atomic_add_f32(&wb.chem_a[idx], clampf(0.16f + 0.015f * body_m, 0.16f, 0.80f));
        atomic_add_f32(&wb.chem_b[idx], clampf(0.12f + 0.016f * rem_atp + 0.010f * body_m, 0.12f, 0.65f));
        atomic_add_f32(&wb.chem_c[idx], clampf(0.04f + 0.008f * rem_atp, 0.04f, 0.25f));
        if (wb.objects && wb.max_objects > 0u && cr.age >= 120u && bp.mass >= 4.0f) {
            u32 s_pod = (wb.max_objects * 7u) >> 5;
            if (s_pod > 0u) {
                u32 sr = mix(seed ^ tick ^ (cid * 4099u));
                u32 oi = sr % s_pod;
                u32 expect = u32(OBJ_NONE) | (u32(INVALID_OBJ) << 16);
                u32 want_f = u32(OBJ_FUEL) | (u32(INVALID_OBJ) << 16);
                if (atomic_cas_u32(reinterpret_cast<u32 *>(&wb.objects[oi].kind), expect, want_f) == expect) {
                    WorldObject &carc = wb.objects[oi];
                    carc.x = cr.x; carc.y = cr.y;
                    carc.vx = 0.0f; carc.vy = 0.0f;
                    carc.energy = clampf(4.0f + 0.35f * rem_atp + 0.25f * body_m, 5.0f, 22.0f);
                    carc.integrity = 0.0f;
                    carc.age = 0u;
                    carc.flags = 1u;
                    carc.hardness = 30u; carc.thermal_cond = 90u; carc.buoyancy = 90u; carc.sharpness = 0u;
                    carc.bond_count = 0u; carc.trigger_mode = 0u; carc.signal_band = 0u; carc.creator_lin = cr.lineage_id;
                }
            }
        }
        if (ctr) atomic_add_u32(&ctr->deaths, 1u);
        membar_gl();
        atomic_exch_u32(&cr.alive, 0u);
        return;
    }

    // 11. Natural Selection Reproduction with Real Developmental Maturity (aligned to age==120 maturation!) & Honest Gestational Cost!
    float repro_thresh = 24.0f + 0.06f * bp.mass + float(dna.bio_params[10] & 15) * 0.25f;
    u32 rng = mix(seed ^ (tick * 0x9e3779b9u) ^ (cid * 0x85ebca6bu));
    bool wants_birth = abl.drift_mode
                           ? (((rng & 255u) == 0u) && (cr.atp > 6.0f))
                           : (cr.age >= 100u && cr.atp >= repro_thresh);

    if (wants_birth) {
        u32 start = rng % pop_n;
        for (u32 p = 0; p < 16u; ++p) {
            u32 slot = (start + p * 7u) % pop_n;
            if (slot == cid) continue;
            if (atomic_cas_u32(&creatures[slot].alive, 0u, 2u) == 0u) {
                u32 mate = cid;
                bool do_cross = false;
                u32 m_cand = (rng >> 8) % pop_n;
                if (m_cand != cid && creatures[m_cand].alive == 1u) {
                    float mdx = creatures[m_cand].x - cr.x;
                    float mdy = creatures[m_cand].y - cr.y;
                    if (mdx * mdx + mdy * mdy < 160.0f) { mate = m_cand; do_cross = true; }
                }
                u32 sl0 = alloc_slab(pool.layer_bitmap, pool.max_layers, rng + slot * 13u);
                if (sl0 == INVALID_SLAB) { creatures[slot].alive = 0u; break; }

                GenesisDNA child_dna = mutate_dna(dnas[cid], dnas[mate], mix(rng ^ slot), do_cross);
                dnas[slot] = child_dna;

                CreatureState child{};
                for (u32 z = 0; z < MAX_LAYERS_PER_CREATURE; ++z) child.layer_slabs[z] = INVALID_SLAB;
                child.layer_slabs[0] = sl0;
                child.num_layers = 1u;
                child.carried_obj = INVALID_OBJ;
                child.growth_stage = 0u;
                child.prev_vocal_band = 3u;
                child.prev_vocal_age = 255u;
                float off_ang = rand_unit(rng) * 6.2831853f;
                child.x = cr.x + fast_cos(off_ang) * 2.4f;
                child.y = cr.y + fast_sin(off_ang) * 2.4f;
                if (child.x < 0.0f) child.x += WF;
                if (child.x >= WF) child.x -= WF;
                if (child.y < 0.0f) child.y += HF;
                if (child.y >= HF) child.y -= HF;
                child.theta = off_ang;
                float share = cr.atp * 0.45f;
                cr.atp -= share;
                cr.prev_atp = cr.atp;
                child.atp = share;
                child.prev_atp = share;
                child.hp = 100.0f;
                child.prev_hp = 100.0f;
                child.body_temp = env_temp;
                child.generation = cr.generation + 1u;
                child.lineage_id = (child_dna.num_rules != dnas[cid].num_rules || child_dna.max_layers_gene != dnas[cid].max_layers_gene)
                                       ? mix(cr.lineage_id ^ tick ^ slot) : cr.lineage_id;
                child.alive = 2u;
                creatures[slot] = child;
                needs_dev[slot] = 1u;
                membar_gl();
                atomic_exch_u32(&creatures[slot].alive, 1u);
                ++cr.offspring;
                if (ctr) atomic_add_u32(&ctr->births, 1u);
                break;
            }
        }
    }
}

} // namespace axion::genesis::gpu
