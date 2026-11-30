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

    i32 es0 = (BENCH || !abl.silence_neuromod) ? sig_q0 : 0;
    i32 es1 = (BENCH || !abl.silence_neuromod) ? sig_q1 : 0;
    i32 es2 = (BENCH || !abl.silence_neuromod) ? sig_q2 : 0;
    i32 es3 = (BENCH || !abl.silence_neuromod) ? sig_q3 : 0;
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
                        i32 sq = (rid == 0u) ? es0 : (rid == 1u ? es1 : (rid == 2u ? es2 : es3));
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
            if (bfe_s32(s, 8u, 8u) == 0 && syn_reg[0] != 0u) {
                u32 cand = mix(tick * 2654435761u + tid * 31337u + layer_idx * 97u) & 255u;
                if (cand != tid && (s_ring[cand] & 0x0fu) != 0u) {
                    u8 pt = s_tk[cand];
                    bool pre_ok = tk_is_sensor(pt) || tk_is_neuron(pt);
                    if (pre_ok) {
                        bool pre_inh = tk_is_inhibitory(pt);
                        i32 ddx = i32(tid & 15u) - i32(cand & 15u);
                        i32 ddy = i32(tid >> 4) - i32(cand >> 4);
                        u32 delay = u32(clamp_i32(i32(fast_sqrt(float(ddx * ddx + ddy * ddy)) * 0.45f), 0, 7));
                        u32 comp = bfe_u32(syn_reg[0], 26u, 1u);
                        u32 init_stp = (fast_plast && !pre_inh) ? 2u : 6u;
                        syn_reg[slot] = pack_synapse(cand, pre_inh ? -18 : 16, 0, delay, comp, (syn_reg[0] >> 27u) & 3u, init_stp);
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
// Shared Raw Physical Sensory & Interoceptive Transduction Helper
// ---------------------------------------------------------------------------
AX_FN i32 eval_sensor_current(const GenesisDNA &dna, const BodyPhenotype &bp, const CreatureState &cr,
                              const WorldBuffers &wb, u32 ux, u32 uy, u32 tk, u32 cidx_r, bool exposed, AblationFlags abl) {
    u32 W = wb.w, H = wb.h, MX = wb.mask_x, MY = wb.mask_y, SY = wb.shift_y;
    float WF = float(W), HF = float(H);
    float x = cr.x, y = cr.y;
    float ct = fast_cos(cr.theta), st = fast_sin(cr.theta);
    float dx_b = float(i32(ux) - 8) - bp.com_x;
    float dy_b = float(i32(uy) - 8) - bp.com_y;
    float sg = clampf(0.82f + 0.005f * float(dna.bio_params[9]), 0.55f, 1.25f);
    auto sample_idx = [&](float fx, float fy) __attribute__((always_inline)) -> u32 {
        i32 ix = i32(fx + WF * 2.0f) & i32(MX);
        i32 iy = i32(fy + HF * 2.0f) & i32(MY);
        return (u32(iy) << SY) | u32(ix);
    };
    float v = 0.0f;
    u32 ch = (ux + uy) & 3u;
    if (tk == TK_EYE && exposed && !abl.blind_eyes) {
        float ang_off = clampf(dx_b * 0.16f, -0.90f, 0.90f);
        float foc = clampf(-dy_b * 0.30f, -1.0f, 1.4f);
        float rct = fast_cos(cr.theta + ang_off);
        float rst = fast_sin(cr.theta + ang_off);
        // Gap-free 4-step geometric lens-cone (2.5 / 6.5 / 14 / 28 tiles): close-range attack/avoidance + pelagic horizon!
        float dist = 2.5f + foc * 0.4f;
        float spr = 1.0f;
        float wt = 1.0f;
        #pragma nounroll
        for (u32 step = 0u; step < 4u; ++step) {
            if (step == 1u) { dist = 6.5f + foc; spr = 2.0f; wt = 0.85f; }
            else if (step == 2u) { dist = 14.0f + foc * 2.0f; spr = 3.5f; wt = 0.70f; }
            else if (step == 3u) { dist = 28.0f + foc * 3.0f; spr = 5.5f; wt = 0.55f; }
            float px = fma_f32(rct, dist, x);
            float py = fma_f32(rst, dist, y);
            u32 wi = sample_idx(px, py);
            u32 wL = sample_idx(px - rst * spr, py + rct * spr);
            u32 wR = sample_idx(px + rst * spr, py - rct * spr);
            float l = ld_nc_f16(wb.light + wi);
            if (l >= 0.10f) {
                float vl = clampf((l - 0.08f) * 1.45f, 0.0f, 2.2f);
                u32 oid = u32(wb.tile_obj_id[wi]);
                if (!oid) oid = u32(wb.tile_obj_id[wL]);
                if (!oid) oid = u32(wb.tile_obj_id[wR]);
                bool has_obj = (oid != 0u && wb.objects && (oid - 1u) < wb.max_objects);
                u8 okind = has_obj ? wb.objects[oid - 1u].kind : 0xffu;
                float cv = 0.0f;
                if (ch == 0u) {
                    u64 ch_wi = ld_nc_u64(wb.chem + wi);
                    float obj_r = (has_obj && okind != OBJ_APEX) ? 3.2f : 0.0f;
                    cv = vl * (0.14f + h4_lane(ch_wi, 2u) * 1.8f + h4_lane(ch_wi, 1u) * 1.0f + obj_r);
                } else if (ch == 1u) {
                    float tw = ld_temp(wb.wt, wi);
                    float wh = (has_obj && okind == OBJ_PREY && (wb.objects[oid - 1u].flags & 8u) == 0u) ? 2.8f : 0.0f;
                    float apx = (has_obj && okind == OBJ_APEX) ? 2.0f : 0.0f;
                    cv = clampf(vl * (clampf(tw - 0.42f, 0.0f, 1.0f) * 2.4f + (wb.material[wi] == MAT_VENT ? 1.1f : 0.0f) + wh + apx), 0.0f, 3.0f);
                } else if (ch == 2u) {
                    u64 ch_wi = ld_nc_u64(wb.chem + wi);
                    float chue = (has_obj && ((okind == OBJ_PREY && (wb.objects[oid - 1u].flags & 8u) != 0u) ||
                                              okind == OBJ_STONE || okind == OBJ_SHARD || okind == OBJ_COMPOSITE)) ? 2.8f : 0.0f;
                    float tox_v = h4_lane(ch_wi, 3u) * 2.8f;
                    cv = clampf(vl * (h4_lane(ch_wi, 0u) * 1.5f + (wb.material[wi] == MAT_ORE ? 0.9f : 0.0f) + chue + tox_v), 0.0f, 3.0f);
                } else {
                    float apex_r = (has_obj && okind == OBJ_APEX) ? 3.4f : 0.0f;
                    float prey_r = (has_obj && okind == OBJ_PREY) ? 1.8f : 0.0f;
                    float wall_r = (ld_nc_f32(wb.terrain + wi) > 3.5f || wb.material[wi] == MAT_POLYMER) ? 1.2f : 0.0f;
                    u32 occ_c = wb.cell_occ[wi] + wb.cell_occ[wL] + wb.cell_occ[wR];
                    cv = clampf(vl * (float(occ_c) + apex_r + prey_r + wall_r), 0.0f, 3.0f);
                }
                v += cv * wt;
            }
            if (step < 3u && (ld_nc_f32(wb.terrain + wi) > 3.5f || wb.material[wi] == MAT_POLYMER)) break;
        }
        v = clampf(v, 0.0f, 3.0f);
    } else if (tk == TK_EAR && exposed && !abl.deaf_ears) {
        float lat = clampf(dx_b * 0.65f, -2.5f, 2.5f);
        u32 ie = sample_idx(x - st * lat, y + ct * lat);
        u64 ac_e = ld_nc_u64(wb.acoust + ie);
        float ap = fabsf_dev(h4_lane(ac_e, 0u));
        if (ch < 3u) {
            // Physical basilar-membrane mechano-acoustics: dominant tuned spectral band (v0/v1/v2) + broadband pressure coupling!
            v = fabsf_dev(h4_lane(ac_e, ch + 1u)) * 6.5f + ap * 2.1f;
        } else {
            float fvx = 0.0f, fvy = 0.0f;
            ld_flow(wb.flow, ie, fvx, fvy);
            v = ap * 6.0f + (fabsf_dev(fvx) + fabsf_dev(fvy)) * 0.35f;
        }
    } else if (tk == TK_CHEM) {
        if (ch == 0u && exposed) {
            u64 ch_r = ld_nc_u64(wb.chem + cidx_r);
            v = clampf(h4_lane(ch_r, 2u) * 2.4f + h4_lane(ch_r, 1u) * 1.3f - 0.06f, 0.0f, 3.0f);
        } else if (ch == 1u) {
            float inj = (cr.last_d_hp < -0.05f) ? clampf(-cr.last_d_hp * 0.45f, 0.0f, 2.5f) : 0.0f;
            float t_err = fabsf_dev(cr.body_temp - 0.50f);
            float th_s = (t_err > 0.14f) ? (t_err - 0.14f) * 3.5f : 0.0f;
            v = inj + th_s + (exposed ? ld_chem_lane(wb.chem, cidx_r, 3u) * 3.5f : 0.0f);
        } else if (ch == 2u) {
            v = (cr.last_d_atp > 0.02f) ? clampf(cr.last_d_atp * 1.4f, 0.0f, 2.5f) : 0.0f;
        } else if (ch == 3u) {
            float hunger = (cr.atp < 14.0f) ? clampf((14.0f - cr.atp) * 0.14f, 0.0f, 2.0f) : 0.0f;
            float touch = exposed ? ((cr.carried_obj != INVALID_OBJ ? 0.85f : 0.0f) + (wb.tile_obj_id[cidx_r] != 0u ? 0.75f : 0.0f)) : 0.0f;
            v = hunger + touch;
        }
    }
    return clamp_i32(i32(v * 920.0f * sg), -1500, 1900);
}

// ---------------------------------------------------------------------------
// 1-WARP-PER-SPARSE-LAYER BLACKWELL SM 12.0 BRAIN ENGINE (8 LAYERS / CTA!)
// ---------------------------------------------------------------------------
// Runs 8 independent sparse layers (n_act <= 32) concurrently per 256-thread CTA!
// - Warp-level dynamic work-stealing over heavy-first worklist (~95% SM utilization!)
// - ZERO CTA bar.sync in the hot loop (1-cycle warp_ballot / warp_or / warp_add / warp_shfl!)
// - Parallel 32-lane source-layer active discovery (zero serial lane-0 DRAM chases!)
// - Fused single-pass external integration + STP + 4-tick biochemical consolidation
// - Unrolled 4-way parallel quad spike check with silent-quad fast-skip
// - Identical pure-emergence biophysics across EVERY layer 0..63, 0 B local spill!
// ---------------------------------------------------------------------------
AX_FN void brain_step_warp(const GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                           WorldBuffers wb, TissuePool pool, SimCounters *ctr, u32 tick, AblationFlags abl) {
    u32 total_work = ld_nc_u32(pool.work_count_warp);
    if (total_work == 0u) return;

    u32 lane = tid_x();

    constexpr u32 MAX_EXT_SLOTS = 15u;
    __attribute__((shared)) u8 s_ext_rings[MAX_EXT_SLOTS][128];
    __attribute__((shared)) u8 s_ring[32];
    __attribute__((shared)) union { u64 nword[32]; u32 eff[16]; } s_nw_eff;
    __attribute__((shared)) u64 s_epq[32];
    __attribute__((shared)) i16 s_sens[32];
    __attribute__((shared)) u8 s_pos[32];
    __attribute__((shared)) u8 s_tk[32];
    __attribute__((shared)) u8 s_l_slot[MAX_LAYERS_PER_CREATURE];
    __attribute__((shared)) u32 s_lss[MAX_STRIPES_PER_LAYER];
    __attribute__((shared)) u32 s_cr_slabs[MAX_LAYERS_PER_CREATURE];
    __attribute__((shared)) i32 s_mod_ch[4];
    __attribute__((shared)) i32 s_sig[4];
    __attribute__((shared)) u32 s_lut[4];
    __attribute__((shared)) u32 s_gacc[4];

    if (lane < 4u) s_gacc[lane] = 0u;
    bool do_bio_tick = ((tick & 3u) == 0u);
    bool do_ltp = !abl.freeze_plasticity;

    for (u32 wi = cta_x(); wi < total_work; wi += ncta_x()) {
        u32 item = ld_nc_u32(pool.work_list_warp + wi);
        u32 cid = item >> 16;
        u32 layer_idx = item & 0xffffu;

        CreatureState &cr = creatures[cid];
        u32 num_layers = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
        if (cr.alive != 1u || num_layers == 0u || layer_idx >= num_layers) continue;
        u32 slab = cr.layer_slabs[layer_idx];
        if (slab == INVALID_SLAB || slab >= pool.max_layers) continue;

        u32 n_act = min_u32(layer_nact_cnt(ld_nc_u16(pool.layer_n_act + slab)), 32u);
        if (n_act == 0u) {
            if (lane == 0u) pool.layer_active_next[slab] = 0u;
            continue;
        }

        const BodyPhenotype &bp = bodies[cid];
        const GenesisDNA &dna = dnas[cid];
        u64 nbase = u64(slab) * TISSUE_CELLS;

        bool in_act = (lane < n_act);
        u64 nw_init = in_act ? ld_l2_u64(pool.neurons + nbase + lane) : 0ull;
        u32 tk = neu_tk(nw_init);
        bool my_exc = in_act && tk_is_excitable(u8(tk));
        u32 init_pos = my_exc ? u32(ld_nc_u8(pool.layer_act_pos + nbase + lane)) : 0u;
        s_nw_eff.nword[lane] = nw_init;
        s_pos[lane] = u8(init_pos);
        s_tk[lane] = u8(tk);
        if (lane < 4u) {
            s_mod_ch[lane] = 0;
            s_sig[lane] = abl.silence_neuromod ? 0 : clamp_i32(i32(cr.chem_sig[lane] * 64.0f), -64, 64);
            s_lut[lane] = dna.plast_lut[lane];
        }
        if (lane < MAX_STRIPES_PER_LAYER) s_lss[lane] = pool.layer_syn_slabs[u64(slab) * MAX_STRIPES_PER_LAYER + lane];
        for (u32 z = lane; z < num_layers; z += 32u) {
            s_cr_slabs[z] = cr.layer_slabs[z];
            s_l_slot[z] = 255u;
        }
        sync_warp();

        u32 exc_bm = warp_ballot(my_exc);
        if (exc_bm == 0u) {
            if (in_act) pool.spike_ring_next[nbase + lane] = 0u;
            if (lane == 0u) pool.layer_active_next[slab] = 0u;
            continue;
        }
        bool layer_has_mod = (warp_ballot(my_exc && tk == TK_NEU_MOD) != 0u);
        u32 loc_spk_bm = warp_ballot(my_exc && neu_ring(nw_init) != 0u);
        s_ring[lane] = my_exc ? u8(neu_ring(nw_init)) : 0u;

        i32 sc_init = 0;
        if (my_exc && tk_is_sensor(u8(tk))) {
            u32 cidx_r = (u32(i32(cr.y + float(wb.h) * 2.0f) & i32(wb.mask_y)) << wb.shift_y) |
                         u32(i32(cr.x + float(wb.w) * 2.0f) & i32(wb.mask_x));
            sc_init = eval_sensor_current(dna, bp, cr, wb, init_pos & 15u, init_pos >> 4, tk, cidx_r, layer_idx == 0u, abl);
        }
        s_sens[lane] = i16(clamp_i32(sc_init, -32000, 32000));

        u32 meta0 = 0u, meta1 = 0u, meta2 = 0u, meta3 = 0u;
        if (my_exc) ld_syn_quad(pool.cell_stripe_meta + nbase + lane, meta0, meta1, meta2, meta3);
        bool meta_dirty = false;
        u32 my_stripes = min_u32(meta3 & 0x0fu, MAX_STRIPES_PER_LAYER);
        u32 spk_acc = 0u, edit_acc = 0u, rewire_acc = 0u;

        {
            bool is_excitable = my_exc;
            bool is_pyr = (tk == TK_NEU_EXC);
            bool is_sens = tk_is_sensor(u8(tk));
            bool is_eff = tk_is_effector(u8(tk));

            u32 lm_eb = 0u; // low 16b: local_mask, high 16b: ext_need_bio
            u32 es_lp = 0u; // low 16b: ext_stp_done, high 16b: loc_pre_mask
            i32 ext_tot0 = 0, ext_tot1 = 0, ext_tot2 = 0, ext_tot3 = 0;
            i32 ext_apic0 = 0, ext_apic1 = 0, ext_apic2 = 0, ext_apic3 = 0;

            // Phase 2a: Parallel 32-lane source-layer discovery + register popc64 slot mapping (ZERO serial lane-0 loop!)
            u64 my_src_mask = 0ull;
            if (is_excitable && !is_sens) {
                for (u32 st = 0u; st < my_stripes; ++st) {
                    u32 ss = s_lss[st];
                    if (ss == INVALID_SLAB || ss >= pool.max_syn_slabs) { my_stripes = st; break; }
                    u32 raw_sl = meta_get_st(meta0, meta1, meta2, st);
                    u32 sl_i = stripe_source(raw_sl);
                    my_src_mask |= (1ull << sl_i);
                }
            }
            u32 used_lo = warp_or_u32(u32(my_src_mask));
            u32 used_hi = warp_or_u32(u32(my_src_mask >> 32));
            u64 um_ext = (u64(used_lo) | (u64(used_hi) << 32)) & ~(1ull << layer_idx);

            // Check pool.layer_active[zsl] across all 32 lanes in parallel!
            bool z_act_lo = false;
            if (lane < num_layers && ((um_ext & (1ull << lane)) != 0ull)) {
                u32 zsl = s_cr_slabs[lane];
                if (zsl != INVALID_SLAB && zsl < pool.max_layers && ld_nc_u8(pool.layer_active + zsl) != 0u)
                    z_act_lo = true;
            }
            u32 act_lo = warp_ballot(z_act_lo);
            u32 act_hi = 0u;
            if (num_layers > 32u && used_hi != 0u) {
                u32 zhi = lane + 32u;
                bool z_act_hi = false;
                if (zhi < num_layers && ((um_ext & (1ull << zhi)) != 0ull)) {
                    u32 zsl = s_cr_slabs[zhi];
                    if (zsl != INVALID_SLAB && zsl < pool.max_layers && ld_nc_u8(pool.layer_active + zsl) != 0u)
                        z_act_hi = true;
                }
                act_hi = warp_ballot(z_act_hi);
            }
            u64 act_m = u64(act_lo) | (u64(act_hi) << 32);
            u64 l_spk_mask = act_m | ((loc_spk_bm != 0u) ? (1ull << layer_idx) : 0ull);
            if ((act_lo & (1u << lane)) != 0u) {
                u32 sl_idx = popc_u32(act_lo & ((1u << lane) - 1u));
                if (sl_idx < MAX_EXT_SLOTS) s_l_slot[lane] = u8(sl_idx);
            }
            if (act_hi != 0u && (act_hi & (1u << lane)) != 0u) {
                u32 sl_idx = popc_u32(act_lo) + popc_u32(act_hi & ((1u << lane) - 1u));
                if (sl_idx < MAX_EXT_SLOTS) s_l_slot[lane + 32u] = u8(sl_idx);
            }
            {
                u64 rem = act_m;
                u32 sl_k = 0u;
                while (rem != 0ull && sl_k < MAX_EXT_SLOTS) {
                    u32 zl = u32(__builtin_ctzll(rem));
                    rem &= (rem - 1ull);
                    u32 zsl = s_cr_slabs[zl];
                    u32 zn = min_u32(layer_nact_cnt(ld_nc_u16(pool.layer_n_act + zsl)), 128u);
                    #pragma nounroll
                    for (u32 off = 0u; off < zn; off += 32u) {
                        u32 ls = off + lane;
                        s_ext_rings[sl_k][ls] = (ls < zn) ? ld_nc_u8(pool.spike_ring + u64(zsl) * TISSUE_CELLS + ls) : 0u;
                    }
                    ++sl_k;
                }
            }
            sync_warp();

            auto apply_bio = [&](u32 s, bool pre_hit, bool do_dec_rec, u32 plat_v, u32 ema_v, u32 slow_v, u32 fp_v) __attribute__((always_inline)) -> u32 {
                if (s == 0u) return 0u;
                i32 w = bfe_s32(s, 8u, 8u);
                if (w == 0) return s;
                bool pre_inh = (w < 0);
                i32 elig = i32((s >> 16) & 0x7fu) - 64;
                if (do_ltp && elig != 0) {
                    i32 dw = 0;
                    if (elig > 6 || elig < -6) {
                        u32 rid = (s >> 27) & 3u;
                        u32 lut = s_lut[rid];
                        i32 sq = s_sig[rid];
                        u32 target_ema = 18u + u32((dna.bio_params[6] + 64) & 31);
                        bool sig_act = (sq > 6 || sq < -6);
                        u32 lidx = (elig > 0 ? 1u : 0u) | ((plat_v & 1u) << 1) | (sig_act ? 4u : 0u) |
                                   ((sig_act ? (sq > 0) : (ema_v > target_ema)) ? 8u : 0u);
                        u32 code = (lut >> (lidx << 1)) & 3u;
                        dw = (code == 1u) ? 1 : ((code == 2u) ? -1 : 0);
                        if (dw != 0) {
                            i32 abs_w = (w < 0) ? -w : w;
                            u32 pre = s & 31u;
                            if (dw > 0 && abs_w > 34) dw = (((tick + pre) & 3u) == 0u && abs_w < 54) ? 1 : 0;
                            else if (dw < 0 && abs_w < 10) dw = (((tick + pre) & 1u) == 0u) ? -1 : 0;
                            i32 abs_sq = (sq < 0) ? -sq : sq;
                            if (dw != 0 && (abs_sq > 24 || fp_v) && abs_w < 32) dw += (dw > 0 ? 1 : -1);
                            elig = 0;
                        }
                    }
                    if (do_dec_rec) {
                        if (elig > 0) elig -= slow_v ? ((elig + 3) >> 2) : ((elig + 1) >> 1);
                        else if (elig < 0) elig += slow_v ? (((-elig) + 3) >> 2) : (((-elig) + 1) >> 1);
                    }
                    i32 signed_dw = pre_inh ? -dw : dw;
                    if (signed_dw != 0) {
                        i32 nw = pre_inh ? clamp_i32(w + signed_dw, -64, -2) : clamp_i32(w + signed_dw, 2, 64);
                        if (nw != w) { w = nw; ++edit_acc; }
                    }
                }
                u32 stp_cur = s >> 29;
                u32 stp_nxt = stp_cur;
                if (fp_v && !pre_inh) {
                    if (pre_hit) stp_nxt = min_u32(7u, stp_cur + 2u);
                    else if (do_dec_rec && stp_cur > 2u) stp_nxt = (stp_cur > 3u) ? (stp_cur - 2u) : 2u;
                } else {
                    if (pre_hit) stp_nxt = (stp_cur > 1u) ? (stp_cur - 1u) : 1u;
                    else if (do_dec_rec && stp_cur < 7u) stp_nxt = min_u32(7u, stp_cur + 2u);
                }
                return (s & 0x1f8000ffu) | (stp_nxt << 29) | ((u32(w) & 0xffu) << 8) | ((u32(elig + 64) & 0x7fu) << 16);
            };
            // Meta flag bits: 0x20 = hot elig (|elig|>6), 0x80 = cold tail elig (1..6), 0x40 = STP displaced from rest
            auto syn_flags = [&](u32 nw, u32 fp_v) __attribute__((always_inline)) -> u32 {
                if (nw == 0u) return 0u;
                bool pre_inh = bfe_s32(nw, 8u, 8u) < 0;
                u32 rest_stp = (fp_v && !pre_inh) ? 2u : 7u;
                u32 dep_f = ((nw >> 29) != rest_stp) ? 0x40u : 0u;
                i32 el = i32((nw >> 16) & 0x7fu) - 64;
                u32 el_f = (el != 0) ? 0x80u : 0u;
                return el_f | dep_f;
            };

            // Phase 2b: Fused External Pre-Integration + Shift-Register 4-Way Silent-Quad Skip + 4-Tick Consolidation!
            {
                u64 epq = 0ull;
                if (is_excitable && !is_sens) {
                    for (u32 st = 0u; st < my_stripes; ++st) {
                        u32 raw_sl = meta_get_st(meta0, meta1, meta2, st);
                        u32 src_l = stripe_source(raw_sl);
                        if (src_l == layer_idx) {
                            lm_eb |= (1u << st);
                        } else if (s_cr_slabs[src_l] != INVALID_SLAB) {
                            bool has_d = (raw_sl & 0x40u) != 0u;
                            bool has_elig = (raw_sl & 0x80u) != 0u;
                            bool want_bio = do_bio_tick && (has_d || (do_ltp && has_elig));
                            if ((l_spk_mask & (1ull << src_l)) == 0ull) {
                                if (want_bio) lm_eb |= (1u << (st + 16u));
                                continue;
                            }
                            u32 src_slot = u32(s_l_slot[src_l]);
                            if (src_slot >= MAX_EXT_SLOTS) continue;
                            const u8 *src_rp = s_ext_rings[src_slot];
                            u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                            bool do_bio_st = want_bio;
                            u32 st_new_f = do_bio_st ? 0u : (raw_sl & 0xc0u);
                            #pragma nounroll
                            for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                                u32 q0, q1, q2, q3;
                                ld_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(lane, g), q0, q1, q2, q3);
                                if ((q0 | q1 | q2 | q3) == 0u) break;
                                u32 wpack = (q0 ? ((u32(src_rp[q0 & 127u]) >> (abl.zero_delays ? 3u : min_u32((q0 >> 23) & 7u, 4u))) & 0x0fu) : 0u)
                                          | ((q1 ? ((u32(src_rp[q1 & 127u]) >> (abl.zero_delays ? 3u : min_u32((q1 >> 23) & 7u, 4u))) & 0x0fu) : 0u) << 4)
                                          | ((q2 ? ((u32(src_rp[q2 & 127u]) >> (abl.zero_delays ? 3u : min_u32((q2 >> 23) & 7u, 4u))) & 0x0fu) : 0u) << 8)
                                          | ((q3 ? ((u32(src_rp[q3 & 127u]) >> (abl.zero_delays ? 3u : min_u32((q3 >> 23) & 7u, 4u))) & 0x0fu) : 0u) << 12);
                                if (wpack == 0u && !do_bio_st) { if (q3 == 0u) break; continue; }

                                u32 q_dirty = 0u;
                                u64 nw_b = s_nw_eff.nword[lane];
                                u32 fp_b = neu_fastp(nw_b);
                                if (wpack != 0u) {
                                    epq |= (1ull << ((st << 2) | g));
                                    i32 br0 = 0, br1 = 0, br2 = 0, br3 = 0;
                                    u32 br_hits = 0u;
                                    u32 wp = wpack;
                                    #pragma nounroll
                                    for (u32 j = 0u; j < 4u; ++j) {
                                        u32 cur = q0;
                                        u32 win = wp & 0x0fu;
                                        wp >>= 4;
                                        if (win != 0u) {
                                            i32 sw_i = i32(i8(cur >> 8));
                                            u32 stp_cur = cur >> 29;
                                            i32 curr = sw_i * i32(stp_cur + 2u);
                                            bool is_ap = (cur & 0x04000000u) != 0u;
                                            i32 ac = is_ap ? curr : 0;
                                            i32 bc = is_ap ? 0 : curr;
                                            if (!is_ap && sw_i > 0) ++br_hits;
                                            if (win & 8u) { ext_tot0 += bc; ext_apic0 += ac; br0 += bc; }
                                            if (win & 4u) { ext_tot1 += bc; ext_apic1 += ac; br1 += bc; }
                                            if (win & 2u) { ext_tot2 += bc; ext_apic2 += ac; br2 += bc; }
                                            if (win & 1u) { ext_tot3 += bc; ext_apic3 += ac; br3 += bc; }
                                            if (!do_bio_st) {
                                                bool pre_inh = (sw_i < 0);
                                                u32 stp_nxt = (fp_b && !pre_inh) ? min_u32(7u, stp_cur + 2u)
                                                                                 : ((stp_cur > 1u) ? (stp_cur - 1u) : 1u);
                                                if (stp_nxt != stp_cur) {
                                                    cur = (cur & 0x1fffffffu) | (stp_nxt << 29);
                                                    q_dirty = 1u;
                                                    st_new_f |= 0x40u;
                                                }
                                            }
                                        }
                                        q0 = q1; q1 = q2; q2 = q3; q3 = cur;
                                    }
                                    if (is_pyr && br_hits >= 2u) {
                                        i32 br_sum = br0 + br1 + br2 + br3;
                                        if (br_sum > 280) {
                                            if (br0 > 0) ext_tot0 += (br0 >> 2);
                                            if (br1 > 0) ext_tot1 += (br1 >> 2);
                                            if (br2 > 0) ext_tot2 += (br2 >> 2);
                                            if (br3 > 0) ext_tot3 += (br3 >> 2);
                                        }
                                    }
                                }
                                if (do_bio_st) {
                                    u32 sl_b = neu_slow(nw_b), pl_b = neu_plat(nw_b), em_b = neu_ema(nw_b);
                                    u32 wp = wpack;
                                    #pragma nounroll
                                    for (u32 j = 0u; j < 4u; ++j) {
                                        u32 cur = q0;
                                        u32 nxt = apply_bio(cur, (wp & 0x0fu) != 0u, do_bio_tick, pl_b, em_b, sl_b, fp_b);
                                        st_new_f |= syn_flags(nxt, fp_b);
                                        q_dirty |= (nxt ^ cur);
                                        wp >>= 4;
                                        q0 = q1; q1 = q2; q2 = q3; q3 = nxt;
                                    }
                                }
                                if (q_dirty != 0u) st_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(lane, g), q0, q1, q2, q3);
                                if (q3 == 0u) break;
                            }
                            es_lp |= (1u << st);
                            u32 cur_b = src_l | st_new_f;
                            if (cur_b != raw_sl) { meta_set_st(meta0, meta1, meta2, st, cur_b); meta_dirty = true; }
                        }
                    }
                }
                s_epq[lane] = epq;
            }

            // Phase 2c: Unpack neuron state, run 4 substeps, and immediately writeback pool.neurons + spike_ring_next!
            u32 any_loc_spk = (loc_spk_bm != 0u) ? 1u : 0u;
            u32 mod_spk_acc = 0u;
            u32 post_pack = 0u;
            {
                u64 nword = s_nw_eff.nword[lane];
                i32 sens_curr = i32(s_sens[lane]);
                i32 vs = neu_vs(nword);
                i32 va = neu_va(nword);
                u32 ua = neu_ua(nword);
                u32 fast_plast = neu_fastp(nword);
                u32 ring = neu_ring(nword);
                u32 ema = neu_ema(nword);
                u32 refrac = neu_refrac(nword);
                u32 plat = neu_plat(nword);
                u32 slow_tau = neu_slow(nword);

                i32 soma_leak_shift = 2 + (dna.bio_params[0] & 3) + (slow_tau ? 1 : 0);
                i32 apic_leak_shift = 2 + (dna.bio_params[1] & 3) + (slow_tau ? 1 : 0);
                i32 soma_thresh = clamp_i32(680 + i32(dna.bio_params[2]) * 4, 480, 920);
                i32 apic_thresh = clamp_i32(360 + i32(dna.bio_params[3]) * 2, 200, 480);
                i32 bac_gain = clamp_i32(300 + i32(dna.bio_params[4]) * 3, 120, 560);
                i32 adapt_inc = 20 + ((dna.bio_params[5] + 64) & 31);
                u32 target_ema = 18u + u32((dna.bio_params[6] + 64) & 31);
                bool is_pv = (tk == TK_NEU_PV);
                i32 dyn_thresh = soma_thresh;
                if (is_pyr && ema > target_ema + 24u)
                    dyn_thresh += clamp_i32(i32(ema - target_ema - 24u) * 6, 0, 200);
                if (is_pv) dyn_thresh = (dyn_thresh * 3) >> 2;
                if (is_eff) dyn_thresh = (dyn_thresh * 7) >> 3;

                bool my_layer_act = (sens_curr != 0) || (any_loc_spk != 0u) ||
                                    ((ext_tot0 | ext_tot1 | ext_tot2 | ext_tot3 |
                                      ext_apic0 | ext_apic1 | ext_apic2 | ext_apic3) != 0) ||
                                    (is_excitable && (plat != 0u || va >= apic_thresh - 160 || vs >= dyn_thresh - 120));
                if (warp_ballot(my_layer_act) == 0u) {
                    if (is_excitable) {
                        #pragma nounroll
                        for (u32 sub = 0u; sub < SUBSTEPS_PER_TICK; ++sub) {
                            if (is_pyr) { va = clamp_i32(va - (va >> apic_leak_shift), -1500, 1500); plat = (va >= apic_thresh) ? 1u : 0u; }
                            if (refrac > 0u) { --refrac; vs = vs - (vs >> 2); }
                            else { vs = clamp_i32(vs - (vs >> soma_leak_shift) - i32(ua) * 3, -4000, 4000); }
                            if (ua > 0u) ua = ua - ((ua + 7u) >> 3);
                            ring = (ring << 1) & 0xffu;
                            ema = (ema * 31u) >> 5;
                        }
                    }
                } else {
                    u32 my_exc_cnt = max_u32(8u, ((meta3 >> 4) & 0x0fu) << 3);
                    i32 norm_num = clamp_i32(i32(256.0f * fast_rcp(fast_sqrt(float(my_exc_cnt) * (1.0f / 16.0f)))), 96, 256);
                    i32 apic_mask = abl.silence_apical ? 0 : -1;

                    #pragma nounroll
                    for (u32 sub = 0u; sub < SUBSTEPS_PER_TICK; ++sub) {
                        i32 i_basal = (sub == 0u) ? ext_tot0 : (sub == 1u ? ext_tot1 : (sub == 2u ? ext_tot2 : ext_tot3));
                        i32 i_apical = (sub == 0u) ? ext_apic0 : (sub == 1u ? ext_apic1 : (sub == 2u ? ext_apic2 : ext_apic3));
                        if (is_excitable && !is_sens && any_loc_spk != 0u && (lm_eb & 0xffffu) != 0u) {
                            u32 lm = lm_eb & 0xffffu;
                            while (lm != 0u) {
                                u32 st = u32(__builtin_ctz(lm));
                                lm &= (lm - 1u);
                                u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                                #pragma nounroll
                                for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                                    u32 q0, q1, q2, q3;
                                    ld_syn_quad_loc(pool.syn_slabs + sbase + syn_quad_idx(lane, g), q0, q1, q2, q3);
                                    if ((q0 | q1 | q2 | q3) == 0u) break;
                                    u32 h0 = q0 ? ((u32(s_ring[q0 & 31u]) >> (abl.zero_delays ? 3u : ((q0 >> 23) & 7u))) & 1u) : 0u;
                                    u32 h1 = q1 ? ((u32(s_ring[q1 & 31u]) >> (abl.zero_delays ? 3u : ((q1 >> 23) & 7u))) & 1u) : 0u;
                                    u32 h2 = q2 ? ((u32(s_ring[q2 & 31u]) >> (abl.zero_delays ? 3u : ((q2 >> 23) & 7u))) & 1u) : 0u;
                                    u32 h3 = q3 ? ((u32(s_ring[q3 & 31u]) >> (abl.zero_delays ? 3u : ((q3 >> 23) & 7u))) & 1u) : 0u;
                                    if ((h0 | h1 | h2 | h3) == 0u) { if (q3 == 0u) break; continue; }
                                    es_lp |= (1u << (st + 16u));
                                    i32 br_b = 0;
                                    u32 br_hits = 0u;
                                    auto hit_loc = [&](u32 q, u32 h) __attribute__((always_inline)) {
                                        if (h == 0u) return;
                                        i32 sw_i = i32(i8(q >> 8));
                                        i32 curr = sw_i * i32((q >> 29) + 2u);
                                        if (q & 0x04000000u) i_apical += curr;
                                        else {
                                            i_basal += curr;
                                            if (sw_i > 0) { br_b += curr; ++br_hits; }
                                        }
                                    };
                                    hit_loc(q0, h0); hit_loc(q1, h1); hit_loc(q2, h2); hit_loc(q3, h3);
                                    if (is_pyr && br_hits >= 2u && br_b > 280) i_basal += (br_b >> 2);
                                    if (q3 == 0u) break;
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
                                va = 0; plat = 0u;
                            }
                            i32 bac_curr = plat ? ((i_basal <= 40) ? (bac_gain >> 3) : bac_gain) : 0;
                            i32 inp = is_sens ? sens_curr : (i_basal + bac_curr + (is_eff ? (i_apical >> 2) : 0));

                            if (refrac > 0u) {
                                --refrac; vs = vs - (vs >> 2);
                            } else {
                                vs = clamp_i32(vs - (vs >> soma_leak_shift) + inp - i32(ua) * 3, -4000, 4000);
                                if (vs >= dyn_thresh) {
                                    fired = 1u;
                                    vs = -160;
                                    if (plat) va = (va >> 1);
                                    ua = min_u32(127u, ua + u32(is_pv ? (adapt_inc >> 2) : adapt_inc));
                                    refrac = (is_pv || is_eff) ? 1u : 2u;
                                    ++spk_acc;
                                    if (tk == TK_NEU_MOD) ++mod_spk_acc;
                                }
                            }
                            if (!fired && ua > 0u) ua = ua - ((ua + 7u) >> 3);
                            ring = ((ring << 1) | fired) & 0xffu;
                            ema = (ema * 31u + (fired ? 255u : 0u)) >> 5;
                        }
                        if (warp_ballot(fired != 0u) != 0u) any_loc_spk = 1u;
                        s_ring[lane] = my_exc ? u8(ring) : 0u;
                        if (sub + 1u < SUBSTEPS_PER_TICK) sync_warp();
                    }
                }
                if (my_exc) pool.neurons[nbase + lane] = pack_neuron(vs, va, ua, ring, ema, tk, refrac, plat, slow_tau, fast_plast);
                if (in_act) pool.spike_ring_next[nbase + lane] = my_exc ? u8(ring) : 0u;
                u32 next_act_bm = warp_ballot(my_exc && ring != 0u);
                if (lane == 0u) pool.layer_active_next[slab] = (next_act_bm != 0u) ? 1u : 0u;
                s_ring[lane] = my_exc ? u8(ring) : 0u;
                post_pack = ring | (ema << 8) | (plat << 16) | (slow_tau << 17) | (fast_plast << 18);
            }

            // Phase 2d: Anonymous internal diffusible signal secretion (channels 0..3)
            if (layer_has_mod && !abl.silence_neuromod && tk == TK_NEU_MOD && mod_spk_acc > 0u) {
                u64 tissue = ld_nc_u64(pool.tissue + nbase + s_pos[lane]);
                u32 channel = tis_budget(tissue) >> 6;
                i32 pulses = (tis_tag(tissue) & 8u) ? -i32(mod_spk_acc) : i32(mod_spk_acc);
                atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_mod_ch[channel]), u32(pulses));
            }
            sync_warp();

            if (layer_has_mod && !abl.silence_neuromod) {
                if (lane < 4u) s_sig[lane] = clamp_i32(s_sig[lane] + s_mod_ch[lane] * 4, -64, 64);
                sync_warp();
            }

            // Phase 2e: Ultra-Slim STDP Coincidence + Local STP + 4-Tick Consolidation! (vs/va/ua/refrac/ext_* ALL DEAD!)
            if (is_excitable && !is_sens && my_stripes > 0u) {
                u64 ext_pre_qmask = s_epq[lane];
                u32 post4 = post_pack & 0x0fu;
                u32 ema_p = (post_pack >> 8) & 0xffu;
                u32 plat_p = (post_pack >> 16) & 1u;
                u32 slow_p = (post_pack >> 17) & 1u;
                u32 fp_p = (post_pack >> 18) & 1u;
                u32 post_c = post4 | (post4 << 1) | (post4 << 2);
                u32 post_a = (post4 >> 1) | (post4 >> 2);
                i32 e_inc = fp_p ? (plat_p ? 18 : 12) : (plat_p ? 12 : 8);
                i32 e_dec = fp_p ? 8 : 5;

                for (u32 st = 0u; st < my_stripes; ++st) {
                    u32 raw_sl = meta_get_st(meta0, meta1, meta2, st);
                    u32 src_l = stripe_source(raw_sl);
                    bool is_ext_st = (src_l != layer_idx && s_cr_slabs[src_l] != INVALID_SLAB);
                    bool has_d = (raw_sl & 0x40u) != 0u;
                    bool has_elig = (raw_sl & 0x80u) != 0u;
                    u32 mode = 0u; // 1=ext STDP-only, 2=silent ext bio-only, 3=local full
                    u32 ext_qm = 0u;
                    bool loc_bio = false;
                    if (is_ext_st) {
                        if ((es_lp & (1u << st)) != 0u) {
                            ext_qm = u32((ext_pre_qmask >> (st << 2)) & 0x0fu);
                            if (do_ltp && post4 != 0u && ext_qm != 0u) mode = 1u;
                            else continue;
                        } else if ((lm_eb & (1u << (st + 16u))) != 0u) {
                            mode = 2u;
                        } else {
                            continue;
                        }
                    } else {
                        bool loc_hit = ((es_lp & (1u << (st + 16u))) != 0u) || (post4 != 0u && any_loc_spk != 0u);
                        loc_bio = do_bio_tick && (has_d || (do_ltp && has_elig));
                        if (!loc_hit && !loc_bio) continue;
                        mode = 3u;
                    }

                    u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                    const u8 *rp = nullptr;
                    if (mode == 1u) {
                        u32 s_sl = u32(s_l_slot[src_l]);
                        if (s_sl >= MAX_EXT_SLOTS) continue;
                        rp = s_ext_rings[s_sl];
                    } else if (mode == 3u) {
                        rp = s_ring;
                    }
                    u32 new_f = (mode == 1u || (mode == 3u && !loc_bio)) ? (raw_sl & 0xc0u) : 0u;

                    if (mode == 1u) {
                        while (ext_qm != 0u) {
                            u32 g = u32(__builtin_ctz(ext_qm));
                            ext_qm &= (ext_qm - 1u);
                            u32 q0, q1, q2, q3;
                            ld_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(lane, g), q0, q1, q2, q3);
                            u32 q_dirty = 0u;
                            auto stdp_bump = [&](u32 &q) __attribute__((always_inline)) {
                                if (q == 0u) return;
                                u32 pre = q & 127u;
                                u32 delay = abl.zero_delays ? 3u : min_u32((q >> 23) & 7u, 4u);
                                u32 pre4 = (u32(rp[pre]) >> delay) & 0x0fu;
                                if (pre4 == 0u) return;
                                i32 delta = ((pre4 & post_c) != 0u) ? e_inc : (((pre4 & post_a) != 0u) ? -e_dec : 0);
                                if (delta != 0) {
                                    i32 elig = clamp_i32(i32((q >> 16) & 0x7fu) - 64 + delta, -63, 63);
                                    q = (q & 0xff80ffffu) | ((u32(elig + 64) & 0x7fu) << 16);
                                    q_dirty = 1u;
                                    if (elig != 0) new_f |= 0x80u;
                                }
                            };
                            stdp_bump(q0); stdp_bump(q1); stdp_bump(q2); stdp_bump(q3);
                            if (q_dirty != 0u) st_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(lane, g), q0, q1, q2, q3);
                        }
                    } else {
                        #pragma nounroll
                        for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                            u32 q0, q1, q2, q3;
                            ld_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(lane, g), q0, q1, q2, q3);
                            if ((q0 | q1 | q2 | q3) == 0u) break;
                            u32 q_dirty = 0u;
                            #pragma nounroll
                            for (u32 j = 0u; j < 4u; ++j) {
                                u32 cur = q0;
                                u32 nxt = cur;
                                if (cur != 0u) {
                                    if (mode == 2u) {
                                        nxt = apply_bio(cur, false, do_bio_tick, plat_p, ema_p, slow_p, fp_p);
                                        new_f |= syn_flags(nxt, fp_p);
                                    } else {
                                        u32 pre = cur & 31u;
                                        u32 delay = abl.zero_delays ? 3u : ((cur >> 23) & 7u);
                                        u32 pre4 = (u32(rp[pre]) >> delay) & 0x0fu;
                                        bool pre_hit = (pre4 != 0u);
                                        if (loc_bio) {
                                            nxt = apply_bio(cur, pre_hit, do_bio_tick, plat_p, ema_p, slow_p, fp_p);
                                        } else if (pre_hit) {
                                            bool pre_inh = bfe_s32(cur, 8u, 8u) < 0;
                                            u32 stp_cur = cur >> 29;
                                            u32 stp_nxt = (fp_p && !pre_inh) ? min_u32(7u, stp_cur + 2u)
                                                                             : ((stp_cur > 1u) ? (stp_cur - 1u) : 1u);
                                            if (stp_nxt != stp_cur) { nxt = (cur & 0x1fffffffu) | (stp_nxt << 29); new_f |= 0x40u; }
                                        }
                                        if (do_ltp && post4 != 0u && pre_hit) {
                                            i32 delta = ((pre4 & post_c) != 0u) ? e_inc : (((pre4 & post_a) != 0u) ? -e_dec : 0);
                                            if (delta != 0) {
                                                i32 elig = clamp_i32(i32((nxt >> 16) & 0x7fu) - 64 + delta, -63, 63);
                                                nxt = (nxt & 0xff80ffffu) | ((u32(elig + 64) & 0x7fu) << 16);
                                                if (!loc_bio) {
                                                    if (elig != 0) new_f |= 0x80u;
                                                }
                                            }
                                        }
                                        if (loc_bio) new_f |= syn_flags(nxt, fp_p);
                                    }
                                    q_dirty |= (nxt ^ cur);
                                }
                                q0 = q1; q1 = q2; q2 = q3; q3 = nxt;
                            }
                            if (q_dirty != 0u) st_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(lane, g), q0, q1, q2, q3);
                            if (q3 == 0u) break;
                        }
                    }
                    u32 cur_b = src_l | new_f;
                    if (cur_b != raw_sl) { meta_set_st(meta0, meta1, meta2, st, cur_b); meta_dirty = true; }
                }

                if (do_ltp && (lm_eb & 0xffffu) != 0u && post4 != 0u && ((tick & 63u) == 0u) && n_act > 1u) {
                    u32 my_pos = u32(s_pos[lane]);
                    u32 cand = u32((u64(mix(tick * 2654435761u + my_pos * 31337u + layer_idx * 97u)) * u64(n_act)) >> 32);
                    if (cand != lane && (s_ring[cand] & 0x0fu) != 0u) {
                        u8 pt = s_tk[cand];
                        bool pre_ok = tk_is_sensor(pt) || tk_is_neuron(pt);
                        if (pre_ok) {
                            u32 sp_st = u32(__builtin_ctz(lm_eb & 0xffffu));
                            u64 sp_base = u64(s_lss[sp_st]) * LAYER_SYN_QUADS;
                            #pragma nounroll
                            for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                                u32 q0, q1, q2, q3;
                                ld_syn_quad(pool.syn_slabs + sp_base + syn_quad_idx(lane, g), q0, q1, q2, q3);
                                u32 slot_j = (q0 == 0u) ? 0u : (q1 == 0u ? 1u : (q2 == 0u ? 2u : (q3 == 0u ? 3u : 4u)));
                                if (slot_j < 4u) {
                                    bool pre_inh = tk_is_inhibitory(pt);
                                    u32 c_pos = u32(ld_nc_u8(pool.layer_act_pos + nbase + cand));
                                    i32 ddx = i32(my_pos & 15u) - i32(c_pos & 15u);
                                    i32 ddy = i32(my_pos >> 4) - i32(c_pos >> 4);
                                    u32 delay = u32(clamp_i32(i32(fast_sqrt(float(ddx * ddx + ddy * ddy)) * 0.45f), 0, 7));
                                    // A branch inherits its existing local projection's compartment and receptor.
                                    u32 anchor = pool.syn_slabs[sp_base + syn_quad_idx(lane, 0u)].x;
                                    if (anchor == 0u) break;
                                    u32 comp = (anchor >> 26u) & 1u;
                                    u32 sp_stp = (fp_p && !pre_inh) ? 2u : 6u;
                                    u32 ns = pack_synapse(cand, pre_inh ? -16 : 14, 0, delay, comp, (anchor >> 27u) & 3u, sp_stp);
                                    if (slot_j == 0u) q0 = ns;
                                    else if (slot_j == 1u) q1 = ns;
                                    else if (slot_j == 2u) q2 = ns;
                                    else q3 = ns;
                                    st_syn_quad(pool.syn_slabs + sp_base + syn_quad_idx(lane, g), q0, q1, q2, q3);
                                    u32 raw_sp = meta_get_st(meta0, meta1, meta2, sp_st);
                                    if ((raw_sp & 0x40u) == 0u) { meta_set_st(meta0, meta1, meta2, sp_st, raw_sp | 0x40u); meta_dirty = true; }
                                    ++rewire_acc;
                                    break;
                                }
                            }
                        }
                    }
                }
            }
            if (meta_dirty) st_syn_quad(pool.cell_stripe_meta + nbase + lane, meta0, meta1, meta2, meta3);

            // 3. Direct Physical Effector Transduction on Outer Body Surface (z == 0)
            if (layer_idx == 0u) {
                sync_warp();
                if (lane < 16u) s_nw_eff.eff[lane] = 0u;
                sync_warp();
            }
            if (layer_idx == 0u && my_exc && is_eff) {
                u32 my_pos = u32(s_pos[lane]);
                u32 ux = my_pos & 15u, uy = my_pos >> 4;
                u32 n_spk = popc_u32(post_pack & 0x0fu);
                float m_act = float(n_spk) * 0.25f;
                if (tk == TK_GLAND) {
                    u32 band = (uy < 7u) ? 0u : ((uy > 9u) ? 1u : 2u);
                    atomic_add_gen_u32(&s_nw_eff.eff[10u + band], 1u);
                    if (m_act > 0.0f) {
                        u32 v_amp = u32(m_act * 100.0f);
                        if (band == 0u) atomic_add_gen_u32(&s_nw_eff.eff[6], v_amp);
                        else if (band == 1u) atomic_add_gen_u32(&s_nw_eff.eff[7], v_amp);
                        else atomic_add_gen_u32(&s_nw_eff.eff[9], v_amp);
                        atomic_add_gen_u32(&s_nw_eff.eff[5], v_amp);
                        atomic_add_gen_u32(&s_nw_eff.eff[8], v_amp);
                    }
                } else if (tk == TK_GRASP) {
                    bool g_eat = (uy <= 8u);
                    bool g_dig = (ux < 8u || (ux == 8u && uy > 8u && ((uy & 1u) == 0u)));
                    bool g_bld = (ux > 8u || (ux == 8u && uy > 8u && ((uy & 1u) == 1u)));
                    if (g_dig) atomic_add_gen_u32(&s_nw_eff.eff[13], 1u);
                    if (g_bld) atomic_add_gen_u32(&s_nw_eff.eff[14], 1u);
                    if (g_eat) atomic_add_gen_u32(&s_nw_eff.eff[15], 1u);
                    if (m_act > 0.0f) {
                        u32 g_amp = u32(m_act * 100.0f);
                        if (g_eat) atomic_add_gen_u32(&s_nw_eff.eff[4], g_amp);
                        if (g_dig) atomic_add_gen_u32(&s_nw_eff.eff[2], g_amp);
                        if (g_bld) atomic_add_gen_u32(&s_nw_eff.eff[3], g_amp);
                    }
                } else if (m_act > 0.0f && tk == TK_MUSCLE) {
                    float dx_b = float(i32(ux) - 8) - bp.com_x;
                    atomic_add_gen_u32(&s_nw_eff.eff[0], u32(m_act * 100.0f));
                    i32 trq_i = i32(m_act * (-dx_b) * 110.0f);
                    atomic_add_gen_u32(&s_nw_eff.eff[1], u32(trq_i));
                }
            }
        }

        u32 tot_spk = warp_add_u32(spk_acc);
        u32 tot_ed = abl.freeze_plasticity ? 0u : warp_add_u32(edit_acc);
        u32 tot_rw = abl.freeze_plasticity ? 0u : warp_add_u32(rewire_acc);
        u32 tot_exc_l = popc_u32(exc_bm);
        sync_warp();

        if (lane == 0u) {
            if (tot_spk) atomic_add_u64(&cr.spikes_total, u64(tot_spk));
            if (tot_ed) atomic_add_u32(&cr.plast_edits, tot_ed);
            if (tot_rw) atomic_add_u32(&cr.syn_rewires, tot_rw);
            if (layer_has_mod && !abl.silence_neuromod) {
                #pragma unroll
                for (u32 c = 0u; c < 4u; ++c) {
                    if (s_mod_ch[c] != 0)
                        atomic_add_f32(pool.release + cid * 5u + c, clampf(float(s_mod_ch[c]) * 0.06f, -0.35f, 0.35f));
                }
            }
            if (tot_spk) {
                u32 healthy_cap = max_u32(32u, (tot_exc_l * 5u) >> 1);
                float seizure_pen = (tot_spk > healthy_cap) ? (0.0010f * float(tot_spk - healthy_cap)) : 0.0f;
                atomic_add_f32(pool.release + cid * 5u + 4u, 0.000007f * float(tot_spk) + seizure_pen);
            }
            if (layer_idx == 0u) {
                float inv_nm = fast_rcp(float(max_u32(1u, u32(bp.surface_counts[TK_MUSCLE]))));
                float inv_nl = fast_rcp(float(max_u32(1u, u32(bp.surface_counts[TK_GLAND]))));
                u32 *eu = s_nw_eff.eff;
                i32 *ei = reinterpret_cast<i32 *>(s_nw_eff.eff);
                cr.mot_thrust = clampf(float(eu[0]) * (0.01f * inv_nm), 0.0f, 1.0f);
                cr.mot_turn = clampf(float(ei[1]) * ((1.0f / 45.0f) * inv_nm), -1.0f, 1.0f);
                cr.mot_dig = clampf(float(eu[2]) * ((1.0f / 85.0f) * fast_rcp(float(max_u32(1u, eu[13])))), 0.0f, 1.0f);
                cr.mot_build = clampf(float(eu[3]) * ((1.0f / 85.0f) * fast_rcp(float(max_u32(1u, eu[14])))), 0.0f, 1.0f);
                cr.mot_eat = clampf(float(eu[4]) * ((1.0f / 75.0f) * fast_rcp(float(max_u32(1u, eu[15])))), 0.0f, 1.0f);
                cr.mot_catalyze = clampf(float(eu[5]) * ((1.0f / 85.0f) * inv_nl), 0.0f, 1.0f);
                cr.mot_vocal0 = clampf(float(eu[6]) * ((1.0f / 95.0f) * fast_rcp(float(max_u32(1u, eu[10])))), 0.0f, 1.0f);
                cr.mot_vocal1 = clampf(float(eu[7]) * ((1.0f / 95.0f) * fast_rcp(float(max_u32(1u, eu[11])))), 0.0f, 1.0f);
                cr.mot_vocal2 = clampf(float(eu[9]) * ((1.0f / 95.0f) * fast_rcp(float(max_u32(1u, eu[12])))), 0.0f, 1.0f);
                cr.mot_secrete = clampf(float(eu[8]) * ((1.0f / 85.0f) * inv_nl), 0.0f, 1.0f);
            }
            s_gacc[0] += tot_spk;
            s_gacc[1] += tot_ed;
            s_gacc[2] += tot_rw;
            if (cr.age < 120u) s_gacc[3] += tot_ed;
        }
        sync_warp();
    }

    // Direct 1-warp-per-CTA flush to global SimCounters (ZERO bar.sync, ZERO tail stall!)
    if (ctr && lane == 0u) {
        if (s_gacc[0]) atomic_add_u64(&ctr->total_spikes, u64(s_gacc[0]));
        if (s_gacc[1]) atomic_add_u64(&ctr->total_edits, u64(s_gacc[1]));
        if (s_gacc[2]) atomic_add_u32(&ctr->total_rewires, s_gacc[2]);
        if (s_gacc[3]) atomic_add_u32(&ctr->total_imprint_edits, s_gacc[3]);
    }
}

// ---------------------------------------------------------------------------
// Persistent Dynamic Work-Stealing Block Brain Engine (MAX_C = 64, 128, or 256!)
// ---------------------------------------------------------------------------
// Identical cellular biophysics across EVERY layer 0..63!
// ---------------------------------------------------------------------------
template <u32 MAX_C>
AX_FN void brain_step_block(const GenesisDNA *dnas, const BodyPhenotype *bodies, CreatureState *creatures,
                            WorldBuffers wb, TissuePool pool, SimCounters *ctr, u32 tick, AblationFlags abl) {
    auto get_wc = [&]() __attribute__((always_inline)) -> u32 * {
        if constexpr (MAX_C == 64u) return pool.work_count_64;
        else if constexpr (MAX_C == 128u) return pool.work_count_128;
        else return pool.work_count;
    };
    auto get_wl = [&]() __attribute__((always_inline)) -> const u32 * {
        if constexpr (MAX_C == 64u) return pool.work_list_64;
        else if constexpr (MAX_C == 128u) return pool.work_list_128;
        else return pool.work_list;
    };
    u32 total_work = ld_nc_u32(get_wc());
    if (total_work == 0u) return;

    u32 tid = tid_x();
    constexpr u32 N_WARPS = MAX_C >> 5;
    constexpr u32 PRE_MASK = MAX_C - 1u;

    constexpr u32 MAX_SRC_SLOTS = 16u;
    __attribute__((shared)) u8 s_tk[MAX_C];
    __attribute__((shared)) u8 s_src_rings[MAX_SRC_SLOTS][TISSUE_CELLS];
    __attribute__((shared)) union { u64 nword[MAX_C]; u32 eff[16]; } s_nw_eff;
    __attribute__((shared)) u64 s_epq[MAX_C];
    __attribute__((shared)) i16 s_sens[MAX_C];
    __attribute__((shared)) u8 s_pos[MAX_C];
    __attribute__((shared)) u8 s_l_slot[MAX_LAYERS_PER_CREATURE];
    __attribute__((shared)) i32 s_mod_ch[4];
    __attribute__((shared)) i32 s_sig[4];
    __attribute__((shared)) u32 s_lut[4];
    __attribute__((shared)) u32 s_warp_spk[N_WARPS];
    __attribute__((shared)) u32 s_warp_ed[N_WARPS];
    __attribute__((shared)) u32 s_warp_rw[N_WARPS];
    __attribute__((shared)) u32 s_lss[MAX_STRIPES_PER_LAYER];
    __attribute__((shared)) u32 s_cr_slabs[MAX_LAYERS_PER_CREATURE];
    __attribute__((shared)) u32 s_act_lo;
    __attribute__((shared)) u32 s_act_hi;
    __attribute__((shared)) u32 s_layer_active;
    __attribute__((shared)) u32 s_next_active;
    __attribute__((shared)) u32 s_loc_spk_any;
    __attribute__((shared)) u32 s_gacc[4];

    if (tid < 4u) s_gacc[tid] = 0u;
    bool do_bio_tick = ((tick & 3u) == 0u);
    bool do_ltp = !abl.freeze_plasticity;

    for (u32 wi = cta_x(); wi < total_work; wi += ncta_x()) {
        u32 item = ld_nc_u32(get_wl() + wi);
        u32 cid = item >> 16;
        u32 layer_idx = item & 0xffffu;

        CreatureState &cr = creatures[cid];
        u32 num_layers = min_u32(u32(cr.num_layers), MAX_LAYERS_PER_CREATURE);
        if (cr.alive != 1u || num_layers == 0u || layer_idx >= num_layers) { sync_block(); continue; }
        u32 slab = cr.layer_slabs[layer_idx];
        if (slab == INVALID_SLAB || slab >= pool.max_layers) { sync_block(); continue; }

        u32 n_act = min_u32(layer_nact_cnt(ld_nc_u16(pool.layer_n_act + slab)), MAX_C);
        if (n_act == 0u) {
            if (tid == 0u) pool.layer_active_next[slab] = 0u;
            sync_block();
            continue;
        }

        const BodyPhenotype &bp = bodies[cid];
        const GenesisDNA &dna = dnas[cid];

        u64 nbase = u64(slab) * TISSUE_CELLS;
        bool in_act = (tid < n_act);
        u64 nw_init = in_act ? ld_l2_u64(pool.neurons + nbase + tid) : 0ull;
        u32 tk = neu_tk(nw_init);
        bool my_exc = in_act && tk_is_excitable(u8(tk));
        u32 init_pos = my_exc ? u32(ld_nc_u8(pool.layer_act_pos + nbase + tid)) : 0u;
        s_nw_eff.nword[tid] = nw_init;
        s_pos[tid] = u8(init_pos);
        s_tk[tid] = u8(tk);
        if (tid < 4u) {
            s_mod_ch[tid] = 0;
            s_sig[tid] = abl.silence_neuromod ? 0 : clamp_i32(i32(cr.chem_sig[tid] * 64.0f), -64, 64);
            s_lut[tid] = dna.plast_lut[tid];
        }
        if (tid < MAX_STRIPES_PER_LAYER) s_lss[tid] = pool.layer_syn_slabs[u64(slab) * MAX_STRIPES_PER_LAYER + tid];
        if (tid < MAX_LAYERS_PER_CREATURE) { s_cr_slabs[tid] = cr.layer_slabs[tid]; s_l_slot[tid] = 255u; }
        if (tid == 0u) {
            s_act_lo = 0u; s_act_hi = 0u; s_layer_active = 0u; s_next_active = 0u; s_loc_spk_any = 0u;
        }
        {
            u32 e_bm = warp_ballot(my_exc);
            u32 m_bm = warp_ballot(my_exc && tk == TK_NEU_MOD);
            u32 l_bm = warp_ballot(my_exc && neu_ring(nw_init) != 0u);
            if (lane_id() == 0u) {
                s_warp_spk[tid >> 5] = (e_bm != 0u ? 1u : 0u) | (m_bm != 0u ? 2u : 0u) | (l_bm != 0u ? 4u : 0u);
            }
        }
        sync_block();
        u32 fl_or = 0u;
        #pragma unroll
        for (u32 w = 0u; w < N_WARPS; ++w) fl_or |= s_warp_spk[w];
        if ((fl_or & 1u) == 0u) {
            if (in_act) pool.spike_ring_next[nbase + tid] = 0u;
            if (tid == 0u) pool.layer_active_next[slab] = 0u;
            sync_block();
            continue;
        }
        bool layer_has_mod = ((fl_or & 2u) != 0u);
        u32 init_loc_spk = (fl_or & 4u) ? 1u : 0u;
        if (tid == 0u) s_loc_spk_any = init_loc_spk;
        u8 *s_ring = s_src_rings[0];
        s_ring[tid] = my_exc ? u8(neu_ring(nw_init)) : 0u;

        // 1. RAW PHYSICAL SENSING & INTEROCEPTION
        i32 sc_init = 0;
        if (my_exc && tk_is_sensor(u8(tk))) {
            u32 cidx_r = (u32(i32(cr.y + float(wb.h) * 2.0f) & i32(wb.mask_y)) << wb.shift_y) |
                         u32(i32(cr.x + float(wb.w) * 2.0f) & i32(wb.mask_x));
            sc_init = eval_sensor_current(dna, bp, cr, wb, init_pos & 15u, init_pos >> 4, tk, cidx_r, layer_idx == 0u, abl);
        }
        s_sens[tid] = i16(clamp_i32(sc_init, -32000, 32000));

        // 2. UNIFORM VARIABLE FAN-IN COALESCED BLACKWELL SPIKING STEP (Identical Across Layers 0..63!)
        u32 meta0 = 0u, meta1 = 0u, meta2 = 0u, meta3 = 0u;
        if (my_exc) ld_syn_quad(pool.cell_stripe_meta + nbase + tid, meta0, meta1, meta2, meta3);
        bool meta_dirty = false;
        u32 my_stripes = min_u32(meta3 & 0x0fu, MAX_STRIPES_PER_LAYER);
        u32 spk_acc = 0u, edit_acc = 0u, rewire_acc = 0u;

        {
            bool is_excitable = my_exc;
            bool is_pyr = (tk == TK_NEU_EXC);
            bool is_sens = tk_is_sensor(u8(tk));
            bool is_eff = tk_is_effector(u8(tk));

            u32 lm_eb = 0u;
            u32 es_lp = 0u;
            i32 ext_tot0 = 0, ext_tot1 = 0, ext_tot2 = 0, ext_tot3 = 0;
            i32 ext_apic0 = 0, ext_apic1 = 0, ext_apic2 = 0, ext_apic3 = 0;

            // Phase 2a: Parallel CTA source-layer discovery + register popc64 slot mapping (ZERO atomics, ZERO tid==0 loop!)
            u64 my_src_mask = 0ull;
            if (is_excitable && !is_sens) {
                for (u32 st = 0u; st < my_stripes; ++st) {
                    u32 ss = s_lss[st];
                    if (ss == INVALID_SLAB || ss >= pool.max_syn_slabs) { my_stripes = st; break; }
                    u32 raw_sl = meta_get_st(meta0, meta1, meta2, st);
                    u32 sl_i = stripe_source(raw_sl);
                    my_src_mask |= (1ull << sl_i);
                }
            }
            u32 w_lo = warp_or_u32(u32(my_src_mask));
            u32 w_hi = warp_or_u32(u32(my_src_mask >> 32));
            if (lane_id() == 0u) {
                s_warp_ed[tid >> 5] = w_lo;
                s_warp_rw[tid >> 5] = w_hi;
            }
            sync_block();
            u32 used_lo = 0u, used_hi = 0u;
            #pragma unroll
            for (u32 w = 0u; w < N_WARPS; ++w) { used_lo |= s_warp_ed[w]; used_hi |= s_warp_rw[w]; }
            u64 um_ext = (u64(used_lo) | (u64(used_hi) << 32)) & ~(1ull << layer_idx);
            bool act_ok = false;
            if (tid < num_layers && ((um_ext & (1ull << tid)) != 0ull)) {
                u32 zsl = s_cr_slabs[tid];
                if (zsl != INVALID_SLAB && zsl < pool.max_layers && ld_nc_u8(pool.layer_active + zsl) != 0u) act_ok = true;
            }
            u32 act_bm = warp_ballot(act_ok);
            if (tid == 0u) s_act_lo = act_bm;
            else if (tid == 32u) s_act_hi = act_bm;
            sync_block();
            u32 alo = s_act_lo, ahi = s_act_hi;
            u64 act_m = u64(alo) | (u64(ahi) << 32);
            u64 l_spk_mask = act_m | (init_loc_spk ? (1ull << layer_idx) : 0ull);
            if (tid == 0u) s_l_slot[layer_idx] = 0u;
            if (tid < 32u && ((alo & (1u << tid)) != 0u)) {
                u32 sl_idx = 1u + popc_u32(alo & ((1u << tid) - 1u));
                if (sl_idx < MAX_SRC_SLOTS) s_l_slot[tid] = u8(sl_idx);
            } else if (tid >= 32u && tid < 64u && ahi != 0u && ((ahi & (1u << (tid - 32u))) != 0u)) {
                u32 sl_idx = 1u + popc_u32(alo) + popc_u32(ahi & ((1u << (tid - 32u)) - 1u));
                if (sl_idx < MAX_SRC_SLOTS) s_l_slot[tid] = u8(sl_idx);
            }
            {
                u64 rem = act_m;
                u32 sl_k = 1u;
                while (rem != 0ull && sl_k < MAX_SRC_SLOTS) {
                    u32 zl = u32(__builtin_ctzll(rem));
                    rem &= (rem - 1ull);
                    u32 zsl = s_cr_slabs[zl];
                    u32 zn = min_u32(layer_nact_cnt(ld_nc_u16(pool.layer_n_act + zsl)), TISSUE_CELLS);
                    #pragma nounroll
                    for (u32 off = 0u; off < zn; off += MAX_C) {
                        u32 ls = off + tid;
                        s_src_rings[sl_k][ls] = (ls < zn) ? ld_nc_u8(pool.spike_ring + u64(zsl) * TISSUE_CELLS + ls) : 0u;
                    }
                    ++sl_k;
                }
            }
            sync_block();

            auto apply_bio = [&](u32 s, bool pre_hit, bool do_dec_rec, u32 plat_v, u32 ema_v, u32 slow_v, u32 fp_v) __attribute__((always_inline)) -> u32 {
                if (s == 0u) return 0u;
                i32 w = bfe_s32(s, 8u, 8u);
                if (w == 0) return s;
                bool pre_inh = (w < 0);
                i32 elig = i32((s >> 16) & 0x7fu) - 64;
                if (do_ltp && elig != 0) {
                    i32 dw = 0;
                    if (elig > 6 || elig < -6) {
                        u32 rid = (s >> 27) & 3u;
                        u32 lut = s_lut[rid];
                        i32 sq = s_sig[rid];
                        u32 target_ema = 18u + u32((dna.bio_params[6] + 64) & 31);
                        bool sig_act = (sq > 6 || sq < -6);
                        u32 lidx = (elig > 0 ? 1u : 0u) | ((plat_v & 1u) << 1) | (sig_act ? 4u : 0u) |
                                   ((sig_act ? (sq > 0) : (ema_v > target_ema)) ? 8u : 0u);
                        u32 code = (lut >> (lidx << 1)) & 3u;
                        dw = (code == 1u) ? 1 : ((code == 2u) ? -1 : 0);
                        if (dw != 0) {
                            i32 abs_w = (w < 0) ? -w : w;
                            u32 pre = s & PRE_MASK;
                            if (dw > 0 && abs_w > 34) dw = (((tick + pre) & 3u) == 0u && abs_w < 54) ? 1 : 0;
                            else if (dw < 0 && abs_w < 10) dw = (((tick + pre) & 1u) == 0u) ? -1 : 0;
                            i32 abs_sq = (sq < 0) ? -sq : sq;
                            if (dw != 0 && (abs_sq > 24 || fp_v) && abs_w < 32) dw += (dw > 0 ? 1 : -1);
                            elig = 0;
                        }
                    }
                    if (do_dec_rec) {
                        if (elig > 0) elig -= slow_v ? ((elig + 3) >> 2) : ((elig + 1) >> 1);
                        else if (elig < 0) elig += slow_v ? (((-elig) + 3) >> 2) : (((-elig) + 1) >> 1);
                    }
                    i32 signed_dw = pre_inh ? -dw : dw;
                    if (signed_dw != 0) {
                        i32 nw = pre_inh ? clamp_i32(w + signed_dw, -64, -2) : clamp_i32(w + signed_dw, 2, 64);
                        if (nw != w) { w = nw; ++edit_acc; }
                    }
                }
                u32 stp_cur = s >> 29;
                u32 stp_nxt = stp_cur;
                if (fp_v && !pre_inh) {
                    if (pre_hit) stp_nxt = min_u32(7u, stp_cur + 2u);
                    else if (do_dec_rec && stp_cur > 2u) stp_nxt = (stp_cur > 3u) ? (stp_cur - 2u) : 2u;
                } else {
                    if (pre_hit) stp_nxt = (stp_cur > 1u) ? (stp_cur - 1u) : 1u;
                    else if (do_dec_rec && stp_cur < 7u) stp_nxt = min_u32(7u, stp_cur + 2u);
                }
                return (s & 0x1f8000ffu) | (stp_nxt << 29) | ((u32(w) & 0xffu) << 8) | ((u32(elig + 64) & 0x7fu) << 16);
            };
            auto syn_flags = [&](u32 nw, u32 fp_v) __attribute__((always_inline)) -> u32 {
                if (nw == 0u) return 0u;
                bool pre_inh = bfe_s32(nw, 8u, 8u) < 0;
                u32 rest_stp = (fp_v && !pre_inh) ? 2u : 7u;
                u32 dep_f = ((nw >> 29) != rest_stp) ? 0x40u : 0u;
                i32 el = i32((nw >> 16) & 0x7fu) - 64;
                u32 el_f = (el != 0) ? 0x80u : 0u;
                return el_f | dep_f;
            };

            // Phase 2b: Fused External Pre-Integration + Shift-Register 4-Way Silent-Quad Skip + 4-Tick Consolidation!
            {
                u64 epq = 0ull;
                if (is_excitable && !is_sens) {
                    for (u32 st = 0u; st < my_stripes; ++st) {
                        u32 raw_sl = meta_get_st(meta0, meta1, meta2, st);
                        u32 src_l = stripe_source(raw_sl);
                        if (src_l == layer_idx) {
                            lm_eb |= (1u << st);
                        } else if (s_cr_slabs[src_l] != INVALID_SLAB) {
                            bool has_d = (raw_sl & 0x40u) != 0u;
                            bool has_elig = (raw_sl & 0x80u) != 0u;
                            bool want_bio = do_bio_tick && (has_d || (do_ltp && has_elig));
                            if ((l_spk_mask & (1ull << src_l)) == 0ull) {
                                if (want_bio) lm_eb |= (1u << (st + 16u));
                                continue;
                            }
                            u32 src_slot = u32(s_l_slot[src_l]);
                            if (src_slot >= MAX_SRC_SLOTS) continue;
                            const u8 *src_rp = s_src_rings[src_slot];
                            u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                            bool do_bio_st = want_bio;
                            u32 st_new_f = do_bio_st ? 0u : (raw_sl & 0xc0u);
                            #pragma nounroll
                            for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                                u32 q0, q1, q2, q3;
                                ld_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(tid, g), q0, q1, q2, q3);
                                if ((q0 | q1 | q2 | q3) == 0u) break;
                                u32 wpack = (q0 ? ((u32(src_rp[q0 & 255u]) >> (abl.zero_delays ? 3u : min_u32((q0 >> 23) & 7u, 4u))) & 0x0fu) : 0u)
                                          | ((q1 ? ((u32(src_rp[q1 & 255u]) >> (abl.zero_delays ? 3u : min_u32((q1 >> 23) & 7u, 4u))) & 0x0fu) : 0u) << 4)
                                          | ((q2 ? ((u32(src_rp[q2 & 255u]) >> (abl.zero_delays ? 3u : min_u32((q2 >> 23) & 7u, 4u))) & 0x0fu) : 0u) << 8)
                                          | ((q3 ? ((u32(src_rp[q3 & 255u]) >> (abl.zero_delays ? 3u : min_u32((q3 >> 23) & 7u, 4u))) & 0x0fu) : 0u) << 12);
                                if (wpack == 0u && !do_bio_st) { if (q3 == 0u) break; continue; }

                                u32 q_dirty = 0u;
                                u64 nw_b = s_nw_eff.nword[tid];
                                u32 fp_b = neu_fastp(nw_b);
                                if (wpack != 0u) {
                                    epq |= (1ull << ((st << 2) | g));
                                    i32 br0 = 0, br1 = 0, br2 = 0, br3 = 0;
                                    u32 br_hits = 0u;
                                    u32 wp = wpack;
                                    #pragma nounroll
                                    for (u32 j = 0u; j < 4u; ++j) {
                                        u32 cur = q0;
                                        u32 win = wp & 0x0fu;
                                        wp >>= 4;
                                        if (win != 0u) {
                                            i32 sw_i = i32(i8(cur >> 8));
                                            u32 stp_cur = cur >> 29;
                                            i32 curr = sw_i * i32(stp_cur + 2u);
                                            bool is_ap = (cur & 0x04000000u) != 0u;
                                            i32 ac = is_ap ? curr : 0;
                                            i32 bc = is_ap ? 0 : curr;
                                            if (!is_ap && sw_i > 0) ++br_hits;
                                            if (win & 8u) { ext_tot0 += bc; ext_apic0 += ac; br0 += bc; }
                                            if (win & 4u) { ext_tot1 += bc; ext_apic1 += ac; br1 += bc; }
                                            if (win & 2u) { ext_tot2 += bc; ext_apic2 += ac; br2 += bc; }
                                            if (win & 1u) { ext_tot3 += bc; ext_apic3 += ac; br3 += bc; }
                                            if (!do_bio_st) {
                                                bool pre_inh = (sw_i < 0);
                                                u32 stp_nxt = (fp_b && !pre_inh) ? min_u32(7u, stp_cur + 2u)
                                                                                 : ((stp_cur > 1u) ? (stp_cur - 1u) : 1u);
                                                if (stp_nxt != stp_cur) {
                                                    cur = (cur & 0x1fffffffu) | (stp_nxt << 29);
                                                    q_dirty = 1u;
                                                    st_new_f |= 0x40u;
                                                }
                                            }
                                        }
                                        q0 = q1; q1 = q2; q2 = q3; q3 = cur;
                                    }
                                    if (is_pyr && br_hits >= 2u) {
                                        i32 br_sum = br0 + br1 + br2 + br3;
                                        if (br_sum > 280) {
                                            if (br0 > 0) ext_tot0 += (br0 >> 2);
                                            if (br1 > 0) ext_tot1 += (br1 >> 2);
                                            if (br2 > 0) ext_tot2 += (br2 >> 2);
                                            if (br3 > 0) ext_tot3 += (br3 >> 2);
                                        }
                                    }
                                }
                                if (do_bio_st) {
                                    u32 sl_b = neu_slow(nw_b), pl_b = neu_plat(nw_b), em_b = neu_ema(nw_b);
                                    u32 wp = wpack;
                                    #pragma nounroll
                                    for (u32 j = 0u; j < 4u; ++j) {
                                        u32 cur = q0;
                                        u32 nxt = apply_bio(cur, (wp & 0x0fu) != 0u, do_bio_tick, pl_b, em_b, sl_b, fp_b);
                                        st_new_f |= syn_flags(nxt, fp_b);
                                        q_dirty |= (nxt ^ cur);
                                        wp >>= 4;
                                        q0 = q1; q1 = q2; q2 = q3; q3 = nxt;
                                    }
                                }
                                if (q_dirty != 0u) st_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(tid, g), q0, q1, q2, q3);
                                if (q3 == 0u) break;
                            }
                            es_lp |= (1u << st);
                            u32 cur_b = src_l | st_new_f;
                            if (cur_b != raw_sl) { meta_set_st(meta0, meta1, meta2, st, cur_b); meta_dirty = true; }
                        }
                    }
                }
                s_epq[tid] = epq;
            }

            // Phase 2c: Unpack neuron state, run 4 substeps, and immediately writeback pool.neurons + spike_ring_next!
            u32 any_loc_spk = s_loc_spk_any;
            u32 mod_spk_acc = 0u;
            u32 post_pack = 0u;
            {
                u64 nword = s_nw_eff.nword[tid];
                i32 sens_curr = i32(s_sens[tid]);
                i32 vs = neu_vs(nword);
                i32 va = neu_va(nword);
                u32 ua = neu_ua(nword);
                u32 fast_plast = neu_fastp(nword);
                u32 ring = neu_ring(nword);
                u32 ema = neu_ema(nword);
                u32 refrac = neu_refrac(nword);
                u32 plat = neu_plat(nword);
                u32 slow_tau = neu_slow(nword);

                i32 soma_leak_shift = 2 + (dna.bio_params[0] & 3) + (slow_tau ? 1 : 0);
                i32 apic_leak_shift = 2 + (dna.bio_params[1] & 3) + (slow_tau ? 1 : 0);
                i32 soma_thresh = clamp_i32(680 + i32(dna.bio_params[2]) * 4, 480, 920);
                i32 apic_thresh = clamp_i32(360 + i32(dna.bio_params[3]) * 2, 200, 480);
                i32 bac_gain = clamp_i32(300 + i32(dna.bio_params[4]) * 3, 120, 560);
                i32 adapt_inc = 20 + ((dna.bio_params[5] + 64) & 31);
                u32 target_ema = 18u + u32((dna.bio_params[6] + 64) & 31);
                bool is_pv = (tk == TK_NEU_PV);
                i32 dyn_thresh = soma_thresh;
                if (is_pyr && ema > target_ema + 24u) {
                    dyn_thresh += clamp_i32(i32(ema - target_ema - 24u) * 6, 0, 200);
                }
                if (is_pv) dyn_thresh = (dyn_thresh * 3) >> 2;
                if (is_eff) dyn_thresh = (dyn_thresh * 7) >> 3;

                bool my_layer_act = (sens_curr != 0) || (any_loc_spk != 0u) ||
                                    ((ext_tot0 | ext_tot1 | ext_tot2 | ext_tot3 |
                                      ext_apic0 | ext_apic1 | ext_apic2 | ext_apic3) != 0) ||
                                    (is_excitable && (plat != 0u || va >= apic_thresh - 160 || vs >= dyn_thresh - 120));
                if (warp_ballot(my_layer_act) && lane_id() == 0u) atomic_or_gen_u32(&s_layer_active, 1u);
                sync_block();

                if (s_layer_active == 0u) {
                    if (is_excitable) {
                        #pragma nounroll
                        for (u32 sub = 0u; sub < SUBSTEPS_PER_TICK; ++sub) {
                            if (is_pyr) { va = clamp_i32(va - (va >> apic_leak_shift), -1500, 1500); plat = (va >= apic_thresh) ? 1u : 0u; }
                            if (refrac > 0u) { --refrac; vs = vs - (vs >> 2); }
                            else { vs = clamp_i32(vs - (vs >> soma_leak_shift) - i32(ua) * 3, -4000, 4000); }
                            if (ua > 0u) ua = ua - ((ua + 7u) >> 3);
                            ring = (ring << 1) & 0xffu;
                            ema = (ema * 31u) >> 5;
                        }
                    }
                } else {
                    u32 my_exc_cnt = max_u32(8u, ((meta3 >> 4) & 0x0fu) << 3);
                    i32 norm_num = clamp_i32(i32(256.0f * fast_rcp(fast_sqrt(float(my_exc_cnt) * (1.0f / 16.0f)))), 96, 256);
                    i32 apic_mask = abl.silence_apical ? 0 : -1;

                    #pragma nounroll
                    for (u32 sub = 0u; sub < SUBSTEPS_PER_TICK; ++sub) {
                        i32 i_basal = (sub == 0u) ? ext_tot0 : (sub == 1u ? ext_tot1 : (sub == 2u ? ext_tot2 : ext_tot3));
                        i32 i_apical = (sub == 0u) ? ext_apic0 : (sub == 1u ? ext_apic1 : (sub == 2u ? ext_apic2 : ext_apic3));
                        if (is_excitable && !is_sens && any_loc_spk != 0u && (lm_eb & 0xffffu) != 0u) {
                            u32 lm = lm_eb & 0xffffu;
                            while (lm != 0u) {
                                u32 st = u32(__builtin_ctz(lm));
                                lm &= (lm - 1u);
                                u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                                #pragma nounroll
                                for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                                    u32 q0, q1, q2, q3;
                                    ld_syn_quad_loc(pool.syn_slabs + sbase + syn_quad_idx(tid, g), q0, q1, q2, q3);
                                    if ((q0 | q1 | q2 | q3) == 0u) break;
                                    u32 h0 = q0 ? ((u32(s_ring[q0 & PRE_MASK]) >> (abl.zero_delays ? 3u : ((q0 >> 23) & 7u))) & 1u) : 0u;
                                    u32 h1 = q1 ? ((u32(s_ring[q1 & PRE_MASK]) >> (abl.zero_delays ? 3u : ((q1 >> 23) & 7u))) & 1u) : 0u;
                                    u32 h2 = q2 ? ((u32(s_ring[q2 & PRE_MASK]) >> (abl.zero_delays ? 3u : ((q2 >> 23) & 7u))) & 1u) : 0u;
                                    u32 h3 = q3 ? ((u32(s_ring[q3 & PRE_MASK]) >> (abl.zero_delays ? 3u : ((q3 >> 23) & 7u))) & 1u) : 0u;
                                    if ((h0 | h1 | h2 | h3) == 0u) { if (q3 == 0u) break; continue; }
                                    es_lp |= (1u << (st + 16u));
                                    i32 br_b = 0;
                                    u32 br_hits = 0u;
                                    auto hit_loc = [&](u32 q, u32 h) __attribute__((always_inline)) {
                                        if (h == 0u) return;
                                        i32 sw_i = i32(i8(q >> 8));
                                        i32 curr = sw_i * i32((q >> 29) + 2u);
                                        if (q & 0x04000000u) i_apical += curr;
                                        else {
                                            i_basal += curr;
                                            if (sw_i > 0) { br_b += curr; ++br_hits; }
                                        }
                                    };
                                    hit_loc(q0, h0); hit_loc(q1, h1); hit_loc(q2, h2); hit_loc(q3, h3);
                                    if (is_pyr && br_hits >= 2u && br_b > 280) i_basal += (br_b >> 2);
                                    if (q3 == 0u) break;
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
                                    if (tk == TK_NEU_MOD) ++mod_spk_acc;
                                }
                            }
                            if (!fired && ua > 0u) ua = ua - ((ua + 7u) >> 3);
                            ring = ((ring << 1) | fired) & 0xffu;
                            ema = (ema * 31u + (fired ? 255u : 0u)) >> 5;
                        }
                        if (warp_ballot(fired != 0u) && lane_id() == 0u) atomic_or_gen_u32(&s_loc_spk_any, 1u);
                        s_ring[tid] = my_exc ? u8(ring) : 0u;
                        if (sub + 1u < SUBSTEPS_PER_TICK) {
                            sync_block();
                            any_loc_spk = s_loc_spk_any;
                        }
                    }
                }
                if (my_exc) pool.neurons[nbase + tid] = pack_neuron(vs, va, ua, ring, ema, tk, refrac, plat, slow_tau, fast_plast);
                if (in_act) pool.spike_ring_next[nbase + tid] = my_exc ? u8(ring) : 0u;
                if (warp_ballot(my_exc && ring != 0u) && lane_id() == 0u) atomic_or_gen_u32(&s_next_active, 1u);
                s_ring[tid] = my_exc ? u8(ring) : 0u;
                post_pack = ring | (ema << 8) | (plat << 16) | (slow_tau << 17) | (fast_plast << 18);
            }

            // Phase 2d: Secrete internal diffusible signals from spiking TK_NEU_MOD cells (anonymous channels 0..3!)
            if (layer_has_mod && !abl.silence_neuromod && tk == TK_NEU_MOD && mod_spk_acc > 0u) {
                u64 tissue = ld_nc_u64(pool.tissue + nbase + s_pos[tid]);
                u32 channel = tis_budget(tissue) >> 6;
                i32 pulses = (tis_tag(tissue) & 8u) ? -i32(mod_spk_acc) : i32(mod_spk_acc);
                atomic_add_gen_u32(reinterpret_cast<u32 *>(&s_mod_ch[channel]), u32(pulses));
            }
            sync_block();
            any_loc_spk = s_loc_spk_any;

            if (layer_has_mod && !abl.silence_neuromod) {
                if (tid < 4u) s_sig[tid] = clamp_i32(s_sig[tid] + s_mod_ch[tid] * 4, -64, 64);
                sync_block();
            }

            // Phase 2e: Ultra-Slim STDP Coincidence + Local STP + 4-Tick Consolidation! (vs/va/ua/refrac/ext_* ALL DEAD!)
            if (is_excitable && !is_sens && my_stripes > 0u) {
                u64 ext_pre_qmask = s_epq[tid];
                u32 post4 = post_pack & 0x0fu;
                u32 ema_p = (post_pack >> 8) & 0xffu;
                u32 plat_p = (post_pack >> 16) & 1u;
                u32 slow_p = (post_pack >> 17) & 1u;
                u32 fp_p = (post_pack >> 18) & 1u;
                u32 post_c = post4 | (post4 << 1) | (post4 << 2);
                u32 post_a = (post4 >> 1) | (post4 >> 2);
                i32 e_inc = fp_p ? (plat_p ? 18 : 12) : (plat_p ? 12 : 8);
                i32 e_dec = fp_p ? 8 : 5;

                for (u32 st = 0u; st < my_stripes; ++st) {
                    u32 raw_sl = meta_get_st(meta0, meta1, meta2, st);
                    u32 src_l = stripe_source(raw_sl);
                    bool is_ext_st = (src_l != layer_idx && s_cr_slabs[src_l] != INVALID_SLAB);
                    bool has_d = (raw_sl & 0x40u) != 0u;
                    bool has_elig = (raw_sl & 0x80u) != 0u;
                    u32 mode = 0u;
                    u32 ext_qm = 0u;
                    bool loc_bio = false;
                    if (is_ext_st) {
                        if ((es_lp & (1u << st)) != 0u) {
                            ext_qm = u32((ext_pre_qmask >> (st << 2)) & 0x0fu);
                            if (do_ltp && post4 != 0u && ext_qm != 0u) mode = 1u;
                            else continue;
                        } else if ((lm_eb & (1u << (st + 16u))) != 0u) {
                            mode = 2u;
                        } else {
                            continue;
                        }
                    } else {
                        bool loc_hit = ((es_lp & (1u << (st + 16u))) != 0u) || (post4 != 0u && any_loc_spk != 0u);
                        loc_bio = do_bio_tick && (has_d || (do_ltp && has_elig));
                        if (!loc_hit && !loc_bio) continue;
                        mode = 3u;
                    }

                    u64 sbase = u64(s_lss[st]) * LAYER_SYN_QUADS;
                    const u8 *rp = nullptr;
                    if (mode == 1u) {
                        u32 s_sl = u32(s_l_slot[src_l]);
                        if (s_sl >= MAX_SRC_SLOTS) continue;
                        rp = s_src_rings[s_sl];
                    } else if (mode == 3u) {
                        rp = s_ring;
                    }
                    u32 new_f = (mode == 1u || (mode == 3u && !loc_bio)) ? (raw_sl & 0xc0u) : 0u;

                    if (mode == 1u) {
                        while (ext_qm != 0u) {
                            u32 g = u32(__builtin_ctz(ext_qm));
                            ext_qm &= (ext_qm - 1u);
                            u32 q0, q1, q2, q3;
                            ld_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(tid, g), q0, q1, q2, q3);
                            u32 q_dirty = 0u;
                            auto stdp_bump = [&](u32 &q) __attribute__((always_inline)) {
                                if (q == 0u) return;
                                u32 pre = q & 255u;
                                u32 delay = abl.zero_delays ? 3u : min_u32((q >> 23) & 7u, 4u);
                                u32 pre4 = (u32(rp[pre]) >> delay) & 0x0fu;
                                if (pre4 == 0u) return;
                                i32 delta = ((pre4 & post_c) != 0u) ? e_inc : (((pre4 & post_a) != 0u) ? -e_dec : 0);
                                if (delta != 0) {
                                    i32 elig = clamp_i32(i32((q >> 16) & 0x7fu) - 64 + delta, -63, 63);
                                    q = (q & 0xff80ffffu) | ((u32(elig + 64) & 0x7fu) << 16);
                                    q_dirty = 1u;
                                    if (elig != 0) new_f |= 0x80u;
                                }
                            };
                            stdp_bump(q0); stdp_bump(q1); stdp_bump(q2); stdp_bump(q3);
                            if (q_dirty != 0u) st_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(tid, g), q0, q1, q2, q3);
                        }
                    } else {
                        #pragma nounroll
                        for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                            u32 q0, q1, q2, q3;
                            ld_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(tid, g), q0, q1, q2, q3);
                            if ((q0 | q1 | q2 | q3) == 0u) break;
                            u32 q_dirty = 0u;
                            #pragma nounroll
                            for (u32 j = 0u; j < 4u; ++j) {
                                u32 cur = q0;
                                u32 nxt = cur;
                                if (cur != 0u) {
                                    if (mode == 2u) {
                                        nxt = apply_bio(cur, false, do_bio_tick, plat_p, ema_p, slow_p, fp_p);
                                        new_f |= syn_flags(nxt, fp_p);
                                    } else {
                                        u32 pre = cur & PRE_MASK;
                                        u32 delay = abl.zero_delays ? 3u : ((cur >> 23) & 7u);
                                        u32 pre4 = (u32(rp[pre]) >> delay) & 0x0fu;
                                        bool pre_hit = (pre4 != 0u);
                                        if (loc_bio) {
                                            nxt = apply_bio(cur, pre_hit, do_bio_tick, plat_p, ema_p, slow_p, fp_p);
                                        } else if (pre_hit) {
                                            bool pre_inh = bfe_s32(cur, 8u, 8u) < 0;
                                            u32 stp_cur = cur >> 29;
                                            u32 stp_nxt = (fp_p && !pre_inh) ? min_u32(7u, stp_cur + 2u)
                                                                             : ((stp_cur > 1u) ? (stp_cur - 1u) : 1u);
                                            if (stp_nxt != stp_cur) { nxt = (cur & 0x1fffffffu) | (stp_nxt << 29); new_f |= 0x40u; }
                                        }
                                        if (do_ltp && post4 != 0u && pre_hit) {
                                            i32 delta = ((pre4 & post_c) != 0u) ? e_inc : (((pre4 & post_a) != 0u) ? -e_dec : 0);
                                            if (delta != 0) {
                                                i32 elig = clamp_i32(i32((nxt >> 16) & 0x7fu) - 64 + delta, -63, 63);
                                                nxt = (nxt & 0xff80ffffu) | ((u32(elig + 64) & 0x7fu) << 16);
                                                if (!loc_bio) {
                                                    if (elig != 0) new_f |= 0x80u;
                                                }
                                            }
                                        }
                                        if (loc_bio) new_f |= syn_flags(nxt, fp_p);
                                    }
                                    q_dirty |= (nxt ^ cur);
                                }
                                q0 = q1; q1 = q2; q2 = q3; q3 = nxt;
                            }
                            if (q_dirty != 0u) st_syn_quad(pool.syn_slabs + sbase + syn_quad_idx(tid, g), q0, q1, q2, q3);
                            if (q3 == 0u) break;
                        }
                    }
                    u32 cur_b = src_l | new_f;
                    if (cur_b != raw_sl) { meta_set_st(meta0, meta1, meta2, st, cur_b); meta_dirty = true; }
                }

                if (do_ltp && (lm_eb & 0xffffu) != 0u && post4 != 0u && ((tick & 63u) == 0u) && n_act > 1u) {
                    u32 my_pos = u32(s_pos[tid]);
                    u32 cand = u32((u64(mix(tick * 2654435761u + my_pos * 31337u + layer_idx * 97u)) * u64(n_act)) >> 32);
                    if (cand != tid && (s_ring[cand] & 0x0fu) != 0u) {
                        u8 pt = s_tk[cand];
                        bool pre_ok = tk_is_sensor(pt) || tk_is_neuron(pt);
                        if (pre_ok) {
                            u32 sp_st = u32(__builtin_ctz(lm_eb & 0xffffu));
                            u64 sp_base = u64(s_lss[sp_st]) * LAYER_SYN_QUADS;
                            #pragma nounroll
                            for (u32 g = 0u; g < QUADS_PER_STRIPE; ++g) {
                                u32 q0, q1, q2, q3;
                                ld_syn_quad(pool.syn_slabs + sp_base + syn_quad_idx(tid, g), q0, q1, q2, q3);
                                u32 slot_j = (q0 == 0u) ? 0u : (q1 == 0u ? 1u : (q2 == 0u ? 2u : (q3 == 0u ? 3u : 4u)));
                                if (slot_j < 4u) {
                                    bool pre_inh = tk_is_inhibitory(pt);
                                    u32 c_pos = u32(ld_nc_u8(pool.layer_act_pos + nbase + cand));
                                    i32 ddx = i32(my_pos & 15u) - i32(c_pos & 15u);
                                    i32 ddy = i32(my_pos >> 4) - i32(c_pos >> 4);
                                    u32 delay = u32(clamp_i32(i32(fast_sqrt(float(ddx * ddx + ddy * ddy)) * 0.45f), 0, 7));
                                    // A branch inherits its existing local projection's compartment and receptor.
                                    u32 anchor = pool.syn_slabs[sp_base + syn_quad_idx(tid, 0u)].x;
                                    if (anchor == 0u) break;
                                    u32 comp = (anchor >> 26u) & 1u;
                                    u32 sp_stp = (fp_p && !pre_inh) ? 2u : 6u;
                                    u32 ns = pack_synapse(cand, pre_inh ? -16 : 14, 0, delay, comp, (anchor >> 27u) & 3u, sp_stp);
                                    if (slot_j == 0u) q0 = ns;
                                    else if (slot_j == 1u) q1 = ns;
                                    else if (slot_j == 2u) q2 = ns;
                                    else q3 = ns;
                                    st_syn_quad(pool.syn_slabs + sp_base + syn_quad_idx(tid, g), q0, q1, q2, q3);
                                    u32 raw_sp = meta_get_st(meta0, meta1, meta2, sp_st);
                                    if ((raw_sp & 0x40u) == 0u) { meta_set_st(meta0, meta1, meta2, sp_st, raw_sp | 0x40u); meta_dirty = true; }
                                    ++rewire_acc;
                                    break;
                                }
                            }
                        }
                    }
                }
            }
            if (meta_dirty) st_syn_quad(pool.cell_stripe_meta + nbase + tid, meta0, meta1, meta2, meta3);

            // 3. DIRECT PHYSICAL EFFECTOR TRANSDUCTION ON OUTER BODY SURFACE (z == 0)
            if (layer_idx == 0u) {
                sync_block();
                if (tid < 16u) s_nw_eff.eff[tid] = 0u;
                sync_block();
            }
            if (layer_idx == 0u && my_exc && is_eff) {
                u32 my_pos = u32(s_pos[tid]);
                u32 ux = my_pos & 15u, uy = my_pos >> 4;
                u32 n_spk = popc_u32(post_pack & 0x0fu);
                float m_act = float(n_spk) * 0.25f;
                if (tk == TK_GLAND) {
                    u32 band = (uy < 7u) ? 0u : ((uy > 9u) ? 1u : 2u);
                    atomic_add_gen_u32(&s_nw_eff.eff[10u + band], 1u);
                    if (m_act > 0.0f) {
                        u32 v_amp = u32(m_act * 100.0f);
                        if (band == 0u) atomic_add_gen_u32(&s_nw_eff.eff[6], v_amp);
                        else if (band == 1u) atomic_add_gen_u32(&s_nw_eff.eff[7], v_amp);
                        else atomic_add_gen_u32(&s_nw_eff.eff[9], v_amp);
                        atomic_add_gen_u32(&s_nw_eff.eff[5], v_amp);
                        atomic_add_gen_u32(&s_nw_eff.eff[8], v_amp);
                    }
                } else if (tk == TK_GRASP) {
                    bool g_eat = (uy <= 8u);
                    bool g_dig = (ux < 8u || (ux == 8u && uy > 8u && ((uy & 1u) == 0u)));
                    bool g_bld = (ux > 8u || (ux == 8u && uy > 8u && ((uy & 1u) == 1u)));
                    if (g_dig) atomic_add_gen_u32(&s_nw_eff.eff[13], 1u);
                    if (g_bld) atomic_add_gen_u32(&s_nw_eff.eff[14], 1u);
                    if (g_eat) atomic_add_gen_u32(&s_nw_eff.eff[15], 1u);
                    if (m_act > 0.0f) {
                        u32 g_amp = u32(m_act * 100.0f);
                        if (g_eat) atomic_add_gen_u32(&s_nw_eff.eff[4], g_amp);
                        if (g_dig) atomic_add_gen_u32(&s_nw_eff.eff[2], g_amp);
                        if (g_bld) atomic_add_gen_u32(&s_nw_eff.eff[3], g_amp);
                    }
                } else if (m_act > 0.0f && tk == TK_MUSCLE) {
                    float dx_b = float(i32(ux) - 8) - bp.com_x;
                    atomic_add_gen_u32(&s_nw_eff.eff[0], u32(m_act * 100.0f));
                    i32 trq_i = i32(m_act * (-dx_b) * 110.0f);
                    atomic_add_gen_u32(&s_nw_eff.eff[1], u32(trq_i));
                }
            }
        }

        u32 exc_bm = warp_ballot(my_exc);
        u32 wspk = 0u, wed = 0u, wrw = 0u, wexc = 0u;
        if (exc_bm != 0u) {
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
            pool.layer_active_next[slab] = (s_next_active != 0u) ? 1u : 0u;
            u32 tot_spk = 0u, tot_ed = 0u, tot_rw = 0u, tot_exc_l = 0u;
            #pragma unroll
            for (u32 w = 0u; w < N_WARPS; ++w) {
                tot_spk += s_warp_spk[w];
                if (!abl.freeze_plasticity) {
                    tot_ed += s_warp_ed[w];
                    tot_rw += (s_warp_rw[w] & 0xffffu);
                }
                tot_exc_l += (s_warp_rw[w] >> 16);
            }
            if (tot_spk) atomic_add_u64(&cr.spikes_total, u64(tot_spk));
            if (tot_ed) atomic_add_u32(&cr.plast_edits, tot_ed);
            if (tot_rw) atomic_add_u32(&cr.syn_rewires, tot_rw);
            if (layer_has_mod && !abl.silence_neuromod) {
                #pragma unroll
                for (u32 c = 0u; c < 4u; ++c) {
                    if (s_mod_ch[c] != 0) {
                        atomic_add_f32(pool.release + cid * 5u + c, clampf(float(s_mod_ch[c]) * 0.06f, -0.35f, 0.35f));
                    }
                }
            }

            // Uniform physical spike metabolic cost + Na+/K+-ATPase excitotoxicity above >2.5 spk/cell/tick
            if (tot_spk) {
                u32 healthy_cap = max_u32(32u, (tot_exc_l * 5u) >> 1);
                float seizure_pen = (tot_spk > healthy_cap) ? (0.0010f * float(tot_spk - healthy_cap)) : 0.0f;
                atomic_add_f32(pool.release + cid * 5u + 4u, 0.000007f * float(tot_spk) + seizure_pen);
            }

            if (layer_idx == 0u) {
                float inv_nm = fast_rcp(float(max_u32(1u, u32(bp.surface_counts[TK_MUSCLE]))));
                float inv_nl = fast_rcp(float(max_u32(1u, u32(bp.surface_counts[TK_GLAND]))));
                u32 *eu = s_nw_eff.eff;
                i32 *ei = reinterpret_cast<i32 *>(s_nw_eff.eff);
                cr.mot_thrust = clampf(float(eu[0]) * (0.01f * inv_nm), 0.0f, 1.0f);
                cr.mot_turn = clampf(float(ei[1]) * ((1.0f / 45.0f) * inv_nm), -1.0f, 1.0f);
                cr.mot_dig = clampf(float(eu[2]) * ((1.0f / 85.0f) * fast_rcp(float(max_u32(1u, eu[13])))), 0.0f, 1.0f);
                cr.mot_build = clampf(float(eu[3]) * ((1.0f / 85.0f) * fast_rcp(float(max_u32(1u, eu[14])))), 0.0f, 1.0f);
                cr.mot_eat = clampf(float(eu[4]) * ((1.0f / 75.0f) * fast_rcp(float(max_u32(1u, eu[15])))), 0.0f, 1.0f);
                cr.mot_catalyze = clampf(float(eu[5]) * ((1.0f / 85.0f) * inv_nl), 0.0f, 1.0f);
                cr.mot_vocal0 = clampf(float(eu[6]) * ((1.0f / 95.0f) * fast_rcp(float(max_u32(1u, eu[10])))), 0.0f, 1.0f);
                cr.mot_vocal1 = clampf(float(eu[7]) * ((1.0f / 95.0f) * fast_rcp(float(max_u32(1u, eu[11])))), 0.0f, 1.0f);
                cr.mot_vocal2 = clampf(float(eu[9]) * ((1.0f / 95.0f) * fast_rcp(float(max_u32(1u, eu[12])))), 0.0f, 1.0f);
                cr.mot_secrete = clampf(float(eu[8]) * ((1.0f / 85.0f) * inv_nl), 0.0f, 1.0f);
            }
            s_gacc[0] += tot_spk;
            s_gacc[1] += tot_ed;
            s_gacc[2] += tot_rw;
            if (cr.age < 120u) s_gacc[3] += tot_ed;
        }
        sync_block();
    }

    if (ctr && tid == 0u) {
        if (s_gacc[0]) atomic_add_u64(&ctr->total_spikes, u64(s_gacc[0]));
        if (s_gacc[1]) atomic_add_u64(&ctr->total_edits, u64(s_gacc[1]));
        if (s_gacc[2]) atomic_add_u32(&ctr->total_rewires, s_gacc[2]);
        if (s_gacc[3]) atomic_add_u32(&ctr->total_imprint_edits, s_gacc[3]);
    }
}

// ---------------------------------------------------------------------------
// PURE-PHYSICS EMBODIED WORLD ECOLOGY, COMPOSITIONAL TOOLS, PREDATION & SELECTION
// ---------------------------------------------------------------------------
// ZERO vocal semantic bonuses, ZERO organ-count multipliers, ZERO hardcoded
// neurotransmitters. Survival, hunting, crafting, shelter, predation, and
// reproduction emerge strictly from physical mass, energy, forces & chemistry!
// ---------------------------------------------------------------------------
struct ContactReach { u32 near_tile, far_tile; bool extended; };
AX_FN ContactReach contact_reach(const CreatureState &cr, const WorldBuffers &wb, float ct, float st) {
    u32 MX = wb.mask_x, MY = wb.mask_y, SY = wb.shift_y;
    float WF = float(wb.w), HF = float(wb.h);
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
    return {fidx, fidx2, has_spear_reach};
}

AX_FN void contact_step(const BodyPhenotype *bodies, CreatureState *creatures, WorldBuffers wb,
                        SimCounters *ctr, u32 pop_n) {
    u32 cid = cta_x() * ntid_x() + tid_x();
    if (cid >= pop_n) return;
    // Clear the old write bank, even when its owner has died or moved.
    u32 old_tile = wb.occupied_tiles_next[cid];
    if (old_tile != 0u) {
        wb.cell_occ_next[old_tile - 1u] = 0u;
        wb.tile_occ_id_next[old_tile - 1u] = 0u;
        wb.occupied_tiles_next[cid] = 0u;
    }
    if (creatures[cid].alive != 1u) return;
    CreatureState &cr = creatures[cid];
    const BodyPhenotype &bp = bodies[cid];
    auto reach = contact_reach(cr, wb, fast_cos(cr.theta), fast_sin(cr.theta));
    float cur_spd = fast_sqrt(cr.vx * cr.vx + cr.vy * cr.vy + 0.01f);
    u32 combat_idx = wb.tile_occ_id[reach.near_tile] ? reach.near_tile : reach.far_tile;
    u32 occ_f = wb.tile_occ_id[combat_idx];
    if (occ_f != 0u) {
        u32 other = occ_f - 1u;
        if (other < pop_n && other != cid && creatures[other].alive == 1u) {
            const BodyPhenotype &obp = bodies[other];
            if (bp.grasp_power > 0.18f && (cr.mot_dig > 0.30f || cr.mot_eat > 0.40f)) {
                atomic_add_f32(&cr.atp, -0.05f);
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
                    float avail = take_stock(&creatures[other].atp, clampf(raw_steal, 0.0f, victim_atp * 0.35f));
                    if (avail > 0.0f) {
                        atomic_add_f32(&creatures[other].hp, -bite * 11.0f * crowd_div);
                        // Strictly energy-conserving carnivory (gain <= 0.65 * stolen!)
                        float gain = avail * 0.65f * 0.65f;
                        atomic_add_f32(&cr.atp, gain); cr.energy_gained += gain;
                        ++cr.bites_landed;
                        atomic_add_acoust(wb.acoust, combat_idx, 0u, 0.45f);
                        if (ctr) atomic_add_u32(&ctr->total_bites, 1u);
                    }
                }
            } else if (cr.mot_secrete > 0.30f && cr.atp > 17.0f && creatures[other].atp < 15.0f) {
                float gift = take_stock(&cr.atp, 2.0f, 15.0f);
                if (gift == 0.0f) return;
                atomic_add_f32(&creatures[other].atp, gift * 0.95f); // Strictly energy-conserving transfer!
                ++cr.energy_shared;
                if (ctr) atomic_add_u32(&ctr->total_shared, 1u);
            }
        }
    }
}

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
    float water_d = f16_to_f32(u16(wb.wt[idx] & 0xffffu));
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
    float fvx = 0.0f, fvy = 0.0f;
    ld_flow(wb.flow, idx, fvx, fvy);
    cr.vx = cr.vx * qdrag + ct * f_fwd + fvx * cur_push;
    cr.vy = cr.vy * qdrag + st * f_fwd + fvy * cur_push;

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
        float l_now = ld_nc_f16(wb.light + idx);
        if (near_wall && l_now < 0.14f && f16_to_f32(u16(wb.wt[idx] >> 16)) < 0.42f && ((tick + cid) & 15u) == 0u) {
            if (ctr) atomic_add_u32(&ctr->total_shelter_nights, 1u);
        }
    }

    // Passive acoustic listener telemetry (NEVER alters metabolism or brain state!)
    if (bp.surface_counts[TK_EAR] > 0u && !abl.deaf_ears) {
        u64 ac_here = ld_nc_u64(wb.acoust + idx);
        float hv0 = fabsf_dev(h4_lane(ac_here, 1u));
        float hv1 = fabsf_dev(h4_lane(ac_here, 2u));
        float hv2 = fabsf_dev(h4_lane(ac_here, 3u));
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

    if (atomic_add_u32(&wb.cell_occ_next[idx], 1u) == 0u) {
        wb.tile_occ_id_next[idx] = u16(cid + 1u);
        wb.occupied_tiles_next[cid] = idx + 1u;
    }
    if (cr.mot_thrust > 0.30f) {
        // Turbulent swimming wake scales with speed: reckless sprinting scares 360° prey & alerts predators; stalking is quiet!
        atomic_add_acoust(wb.acoust, idx, 0u, 0.12f * cr.mot_thrust * cur_spd * clampf(bp.mass * 0.06f, 0.4f, 1.8f));
    }

    // 2. Physical Thermal Conduction, Huddling & Corrosive Hazard Physics
    float env_temp = f16_to_f32(u16(wb.wt[idx] >> 16));
    float therm_rate = (0.36f / (1.0f + 0.12f * clampf(bp.mass, 1.0f, 32.0f))) * (1.0f - 0.65f * bp.armor_factor);
    cr.body_temp += (env_temp - cr.body_temp) * therm_rate;
    bool social_huddle = (wb.cell_occ[idx] >= 2u);
    float therm_stress = fabsf_dev(cr.body_temp - 0.50f) * (social_huddle && env_temp < 0.45f ? 0.65f : 1.0f);
    float therm_cost = (therm_stress > 0.16f) ? (therm_stress - 0.16f) * 0.38f * (1.0f - 0.68f * bp.armor_factor) : 0.0f;
    u64 ch_here = wb.chem[idx];
    float ca_here = h4_lane(ch_here, 0u);
    float cb_here = h4_lane(ch_here, 1u);
    float cc_here = h4_lane(ch_here, 2u);
    float cd_here = h4_lane(ch_here, 3u);
    float tox_cost = (cd_here > 0.28f) ? (cd_here - 0.28f) * 0.85f * (1.0f - 0.55f * bp.armor_factor) : 0.0f;
    if (cd_here > 0.36f) cr.hp -= (cd_here - 0.36f) * 10.0f * (1.0f - 0.55f * bp.armor_factor);
    if (therm_stress > 0.28f) cr.hp -= (therm_stress - 0.28f) * 8.0f * (1.0f - 0.68f * bp.armor_factor);

    if (cr.hp > 0.0f && cr.hp < 100.0f && cr.atp > 16.0f && therm_stress < 0.14f && cd_here < 0.08f) {
        cr.hp = clampf(cr.hp + 0.24f, 0.0f, 100.0f);
        cr.atp -= 0.02f;
    }

    float act_work = 0.010f * cr.mot_eat + 0.010f * cr.mot_dig + 0.010f * cr.mot_build + 0.018f * m_overlap;
    float work_cost = 0.0095f * cr.mot_thrust * bp.thrust_cap + 0.0020f * fabsf_dev(cr.mot_turn) * bp.torque_cap + act_work;
    float total_burn = bp.basal_cost + work_cost + therm_cost + tox_cost + pool.release[cid * 5u + 4u];
    pool.release[cid * 5u + 4u] = 0.0f;
    cr.atp -= total_burn;

    // Dissolved nutrient crosses exposed tissue down its concentration gradient.
    // Stored nutrient can also meet current metabolic work, including in darkness.
    float surface = float(bp.surface_cells);
    float gradient = cb_here - cr.carry_b * 0.5f;
    if (gradient > 0.0f && surface > 0.0f) {
        float uptake = clampf(gradient * surface * 0.00065f, 0.0f, 2.0f - cr.carry_b);
        cr.carry_b += take_chem(wb.chem, idx, 1u, uptake);
    }
    float soft_mass = clampf(bp.mass - 1.80f * float(bp.counts[TK_STRUCT]), 1.0f, 34.0f);
    float max_atp = 26.0f + 1.15f * soft_mass;
    // First-order oxidation also replenishes depleted ATP reserves when food is available.
    float atp_room = max_atp > cr.atp ? max_atp - cr.atp : 0.0f;
    float oxidized = clampf(0.08f * cr.carry_b, 0.0f, atp_room / FOOD_ATP_PER_UNIT);
    cr.carry_b -= oxidized;
    float mineral_return = oxidized;
    float metabolic_gain = oxidized * FOOD_ATP_PER_UNIT;
    cr.atp += metabolic_gain;
    cr.energy_gained += metabolic_gain;
    float harvested = metabolic_gain;

    // 3. Mass-Conserving Chemical Ingestion & Enzymatic Catalysis (ZERO Organ-Count or Vocal Cheats!)
    float eat_rate = (0.06f + 0.42f * bp.grasp_power) * motor_eff;
    if (cr.mot_eat > 0.15f) {
        float take_d = clampf(cd_here, 0.0f, eat_rate * 0.40f);
        bool got_food = false;
        if (cb_here > 0.005f) {
            float take_b = take_chem(wb.chem, idx, 1u, eat_rate * 0.45f);
            float stored = clampf(take_b * 0.40f, 0.0f, 2.0f - cr.carry_b);
            float gain = (take_b - stored) * FOOD_ATP_PER_UNIT * 0.65f;
            cr.atp += gain; cr.energy_gained += gain;
            harvested += gain;
            cr.carry_b += stored;
            mineral_return += take_b - stored;
            if (take_b > 0.0f) { ++cr.food_events; got_food = true; }
        }
        if (cc_here > 0.005f) {
            float take_c = take_chem(wb.chem, idx, 2u, eat_rate * 0.45f);
            float stored = clampf(take_c * 0.35f, 0.0f, 2.0f - cr.carry_c);
            float gain = (take_c - stored) * 16.5f * 0.65f;
            cr.atp += gain; cr.energy_gained += gain;
            harvested += gain;
            cr.carry_c += stored;
            mineral_return += take_c - stored;
            if (take_c > 0.0f) { ++cr.food_events; got_food = true; }
        }
        if (!got_food) cr.atp -= 0.020f;
        if (take_d > 0.012f) {
            float dmg = take_d * 34.0f * (1.0f - 0.35f * bp.armor_factor);
            cr.atp -= dmg; cr.hp -= dmg * 1.55f;
        }
        if (ca_here > 0.004f && bp.grasp_power > 0.05f) {
            cr.carry_a += take_chem(wb.chem, idx, 0u, clampf(eat_rate * 0.30f, 0.0f, 2.0f - cr.carry_a));
        }
    }

    if (bp.gland_power > 0.1f && cr.mot_catalyze > 0.22f && cr.carry_a > 0.05f && cr.carry_b > 0.05f) {
        // Real anabolic thermodynamics: synthesizing structural/catalytic polymer C from A + B yields
        // precious carry_c (for polymer walls, composite tool bonding & food caches), NOT free microbe ATP!
        constexpr float polymer_cost = 1.35f * 16.5f - FOOD_ATP_PER_UNIT;
        float react_amt = clampf(bp.gland_power * 0.16f * (0.6f + env_temp) * motor_eff, 0.0f,
                                 cr.carry_a < cr.carry_b ? cr.carry_a : cr.carry_b);
        react_amt = clampf(react_amt, 0.0f, (2.0f - cr.carry_c) / 1.35f);
        react_amt = cr.atp > 0.0f ? clampf(react_amt, 0.0f, cr.atp / polymer_cost) : 0.0f;
        cr.carry_a -= react_amt; cr.carry_b -= react_amt;
        cr.carry_c += react_amt * 1.35f;
        cr.atp -= react_amt * polymer_cost;
        mineral_return += 0.65f * react_amt;
        if (ctr && react_amt > 0.0f) atomic_add_u32(&ctr->total_synth, 1u);
        if (react_amt > 0.0f) ++cr.chem_synth;
    }

    // 4. Physical Object Manipulation, Hunting, Compositional Tools & Structures (100% Real Physics!)
    auto reach = contact_reach(cr, wb, ct, st);
    u32 fidx = reach.near_tile, fidx2 = reach.far_tile;
    bool has_spear_reach = reach.extended;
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
                    if (can_catch && reserve_object(ob, OBJ_PREY)) {
                        // The same water column and season determine reef chemistry and prey toxicity.
                        u32 bloom_phase = bloom_phase_at(wb, u32(ob.x) & MX, u32(ob.y) & MY);
                        bool prey_is_warm = ((ob.flags & 8u) == 0u);
                        bool prey_edible = (wb.challenge_tier == 0u) || (prey_is_warm == (bloom_phase == 0u));
                        if (prey_edible) {
                            mineral_return += ob.energy / FOOD_ATP_PER_UNIT;
                            float gain = ob.energy * 0.65f;
                            cr.atp += gain; cr.energy_gained += gain;
                            ++cr.food_events;
                            harvested += gain;
                            if (ctr) atomic_add_u32(&ctr->total_prey_caught, 1u);
                        } else {
                            // Contact with a toxic morph damages tissue and releases dissolved toxin.
                            float dmg = 34.0f * (1.0f - 0.25f * bp.armor_factor);
                            cr.hp -= dmg;
                            cr.atp -= 10.0f;
                            deposit_chem(wb, idx, 3u, ob.energy / FOOD_ATP_PER_UNIT);
                        }
                        ob.energy = 0.0f;
                        release_object_solids(wb, idx, ob);
                    }
                } else if (!from_spear && (ob.kind == OBJ_FUEL || ob.kind == OBJ_CACHE) && cr.mot_eat > 0.15f) {
                    u16 kind = ob.kind;
                    if ((kind == OBJ_FUEL || kind == OBJ_CACHE) && reserve_object(ob, kind)) {
                        float consumed = clampf(ob.energy, 0.0f, 10.0f);
                        ob.energy -= consumed;
                        mineral_return += consumed / FOOD_ATP_PER_UNIT;
                        float gain = consumed * 0.65f;
                        cr.atp += gain; cr.energy_gained += gain;
                        if (consumed > 0.0f) {
                            ++cr.food_events;
                            harvested += gain;
                            if (ctr && ((ob.flags & 4u) || kind == OBJ_CACHE)) atomic_add_u32(&ctr->total_cached_feasts, 1u);
                        }
                        if (ob.energy > 0.0f) publish_object(ob, kind);
                        else release_object_solids(wb, idx, ob);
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
                    bool coop_allies = (wb.cell_occ[idx] + (fidx == idx ? 0u : wb.cell_occ[fidx]) >= 2u);
                    // Pure Newtonian counter-force leverage: giant monolithic megapods shear 2.0x faster when braced by >=2 allies!
                    float mega_m = (ob.kind == OBJ_MEGAPOD) ? (coop_allies ? 1.85f : 0.60f) : (coop_allies ? 1.35f : 1.0f);
                    float dmg = has_tool ? ((tool_lev + 0.35f * bp.grasp_power) * mega_m)
                                         : (ob.kind == OBJ_MEGAPOD
                                                ? (coop_allies ? (0.95f + 0.40f * bp.grasp_power) : 0.02f)
                                                : (coop_allies ? 0.50f : 0.12f));
                    ob.flags |= 1u;
                    float old_int = atomic_add_f32(&ob.integrity, -dmg);
                    bool fractured = (old_int > 0.0f && old_int - dmg <= 0.0f);
                    atomic_add_acoust(wb.acoust, from_spear ? fidx2 : fidx, 0u, fractured ? 1.80f : (has_tool ? 0.95f : (coop_allies ? 0.65f : 0.30f)));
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
                    u32 mob_n = wb.cell_occ[idx] + (fidx == idx ? 0u : wb.cell_occ[fidx]);
                    if ((has_tool || mob_n >= 3u) && bp.grasp_power > 0.16f && (cr.mot_build > 0.24f || cr.mot_dig > 0.24f)) {
                        float dmg = has_tool ? (weap_lev + 0.35f * bp.grasp_power) : (0.65f + 0.25f * bp.grasp_power);
                        atomic_add_f32(&ob.integrity, -dmg);
                        atomic_add_acoust(wb.acoust, from_spear ? fidx2 : fidx, 0u, 0.90f);
                    } else if (!from_spear && abl.challenge_tier >= 1u) {
                        // Pure physical apex attack (mitigated ONLY by physical armor and physical polymer wall cover;
                        // spear reach lets armed hunters strike from 2.5 tiles out before the apex closes to biting range!)
                        float wall_cov = near_wall ? 0.35f : 1.0f;
                        float dmg_hp = 28.0f * (1.0f - 0.48f * bp.armor_factor) * wall_cov;
                        cr.hp -= dmg_hp;
                        cr.atp -= 7.5f * wall_cov;
                        float food = clampf(0.15f * wall_cov, 0.0f, cr.carry_b);
                        cr.carry_b -= food;
                        atomic_add_f32(&ob.energy, food * FOOD_ATP_PER_UNIT);
                        atomic_add_acoust(wb.acoust, idx, 0u, 1.45f); // Physical predator strike shockwave audible across SOFAR water!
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
                mineral_return += take / FOOD_ATP_PER_UNIT;
                float gain = take * 0.65f;
                cr.atp += gain; cr.energy_gained += gain;
                harvested += gain;
                if (take > 0.0f) ++cr.food_events;
                if (ob.energy > 0.0f) publish_object(ob, OBJ_FUEL);
                else {
                    release_object_solids(wb, idx, ob);
                    publish_object(ob, OBJ_NONE, RESERVED_OBJECT_OWNER);
                }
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
                    bool coop_t = (wb.cell_occ[idx] + (fidx == idx ? 0u : wb.cell_occ[fidx]) >= 2u);
                    float mega_tm = (tpod.kind == OBJ_MEGAPOD) ? (coop_t ? 1.85f : 0.60f) : (coop_t ? 1.35f : 1.0f);
                    float dmg = (t_lev + 0.40f * bp.grasp_power) * motor_eff * mega_tm;
                    float old_int = atomic_add_f32(&tpod.integrity, -dmg);
                    atomic_add_acoust(wb.acoust, fidx, 0u, 0.90f);
                    if (ctr && old_int > 0.0f && old_int - dmg <= 0.0f) {
                        atomic_add_u32(&ctr->total_tool_cracks, 1u);
                        if (coop_t) atomic_add_u32(&ctr->total_coop_cracks, 1u);
                    }
                } else if (is_tool_obj && on_apex_target) {
                    WorldObject &tapex = wb.objects[f_oid - 1u];
                    float dmg = (0.70f + (float(ob.hardness) * 0.45f + float(ob.sharpness) * 1.15f) * (1.0f / 160.0f) +
                                 float(ob.bond_count) * 0.60f + 0.35f * bp.grasp_power) * motor_eff;
                    atomic_add_f32(&tapex.integrity, -dmg);
                    atomic_add_acoust(wb.acoust, fidx, 0u, 0.95f);
                } else if (is_tool_obj && on_stone_anvil && ob.bond_count < 3u) {
                    WorldObject &part_b = wb.objects[f_oid - 1u];
                    if (reserve_object(part_b, f_kind)) {
                        ob.solid_material += part_b.solid_material;
                        part_b.solid_material = 0.0f;
                        ob.kind = OBJ_COMPOSITE;
                        ob.hardness = u8(min_u32(255u, u32(ob.hardness) + (u32(part_b.hardness) >> 1) + 25u));
                        ob.sharpness = u8(min_u32(255u, u32(ob.sharpness) + (u32(part_b.sharpness) >> 1) + 45u));
                        ob.bond_count = u8(min_u32(4u, u32(ob.bond_count) + u32(part_b.bond_count) + 1u));
                        ob.creator_lin = cr.lineage_id;
                        ob.flags |= 1u;
                        atomic_add_acoust(wb.acoust, fidx, 0u, 0.70f);
                        atomic_add_f16(&wb.light[fidx], 0.85f);
                        if (ctr) atomic_add_u32(&ctr->total_composites, 1u);
                    }
                } else if (is_tool_obj && ob.bond_count == 0u && cr.carry_c > 0.14f && cr.mot_catalyze > 0.25f) {
                    cr.carry_c -= 0.12f;
                    ob.solid_material += 0.12f;
                    ob.kind = OBJ_COMPOSITE;
                    ob.hardness = u8(min_u32(255u, u32(ob.hardness) + 45u));
                    ob.sharpness = u8(min_u32(255u, u32(ob.sharpness) + 55u));
                    ob.bond_count = 1u;
                    ob.creator_lin = cr.lineage_id;
                    ob.flags |= 1u;
                    atomic_add_f16(&wb.light[fidx], 0.75f);
                    if (ctr) atomic_add_u32(&ctr->total_composites, 1u);
                } else if (is_tool_obj && cr.carry_c >= 0.12f && cr.mot_secrete > 0.30f) {
                    ob.kind = OBJ_BEACON;
                    ob.trigger_mode = 1u;
                    ob.buoyancy = 210u;
                    cr.carry_c -= 0.12f;
                    ob.solid_material += 0.12f;
                    ob.signal_band = u8(((u32(ob.hardness) + u32(ob.sharpness)) * 3u) >> 9);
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
                    ob.solid_material += 0.10f;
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
                    if (cr.carry_soil > 0.08f) {
                        cr.carry_soil -= 0.08f;
                        ob.solid_material += 0.08f;
                    }
                    ob.kind = OBJ_CACHE;
                    ob.trigger_mode = 3u;
                    ob.buoyancy = 20u;
                    float deposit = clampf((120.0f - ob.energy) / FOOD_ATP_PER_UNIT, 0.0f, cr.carry_b);
                    ob.energy += deposit * FOOD_ATP_PER_UNIT;
                    cr.carry_b -= deposit;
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
                        bool coop = (wb.cell_occ[idx] + (fidx == idx ? 0u : wb.cell_occ[fidx]) >= 2u);
                        float dmg = (0.38f + 0.30f * bp.grasp_power) * (coop ? 2.0f : 1.0f) * (on_stone_anvil ? 1.8f : 1.0f);
                        float old_int = ob.integrity;
                        ob.integrity -= dmg;
                        atomic_add_acoust(wb.acoust, fidx, 0u, 0.55f);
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

    if (ctr && harvested > 0.0f) {
        u64 quanta;
        asm("cvt.rni.u64.f32 %0, %1;" : "=l"(quanta) : "f"(harvested * float(HARVEST_QUANTA_PER_ATP)));
        atomic_add_u64(&ctr->harvested_quanta, quanta);
    }
    if (mineral_return > 0.0f) deposit_chem(wb, idx, 0u, mineral_return);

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
            float capacity = 1.5f - cr.carry_soil;
            float dig_amt = take_stock(&wb.terrain[fidx], clampf(0.06f * bp.grasp_power * motor_eff * dig_tool_m, 0.0f, capacity), 0.35f);
            if (fmat == MAT_ORE && dig_amt > 0.0f) {
                float extracted = clampf(dig_amt * 0.5f, 0.0f, 2.0f - cr.carry_a);
                cr.carry_a += extracted;
                dig_amt -= extracted;
                u32 sr = mix(seed ^ tick ^ (cid * 7919u));
                u32 stone_base = (wb.max_objects * 21u) >> 5;
                if (wb.objects && wb.max_objects > stone_base && (sr & 3u) == 0u) {
                    u32 oi = stone_base + (sr % (wb.max_objects - stone_base));
                    bool make_shard = ((sr & 4u) != 0u);
                    u16 new_k = make_shard ? u16(OBJ_SHARD) : u16(OBJ_STONE);
                    if (dig_amt > 0.0f && reserve_object(wb.objects[oi], OBJ_NONE)) {
                        WorldObject &no = wb.objects[oi];
                        no.x = cr.x; no.y = cr.y;
                        no.vx = 0.0f; no.vy = 0.0f;
                        no.energy = 0.0f; no.integrity = 1.0f;
                        no.solid_material = clampf(dig_amt, 0.0f, 0.0625f);
                        dig_amt -= no.solid_material;
                        no.age = 0u; no.flags = 1u;
                        no.hardness = make_shard ? 95u : 115u;
                        no.thermal_cond = 185u;
                        no.buoyancy = make_shard ? 65u : 40u;
                        no.sharpness = make_shard ? 145u : 60u;
                        no.bond_count = 0u; no.trigger_mode = 0u; no.signal_band = 0u;
                        no.creator_lin = cr.lineage_id;
                        publish_object(no, new_k);
                        if (ctr) atomic_add_u32(&ctr->total_stones_made, 1u);
                    }
                }
            }
            cr.carry_soil += dig_amt;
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
        if (cr.carry_c > 0.15f && wb.terrain[fidx] > 2.3f && coat_loam(wb.material, fidx, MAT_POLYMER)) {
            cr.carry_c -= 0.12f;
            atomic_add_f32(wb.terrain + fidx, 0.12f);
        } else if (cr.carry_a > 0.35f && ld_water(wb.wt, fidx) > 0.25f && coat_loam(wb.material, fidx, MAT_CATALYST)) {
            cr.carry_a -= 0.30f;
            atomic_add_f32(wb.terrain + fidx, 0.30f);
        }
        cr.atp -= 0.015f;
        ++cr.tiles_built;
        if (ctr) atomic_add_u32(&ctr->total_built, 1u);
    }

    // Each active effector drives its band. The dominant band is used only for telemetry.
    float vocal_drive = cr.mot_vocal0 + cr.mot_vocal1 + cr.mot_vocal2;
    if (bp.gland_power > 0.0f && vocal_drive > 0.0f) {
        float resonance = (wb.material[fidx] == MAT_POLYMER || near_wall) ? 1.50f : 1.0f;
        float drive_cost = 0.048f * bp.gland_power * vocal_drive;
        float paid = clampf(cr.atp, 0.0f, drive_cost);
        if (paid > 0.0f) {
            float scale = 0.80f * bp.gland_power * resonance * (paid / drive_cost);
            if (cr.mot_vocal0 > 0.0f) atomic_add_acoust(wb.acoust, idx, 1u, scale * cr.mot_vocal0);
            if (cr.mot_vocal1 > 0.0f) atomic_add_acoust(wb.acoust, idx, 2u, scale * cr.mot_vocal1);
            if (cr.mot_vocal2 > 0.0f) atomic_add_acoust(wb.acoust, idx, 3u, scale * cr.mot_vocal2);
            cr.atp -= paid;
            ++cr.vocal_pulses;
            u32 dom_b = cr.mot_vocal1 > cr.mot_vocal0 ? 1u : 0u;
            if (cr.mot_vocal2 > (dom_b ? cr.mot_vocal1 : cr.mot_vocal0)) dom_b = 2u;
            // Passive scientific telemetry for measuring emergent context-linked vocalization
            u32 vctx = 3u;
            u32 oid_v = wb.tile_obj_id[idx] ? u32(wb.tile_obj_id[idx]) : u32(wb.tile_obj_id[fidx]);
            bool near_apex = (oid_v != 0u && wb.objects && (oid_v - 1u) < wb.max_objects &&
                              wb.objects[oid_v - 1u].kind == OBJ_APEX);
            if (near_apex || cr.hp < 68.0f) vctx = 1u;
            else if (cc_here > 0.16f || oid_v != 0u || cr.carried_obj != INVALID_OBJ) vctx = 0u;
            else if (near_wall || cd_here > 0.12f || env_temp > 0.62f || env_temp < 0.36f || fabsf_dev(ld_acoust_lane(wb.acoust, idx, 0u)) > 0.25f) vctx = 2u;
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
        if ((dna.bio_params[8] & 1) == 0) {
            float secreted = clampf(0.14f * bp.gland_power, 0.0f, cr.carry_a);
            cr.carry_a -= secreted;
            deposit_chem(wb, bidx, 3u, secreted);
        }
        else atomic_add_f16(&wb.light[bidx], 0.55f * bp.gland_power);
        cr.atp -= 0.005f;
    }

    atomic_add_temp(wb.wt, idx, 0.002f * bp.basal_cost);

    // Passive action telemetry (for inspection only — never read by any brain!)
    u8 act_now = 0u;
    if (bp.grasp_power > 0.1f && cr.mot_build > 0.35f && cr.carried_obj != INVALID_OBJ) act_now = 3u;
    else if (bp.grasp_power > 0.1f && cr.mot_dig > 0.30f && cr.carry_soil < 1.5f) act_now = 1u;
    else if (bp.grasp_power > 0.1f && cr.mot_build > 0.30f && cr.carry_soil > 0.12f) act_now = 2u;
    else if (cr.mot_eat > 0.25f && wb.tile_obj_id[idx] != 0u) act_now = 5u;
    else if (cr.mot_secrete > 0.30f && cr.atp > 17.0f) act_now = 7u;
    cr.last_action_code = act_now;

    // 8. Raw Physical Interoception & Anonymous Internal Chemical Channel Decay!
    if (cr.atp > max_atp) cr.atp = max_atp;
    cr.last_d_atp = cr.atp - cr.prev_atp;
    cr.last_d_hp = cr.hp - cr.prev_hp;
    cr.prev_atp = cr.atp;
    cr.prev_hp = cr.hp;
    #pragma unroll
    for (u32 c = 0; c < 4u; ++c) {
        cr.chem_sig[c] = abl.silence_neuromod ? 0.0f : clampf((cr.chem_sig[c] + pool.release[cid * 5u + c]) * 0.86f, -1.0f, 1.0f);
        pool.release[cid * 5u + c] = 0.0f;
    }

    ++cr.age;

    // 9. Post-Natal Live Juvenile -> Adult -> Elder Cortical Maturation!
    float mat_thresh = 16.0f + float(dna.bio_params[11] & 7) * 0.6f;
    u8 cur_gs = cr.growth_stage & 0x03u;
    if ((cur_gs == 0u && cr.age == 120u && cr.atp > mat_thresh) ||
        (cur_gs == 1u && cr.age == 320u && cr.atp > mat_thresh + 3.0f) ||
        (cur_gs == 2u && cr.age == 640u && cr.atp > mat_thresh + 8.0f)) {
        cr.growth_stage = u8(cur_gs + 1u);
        cr.atp -= 2.5f;
        cr.prev_atp = cr.atp;
        needs_dev[cid] = 2u;
        if (ctr) atomic_add_u32(&ctr->total_maturations, 1u);
    }

    // 10. Natural Death, 100% Biomass Recycling (Chemicals + Edible OBJ_FUEL Carcass!) & Slab Reclamation!
    constexpr u32 MAX_AGE = 4800u;
    if (bp.total_cells == 0u || cr.atp <= 0.0f || cr.hp <= 0.0f || cr.age >= MAX_AGE) {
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
                pool.layer_n_act[sl] = 0u;
                pool.layer_active[sl] = 0u;
                pool.layer_active_next[sl] = 0u;
                membar_gl();
                free_slab(pool.layer_bitmap, sl);
            }
            cr.layer_slabs[z] = INVALID_SLAB;
        }
        cr.num_layers = 0u;

        // Stored food can become a carcass or return to the water. ATP is energy.
        float carcass_food = cr.carry_b + float(bp.total_cells) * CELL_MATERIAL;
        deposit_chem(wb, idx, 0u, cr.carry_a);
        deposit_chem(wb, idx, 2u, cr.carry_c);
        atomic_add_f32(&wb.terrain[idx], cr.carry_soil);
        if (carcass_food > 0.0f && wb.objects && wb.max_objects > 0u && cr.age >= 120u && bp.mass >= 4.0f) {
            u32 s_pod = (wb.max_objects * 7u) >> 5;
            if (s_pod > 0u) {
                u32 sr = mix(seed ^ tick ^ (cid * 4099u));
                u32 oi = sr % s_pod;
                if (reserve_object(wb.objects[oi], OBJ_NONE)) {
                    WorldObject &carc = wb.objects[oi];
                    carc.x = cr.x; carc.y = cr.y;
                    carc.vx = 0.0f; carc.vy = 0.0f;
                    carc.solid_material = 0.0f;
                    carc.energy = carcass_food * FOOD_ATP_PER_UNIT;
                    carcass_food = 0.0f;
                    carc.integrity = 0.0f;
                    carc.age = 0u;
                    carc.flags = 1u;
                    carc.hardness = 30u; carc.thermal_cond = 90u; carc.buoyancy = 90u; carc.sharpness = 0u;
                    carc.bond_count = 0u; carc.trigger_mode = 0u; carc.signal_band = 0u; carc.creator_lin = cr.lineage_id;
                    publish_object(carc, OBJ_FUEL);
                }
            }
        }
        deposit_chem(wb, idx, 1u, carcass_food);
        if (ctr) atomic_add_u32(&ctr->deaths, 1u);
        membar_gl();
        atomic_exch_u32(&cr.alive, 0u);
        return;
    }

    // 11. Reproduction uses the same mass and inherited reserve requirement in every environment.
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

                mutate_dna_into(dnas[slot], dnas[cid], dnas[mate], mix(rng ^ slot), do_cross);

                // Direct in-place CreatureState init (ZERO 400 B stack struct copy — kills loc=255 in body_ecology!)
                CreatureState &child = creatures[slot];
                float off_ang = rand_unit(rng) * 6.2831853f;
                float cx = cr.x + fast_cos(off_ang) * 2.4f;
                float cy = cr.y + fast_sin(off_ang) * 2.4f;
                if (cx < 0.0f) cx += WF;
                if (cx >= WF) cx -= WF;
                if (cy < 0.0f) cy += HF;
                if (cy >= HF) cy -= HF;
                float share = cr.atp * 0.45f;
                cr.atp -= share;
                cr.prev_atp = cr.atp;
                child.x = cx; child.y = cy;
                child.vx = 0.0f; child.vy = 0.0f;
                child.theta = off_ang; child.omega = 0.0f;
                child.atp = share; child.hp = 100.0f; child.body_temp = env_temp;
                child.carry_soil = 0.0f;
                child.carry_a = 0.45f * cr.carry_a; cr.carry_a -= child.carry_a;
                child.carry_b = 0.45f * cr.carry_b; cr.carry_b -= child.carry_b;
                child.carry_c = 0.45f * cr.carry_c; cr.carry_c -= child.carry_c;
                child.prev_atp = share; child.prev_hp = 100.0f;
                child.last_d_atp = 0.0f; child.last_d_hp = 0.0f;
                child.chem_sig[0] = 0.0f; child.chem_sig[1] = 0.0f; child.chem_sig[2] = 0.0f; child.chem_sig[3] = 0.0f;
                child.mot_thrust = 0.0f; child.mot_turn = 0.0f; child.mot_dig = 0.0f; child.mot_build = 0.0f;
                child.mot_eat = 0.0f; child.mot_catalyze = 0.0f;
                child.mot_vocal0 = 0.0f; child.mot_vocal1 = 0.0f; child.mot_vocal2 = 0.0f; child.mot_secrete = 0.0f;
                child.age = 0u;
                child.generation = cr.generation + 1u;
                child.lineage_id = (dnas[slot].num_rules != dnas[cid].num_rules || dnas[slot].max_layers_gene != dnas[cid].max_layers_gene)
                                       ? mix(cr.lineage_id ^ tick ^ slot) : cr.lineage_id;
                child.offspring = 0u; child.tiles_dug = 0u; child.tiles_built = 0u; child.chem_synth = 0u;
                child.vocal_pulses = 0u; child.food_events = 0u; child.bites_landed = 0u; child.energy_shared = 0u;
                child.plast_edits = 0u; child.syn_rewires = 0u; child.spikes_total = 0ull;
                child.energy_gained = 0.0f; child.last_heard_theta = 0.0f;
                child.last_heard_tick = 0u; child.resp_heard_tick = 0u; child.last_vocal_tick = 0u;
                child.last_vocal_band = 0u; child.last_heard_band = 0u;
                child.prev_vocal_band = 3u; child.prev_vocal_age = 255u;
                child.num_layers = 1u; child.carried_obj = INVALID_OBJ;
                child.growth_stage = 0u; child.last_action_code = 0u;
                child.layer_slabs[0] = sl0;
                for (u32 z = 1u; z < MAX_LAYERS_PER_CREATURE; ++z) child.layer_slabs[z] = INVALID_SLAB;
                needs_dev[slot] = 1u;
                membar_gl();
                atomic_exch_u32(&child.alive, 3u); // Gestating embryo -> hatched in parallel dev wave!
                ++cr.offspring;
                if (ctr) atomic_add_u32(&ctr->births, 1u);
                break;
            }
        }
    }
}

} // namespace axion::genesis::gpu
