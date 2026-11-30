#pragma once
#include "genesis_dna.cuh"

namespace axion::genesis::gpu {

// ---------------------------------------------------------------------------
// Realistic Malleable GPU World: Geophysics, Shallow-Water Hydrodynamics,
// Thermal Conduction + Polymer Insulation, 4-Species Chemistry, Circadian
// Day/Night Cycles, 2D Acoustic Wave Equation & Barometric Precursor Storms!
// ---------------------------------------------------------------------------

AX_FN void world_init_cell(WorldBuffers wb, u32 x, u32 y, u32 seed, u32 shift_chem) {
    u32 W = wb.w, H = wb.h, MX = wb.mask_x, MY = wb.mask_y, SY = wb.shift_y;
    i32 HW = i32(W >> 1), HH = i32(H >> 1);
    u32 idx = (y << SY) | x;
    float fx = float(x) * (6.2831853f / float(W));
    float fy = float(y) * (6.2831853f / float(H));
    float ph1 = float(mix(seed + 11u) & 1023u) * 0.0061359f;
    float ph2 = float(mix(seed + 29u) & 1023u) * 0.0061359f;

    // Runtime-Scalable Continental Geography (256x256 / 512x512 / 1024x1024): mountain ridges, ocean basins, vents & ore!
    float h = 1.65f
              + 1.05f * fast_sin(fx + ph1) * fast_cos(fy + ph2)
              + 0.65f * fast_sin(2.0f * fx - fy + ph2)
              + 0.42f * fast_cos(3.0f * fy + 2.0f * fx + ph1)
              + 0.25f * fast_sin(4.0f * fx + 3.0f * fy - ph2);
    if (h < 0.1f) h = 0.1f;

    u8 mat = MAT_LOAM;
    float vent_heat = 0.0f;
    u32 nv = wb.num_vents ? wb.num_vents : 10u;
    i32 vent_r2 = (W >= 1024u) ? 20 : 10;
    i32 cat_r2 = (W >= 1024u) ? 72 : 36;
    for (u32 v = 0; v < nv; ++v) {
        u32 vx = mix(seed + v * 997u + (shift_chem ? 4099u : 0u)) & MX;
        u32 vy = mix(seed + v * 1999u + 77u + (shift_chem ? 8191u : 0u)) & MY;
        i32 dx = i32(x) - i32(vx); if (dx > HW) dx -= i32(W); if (dx < -HW) dx += i32(W);
        i32 dy = i32(y) - i32(vy); if (dy > HH) dy -= i32(H); if (dy < -HH) dy += i32(H);
        i32 d2 = dx * dx + dy * dy;
        if (d2 <= vent_r2) { mat = MAT_VENT; vent_heat = 1.0f; h = 0.45f; }
        else if (d2 <= cat_r2 && mat == MAT_LOAM) { mat = MAT_CATALYST; }
    }
    if (mat == MAT_LOAM) {
        float ore_f = fast_sin(2.0f * fx + 2.0f * fy + ph1 * 2.0f);
        // Reachable coastal & highland ore ridges so organisms can quarry & chip carryable OBJ_STONE tools!
        if (h > 1.72f && ore_f > 0.15f) mat = MAT_ORE;
    }

    // Multi-Biome Planetary Geography (Sunlit Archipelago, Deep Abyssal Trenches, Geothermal Volcanic Ridges & Ore Coasts!)
    bool is_abyss = (h < 0.78f && mat == MAT_LOAM);
    float water = (h < 2.25f) ? (2.25f - h) * 0.78f + 0.15f : 0.08f;
    float temp = is_abyss ? 0.20f : (0.40f + 0.55f * vent_heat - 0.06f * water);
    float ca = (mat == MAT_ORE) ? 0.95f : (is_abyss ? 0.55f : (0.38f + 0.15f * water));
    float cb = (water > 0.25f && h < 2.0f) ? (is_abyss ? 0.12f : 0.28f) : 0.04f;
    float cc = (mat == MAT_CATALYST || mat == MAT_VENT) ? 0.35f : (is_abyss ? 0.04f : 0.01f);

    wb.terrain[idx] = h;
    wb.material[idx] = mat;
    u32 wt0 = pack_h2(water, temp);
    wb.wt[idx] = wt0;
    wb.wt_next[idx] = wt0;
    wb.flow[idx] = wb.flow_next[idx] = 0u;
    u64 ch0 = pack_h4(ca, cb, cc, 0.0f);
    wb.chem[idx] = ch0;
    wb.chem_next[idx] = ch0;
    wb.acoust[idx] = 0ull;
    wb.acoust_prev[idx] = 0ull;
    wb.light[idx] = f32_to_f16(0.8f);
    wb.cell_occ[idx] = 0u;
    wb.tile_occ_id[idx] = 0u;
    wb.tile_obj_id[idx] = 0u;
    wb.cell_occ_next[idx] = 0u;
    wb.tile_occ_id_next[idx] = 0u;
    wb.tile_obj_id_next[idx] = 0u;
    if (idx < 128u) wb.sources->reefs[idx] = ~0u;
    if (idx < 24u) wb.sources->storms[idx] = ~0u;
    if (idx < (wb.w * wb.h / 256u) * 5u) wb.source_masks[idx] = 0u;
    wb.sediment[idx] = h;
    wb.vapor[idx] = 0.0f;
}

// The preceding tick is complete before this sparse terrain update.
AX_FN void weather_surface(WorldBuffers wb, u32 tick) {
    u32 first = cta_x() * ntid_x() + tid_x();
    u32 cells = wb.w * wb.h;
    for (u32 i = first; i < cells / 256u; i += ncta_x() * ntid_x()) {
        u32 idx = (i << 8) | ((0u - tick) & 255u);
        u8 material = wb.material[idx];
        if (material == MAT_POLYMER) {
            float height = wb.terrain[idx];
            float weathered = clampf(height - 0.22f, 0.3f, height);
            wb.terrain[idx] = weathered;
            wb.sediment[idx] += height - weathered;
            if (weathered < 2.25f) wb.material[idx] = MAT_LOAM;
        } else if (material == MAT_CATALYST && ((tick + idx) & 511u) == 0u && ld_temp(wb.wt, idx) < 0.65f) {
            wb.material[idx] = MAT_LOAM;
        }
    }
}

// Weather and source locations are common to every ocean tile in this tick.
AX_FN void world_sources(WorldBuffers wb, u32 tick, u32 shift_chem, u32 seed) {
    u32 flat = tid_x(), challenge_tier = wb.challenge_tier;
    u32 MX = wb.mask_x, MY = wb.mask_y;
    u32 n_reefs = (challenge_tier == 0u && wb.num_reefs == 0u) ? 0u : min_u32(wb.num_reefs ? wb.num_reefs : 16u, 128u);
    u32 n_storms = (challenge_tier == 0u) ? 0u : min_u32(wb.num_storms ? wb.num_storms : 3u, 24u);
    const u32 tiles = wb.w >> 4;
    // Each source owns one bit per tile. Most retain their coordinates across
    // ticks, even when their intensity or season changes.
    auto update_source = [&](u32 &previous, u32 next, i32 radius, u32 word, u32 bit) {
        u32 old = previous;
        if (old == next) return;
        previous = next;
        if (old != ~0u && next != ~0u && ((old ^ next) & 0xfffffu) == 0u) return;
        auto mark = [&](u32 packed, bool present) {
            if (packed == ~0u) return;
            i32 x = i32(packed & 1023u), y = i32((packed >> 10u) & 1023u);
            for (i32 ty = (y - radius) >> 4; ty <= (y + radius) >> 4; ++ty) {
                for (i32 tx = (x - radius) >> 4; tx <= (x + radius) >> 4; ++tx) {
                    u32 tile = (u32(ty) & (tiles - 1u)) * tiles + (u32(tx) & (tiles - 1u));
                    u32 *mask = wb.source_masks + tile * 5u + word;
                    if (present) atomic_or_u32(mask, 1u << bit);
                    else atomic_and_u32(mask, ~(1u << bit));
                }
            }
        };
        mark(old, false);
        mark(next, true);
    };
    u32 reef = ~0u, storm = ~0u;
    if (flat < n_reefs) {
        u32 rf = flat;
        u32 reef_epoch = (tick + rf * 59u) / 300u; // Nomadic upwelling blooms migrate every 300t -> defeats reef camping!
        u32 rx = mix(seed + reef_epoch * 1993u + rf * 4099u + (shift_chem ? 7717u : 0u)) & MX;
        u32 ry = mix(seed + reef_epoch * 3571u + rf * 7919u + (shift_chem ? 2203u : 0u)) & MY;
        u32 r_phase = bloom_phase_at(wb, rx, ry);
        u32 r_cyc = (tick + rf * 59u) % 150u;
        u32 r_flags = (r_cyc < 36u ? 1u : 0u) | ((r_cyc >= 60u && r_cyc < 138u) ? 2u : 0u) |
                      (((rf & 1u) == 0u) ? 4u : 0u) | ((((rf & 1u) == 0u) == (r_phase == 0u)) ? 8u : 0u);
        reef = rx | (ry << 10) | (r_flags << 20);
    }
    if (flat < n_storms) {
        u32 sc = flat;
        u32 storm_period = (challenge_tier >= 2u) ? 155u : 210u;
        u32 t_off = tick + sc * (storm_period / max_u32(1u, n_storms));
        u32 storm_id = t_off / storm_period;
        u32 st_t = t_off % storm_period;
        if (st_t < 72u) {
            u32 mode = (st_t < 10u) ? 1u : ((st_t >= 30u && st_t < 70u) ? 2u : 0u);
            if (mode) {
                u32 sx_e = mix(seed + storm_id * 7919u + sc * 5113u + (shift_chem ? 13107u : 0u)) & MX;
                u32 sy_e = mix(seed + storm_id * 104729u + sc * 9127u + 313u + (shift_chem ? 2999u : 0u)) & MY;
                storm = sx_e | (sy_e << 10) | (mode << 20);
            }
        }
    }
    if (flat < 128u) update_source(wb.sources->reefs[flat], reef, 15, flat >> 5, flat & 31u);
    if (flat < 24u) update_source(wb.sources->storms[flat], storm, 35, 4u, flat);
    if (flat != 0u) return;
    bool polar_winter = false;
    bool chaot_heat = false;
    bool chaot_cold = false;
    float sun_phase = 0.62f;
    float tri_precursor_p = 0.0f;
    if (challenge_tier >= 2u) {
        float t_f = float(tick);
        float s3_now = 0.50f * fast_sin(t_f * 0.01570796f) +
                       0.30f * fast_sin(t_f * 0.00971430f + 1.1f) +
                       0.20f * fast_sin(t_f * 0.00599870f + 2.3f);
        float t_n = t_f + 24.0f;
        float s3_next = 0.50f * fast_sin(t_n * 0.01570796f) +
                        0.30f * fast_sin(t_n * 0.00971430f + 1.1f) +
                        0.20f * fast_sin(t_n * 0.00599870f + 2.3f);
        chaot_heat = (s3_now > 0.78f);
        chaot_cold = (s3_now < -0.78f);
        polar_winter = chaot_cold;
        bool pre_heat = (!chaot_heat && s3_next > 0.78f);
        bool pre_cold = (!chaot_cold && s3_next < -0.78f);
        if (chaot_heat) sun_phase = 1.34f;
        else if (chaot_cold) sun_phase = 0.02f;
        else sun_phase = clampf(0.28f + 0.84f * s3_now + (pre_heat ? 0.14f : (pre_cold ? -0.10f : 0.0f)), 0.02f, 1.24f);
        if ((pre_heat || pre_cold) && ((tick & 3u) == 0u)) {
            tri_precursor_p = pre_heat ? 1.20f : 0.95f; // Distinct Syzygy solar-crack vs Cryo-Eclipse glacial barometric precursor!
        }
    } else {
        polar_winter = (challenge_tier >= 1u) && ((tick % 720u) >= 584u);
        float sun_wave = fast_sin(float(tick) * 0.01570796f);
        sun_phase = polar_winter ? 0.02f
                                 : ((challenge_tier >= 1u) ? clampf(0.40f + 0.72f * sun_wave, 0.02f, 1.14f)
                                                           : (0.62f + 0.36f * sun_wave));
    }
    wb.sources->sunlight = sun_phase;
    wb.sources->winter = polar_winter;
    wb.sources->heat = chaot_heat;
    wb.sources->cold = chaot_cold;
    wb.sources->precursor = tri_precursor_p;
    wb.sources->tidal_scale = 0.018f * (0.65f + 0.35f * fast_cos(float(tick) * 0.0045f));
}

// ---------------------------------------------------------------------------
// Copy whole aligned row segments from global memory into the stencil tile.
template<u32 Bytes>
AX_FN void stage_ocean_chunk(void *tile, const void *field) {
    u32 shared_address;
    asm("{ .reg .u64 s; cvta.to.shared.u64 s, %1; cvt.u32.u64 %0, s; }" : "=r"(shared_address) : "l"(tile));
    asm volatile("cp.async.ca.shared.global [%0], [%1], %2;" ::
                 "r"(shared_address), "l"(field), "n"(Bytes) : "memory");
}

AX_FN void world_step_tile(WorldBuffers wb, u32 tick) {
    u32 W = wb.w, H = wb.h, MX = wb.mask_x, MY = wb.mask_y, SY = wb.shift_y;
    u32 challenge_tier = wb.challenge_tier;
    i32 HW = i32(W >> 1), HH = i32(H >> 1);
    u32 lx = tid_x(), ly = tid_y(), flat = ly * OCEAN_TILE_W + lx;
    u32 x0 = cta_x() * OCEAN_TILE_W, y0 = cta_y() * OCEAN_TILE_H;
    u32 gx = x0 + lx, gy = y0 + ly, idx = (gy << SY) | gx;

    constexpr u32 pad = 4u, pitch = OCEAN_TILE_W + 2u * pad, rows = OCEAN_TILE_H + 2u;
    alignas(16) __attribute__((shared)) u32 s_wt[rows][pitch], s_flow[rows][pitch];
    alignas(16) __attribute__((shared)) u64 s_ch[rows][pitch], s_ac[rows][pitch];
    alignas(16) __attribute__((shared)) float s_ter[rows][pitch];
    alignas(16) __attribute__((shared)) u8 s_mat[rows][pitch];

    // The first and last rows are the y halo. Pad the x halo to align each
    // four-cell copy of a 32-bit field and each two-cell copy of a 64-bit field.
    auto source = [&](u32 row, u32 col) { return (((y0 + row - 1u) & MY) << SY) | (x0 + col); };
    for (u32 k = flat; k < rows * (OCEAN_TILE_W / 4u); k += OCEAN_TILE_W * OCEAN_TILE_H) {
        u32 row = k / (OCEAN_TILE_W / 4u), col = (k % (OCEAN_TILE_W / 4u)) * 4u;
        u32 i = source(row, col);
        stage_ocean_chunk<16>(&s_ter[row][pad + col], wb.terrain + i);
        stage_ocean_chunk<16>(&s_wt[row][pad + col], wb.wt + i);
        stage_ocean_chunk<16>(&s_flow[row][pad + col], wb.flow + i);
        stage_ocean_chunk<4>(&s_mat[row][pad + col], wb.material + i);
    }
    for (u32 k = flat; k < rows * (OCEAN_TILE_W / 2u); k += OCEAN_TILE_W * OCEAN_TILE_H) {
        u32 row = k / (OCEAN_TILE_W / 2u), col = (k % (OCEAN_TILE_W / 2u)) * 2u;
        u32 i = source(row, col);
        stage_ocean_chunk<16>(&s_ch[row][pad + col], wb.chem + i);
        stage_ocean_chunk<16>(&s_ac[row][pad + col], wb.acoust + i);
    }
    asm volatile("cp.async.commit_group;" ::: "memory");
    if (flat < 2u * OCEAN_TILE_H) {
        bool right = flat >= OCEAN_TILE_H;
        u32 row = flat % OCEAN_TILE_H, col = right ? pad + OCEAN_TILE_W : pad - 1u;
        u32 x = right ? x0 + OCEAN_TILE_W : x0 - 1u;
        u32 i = ((y0 + row) << SY) | (x & MX);
        s_ter[row + 1u][col] = ld_nc_f32(wb.terrain + i);
        s_wt[row + 1u][col] = ld_nc_u32(wb.wt + i);
        s_flow[row + 1u][col] = ld_nc_u32(wb.flow + i);
        s_mat[row + 1u][col] = ld_nc_u8(wb.material + i);
        s_ch[row + 1u][col] = ld_nc_u64(wb.chem + i);
        s_ac[row + 1u][col] = ld_nc_u64(wb.acoust + i);
    }
    asm volatile("cp.async.wait_group 0;" ::: "memory");
    sync_block();

    u32 sx = lx + pad, sy = ly + 1u;
    u32 bloom_phase = bloom_phase_at(wb, gx, gy);
    u32 source_tile = (gy >> 4) * (W >> 4) + (gx >> 4);
    const u32 *source_mask = wb.source_masks + source_tile * 5u;
    u8 mat = s_mat[sy][sx];
    float ter = s_ter[sy][sx];
    float w = 0.0f, tc = 0.0f;
    unpack_h2(s_wt[sy][sx], w, tc);
    float h_surf = ter + w;
    bool is_wall = (mat == MAT_POLYMER || ter > 3.6f);

    // Count nearby built polymer walls (real physical thermal insulation & toxic shelter!)
    u32 wall_nbrs = (s_mat[sy][sx - 1u] == MAT_POLYMER ? 1u : 0u) +
                    (s_mat[sy][sx + 1u] == MAT_POLYMER ? 1u : 0u) +
                    (s_mat[sy - 1u][sx] == MAT_POLYMER ? 1u : 0u) +
                    (s_mat[sy + 1u][sx] == MAT_POLYMER ? 1u : 0u);
    float shelter_f = clampf(float(wall_nbrs) * 0.25f, 0.0f, 0.85f);

    // 1. Shallow-Water Hydrodynamics + Planetary Tidal Gyre Currents (Sweeps nutrients/prey into built fish-weirs!)
    float wL_h = 0.0f, tL = 0.0f, wR_h = 0.0f, tR = 0.0f, wU_h = 0.0f, tU = 0.0f, wD_h = 0.0f, tD = 0.0f;
    unpack_h2(s_wt[sy][sx - 1u], wL_h, tL);
    unpack_h2(s_wt[sy][sx + 1u], wR_h, tR);
    unpack_h2(s_wt[sy - 1u][sx], wU_h, tU);
    unpack_h2(s_wt[sy + 1u][sx], wD_h, tD);
    float HL = s_ter[sy][sx - 1u] + wL_h;
    float HR = s_ter[sy][sx + 1u] + wR_h;
    float HU = s_ter[sy - 1u][sx] + wU_h;
    float HD = s_ter[sy + 1u][sx] + wD_h;
    float dHdx = 0.5f * (HR - HL);
    float dHdy = 0.5f * (HD - HU);
    // Supported oceans are square powers of two. Scaling the exponent gives exactly 2*pi/width.
    float radians_per_tile = __builtin_bit_cast(float, __builtin_bit_cast(u32, 6.2831853f) - (SY << 23u));
    float gx_rad = float(gx) * radians_per_tile;
    float gy_rad = float(gy) * radians_per_tile;
    float gyre_x = (w > 0.55f && !is_wall) ? (fast_sin(gy_rad * 2.0f) * wb.sources->tidal_scale) : 0.0f;
    float gyre_y = (w > 0.55f && !is_wall) ? (fast_cos(gx_rad * 2.0f) * wb.sources->tidal_scale) : 0.0f;
    float vx_old = 0.0f, vy_old = 0.0f;
    unpack_h2(s_flow[sy][sx], vx_old, vy_old);
    float vx = vx_old * 0.88f - 0.16f * dHdx + gyre_x;
    float vy = vy_old * 0.88f - 0.16f * dHdy + gyre_y;
    if (is_wall) { vx *= 0.12f; vy *= 0.12f; }
    vx = clampf(vx, -0.65f, 0.65f);
    vy = clampf(vy, -0.65f, 0.65f);
    wb.flow_next[idx] = pack_h2(vx, vy);

    // Equal and opposite face fluxes cannot drain a dry neighbor. Evaporation
    // enters a finite vapor reservoir that condenses back onto the surface.
    auto water_flux = [&](float head, float available, u8 neighbor) {
        if (mat == MAT_POLYMER || neighbor == MAT_POLYMER) return 0.0f;
        return clampf(0.12f * (head - h_surf), -0.24f * w, 0.24f * available);
    };
    float w_new = w + water_flux(HL, wL_h, s_mat[sy][sx - 1u]) + water_flux(HR, wR_h, s_mat[sy][sx + 1u])
                    + water_flux(HU, wU_h, s_mat[sy - 1u][sx]) + water_flux(HD, wD_h, s_mat[sy + 1u][sx]);
    float vapor = wb.vapor[idx];
    float evaporation = 0.0012f * w_new * clampf(tc, 0.0f, 1.25f);
    float rain = vapor * clampf(0.012f * (1.25f - tc), 0.0f, 1.0f);
    w_new += rain - evaporation;
    vapor += evaporation - rain;

    // 2. Real Planetary Circadian Cycles + Three-Body (Trisolaran) Aperiodic Stable vs Chaotic Eras!
    // - Challenge 0/1: Smooth circadian day/night + periodic polar winters for early sensory-motor evolution.
    // - Challenge >= 2: 3 incommensurate solar orbital frequencies (Trisolaris!) produce genuinely aperiodic
    //   Stable Eras (~85%) punctuated by unpredictable Scorching Syzygies & Cryo-Eclipses (~15%), each preceded
    //   by a real 24-tick optical + barometric acoustic precursor -> selects predictive memory, shelters & torpor over brawn!
    const auto &forcing = *wb.sources;
    bool polar_winter = forcing.winter != 0u;
    bool chaot_heat = forcing.heat != 0u, chaot_cold = forcing.cold != 0u;
    float sun_phase = forcing.sunlight;
    float tri_precursor_p = ((gx & 7u) == 4u && (gy & 7u) == 4u) ? forcing.precursor : 0.0f;

    // Deep abyssal trenches (Midnight Zone: ter < 0.85, w > 1.35) absorb sunlight to permanent pitch darkness!
    bool abyss_tile = (ter < 0.85f && w > 1.35f && mat == MAT_LOAM);
    float east_h = s_ter[sy][sx + 1u];
    float shadow = clampf((east_h - ter) * 0.45f, 0.0f, 0.70f);
    float water_atten = abyss_tile ? 0.04f : clampf(1.0f - 0.16f * w, 0.40f, 1.0f);
    float prev_bio = clampf(ld_nc_f16(wb.light + idx) - sun_phase, 0.0f, 1.2f) * (abyss_tile ? 0.25f : 0.45f);
    float beacon_glow = (mat == MAT_CATALYST) ? ((sun_phase < 0.12f) ? 0.08f : 0.26f)
                                              : ((mat == MAT_VENT) ? 0.32f : 0.0f); // Thermal vent incandescence / chemoluminescence in darkness!
    float light_val = clampf(sun_phase * (1.0f - shadow) * water_atten + prev_bio + beacon_glow, 0.02f, 2.0f);

    // 3. Thermal Conduction + Multi-Tile Functional Thermal Kilns, Solar Collectors & Polymer Insulation!
    // - MAT_ORE conducts heat fast (0.22f); MAT_POLYMER insulates (0.03f); MAT_CATALYST absorbs solar flux!
    // - Concave polymer enclosure (wall_nbrs >= 2) around warm/catalytic/ore core acts as an insulated Thermal Kiln!
    float lap_t = tL + tR + tU + tD - 4.0f * tc;
    bool in_kiln = (wall_nbrs >= 1u) && !is_wall && (mat == MAT_CATALYST || mat == MAT_ORE || tc > 0.52f);
    float cond_k = is_wall ? 0.03f : ((mat == MAT_ORE ? 0.22f : 0.14f) * (1.0f - 0.55f * shelter_f));
    float heat_depth_buf = clampf(w * 0.10f, 0.0f, 0.16f);
    float night_amb = chaot_heat ? clampf(0.70f - heat_depth_buf - shelter_f * 0.22f, 0.44f, 0.70f)
                                 : (polar_winter ? (0.23f + shelter_f * 0.17f)
                                                 : ((challenge_tier >= 1u) ? (0.24f + 0.24f * clampf(sun_phase, 0.0f, 1.1f)) : 0.38f));
    if (abyss_tile) night_amb = clampf(night_amb - 0.14f, 0.12f, 0.48f);
    float solar_col = (mat == MAT_CATALYST && w < 1.2f) ? (0.010f * light_val) : 0.0f;
    float kiln_heat = (in_kiln && (wall_nbrs >= 2u || mat == MAT_CATALYST || mat == MAT_ORE)) ? 0.014f : 0.0f;
    float cool_k = (chaot_heat ? 0.013f : 0.009f) * (1.0f - 0.65f * shelter_f) * (in_kiln ? 0.35f : 1.0f);
    float heat_flux = cond_k * lap_t + 0.005f * (light_val - 0.40f) + solar_col + kiln_heat - cool_k * (tc - night_amb);
    float t_new = tc + heat_flux / (1.0f + 4.0f * w);
    if (mat == MAT_VENT) t_new = 0.94f;
    float t_out = clampf(t_new, 0.05f, 1.25f);

    // 4. 4-Species Packed fp16 Advection-Diffusion-Reaction Chemistry (Polymer Walls Physically Block Chem B/C/D!)
    u64 ch_c = s_ch[sy][sx];
    u64 ch_L = s_ch[sy][sx - 1u];
    u64 ch_R = s_ch[sy][sx + 1u];
    u64 ch_U = s_ch[sy - 1u][sx];
    u64 ch_D = s_ch[sy + 1u][sx];
    bool pL = (s_mat[sy][sx - 1u] == MAT_POLYMER);
    bool pR = (s_mat[sy][sx + 1u] == MAT_POLYMER);
    bool pU = (s_mat[sy - 1u][sx] == MAT_POLYMER);
    bool pD = (s_mat[sy + 1u][sx] == MAT_POLYMER);
    // Both tiles use the same previous velocity and the same upwind stock at
    // their common face. The outgoing coefficient stays below one even for D.
    float face_l = 0.05f * (vx_old + f16_to_f32(u16(s_flow[sy][sx - 1u])));
    float face_r = 0.05f * (vx_old + f16_to_f32(u16(s_flow[sy][sx + 1u])));
    float face_u = 0.05f * (vy_old + f16_to_f32(u16(s_flow[sy - 1u][sx] >> 16)));
    float face_d = 0.05f * (vy_old + f16_to_f32(u16(s_flow[sy + 1u][sx] >> 16)));
    auto net_flux = [&](u32 lane, float diff_k, bool blocked) __attribute__((always_inline)) -> float {
        float c0 = h4_lane(ch_c, lane);
        if (blocked && mat == MAT_POLYMER) return 0.0f;
        auto flux = [&](u64 neighbor, float inward, bool wall) __attribute__((always_inline)) -> float {
            float cn = h4_lane(neighbor, lane);
            return blocked && wall ? 0.0f : diff_k * (cn - c0) + inward * (inward >= 0.0f ? cn : c0);
        };
        return (flux(ch_L, face_l, pL) + flux(ch_R, -face_r, pR))
             + (flux(ch_U, face_u, pU) + flux(ch_D, -face_d, pD));
    };

    float fa = net_flux(0u, 0.08f, false), fb = net_flux(1u, 0.07f, true);
    float fc = net_flux(2u, 0.05f, true), fd = net_flux(3u, 0.18f, true);
    float transported = (fa + fb) + (fc + fd);
    float ca = h4_lane(ch_c, 0u) + fa, cb = h4_lane(ch_c, 1u) + fb;
    float cc = h4_lane(ch_c, 2u) + fc, cd = h4_lane(ch_c, 3u) + fd;

    // 256x256..1024x1024 Multi-Biome Archipelago Ecology (True Closed-Mass Mineral -> Nutrient Cycle!):
    float weathering = mat == MAT_ORE && ca < 1.35f ? 0.032f : (mat == MAT_VENT && ca < 1.10f ? 0.015f : 0.0f);

    auto distance_squared = [&](u32 location) {
        i32 dx = i32((gx - (location & 1023u) + u32(HW)) & MX) - HW;
        i32 dy = i32((gy - ((location >> 10u) & 1023u) + u32(HH)) & MY) - HH;
        return dx * dx + dy * dy;
    };
    bool in_reef = false;
    bool in_decoy = false;
    bool in_warm_reef = false;
    bool in_cool_reef = false;
    bool reef_beacon = false;
    bool reef_ripe = false;
    i32 reef_d2 = (W >= 1024u) ? 210 : 145; // Scale-balanced oligotrophic reef oases (~4.0% @ 1024 vs 5.5% @ 512 -> ~50-75% pop occupancy!)
    #pragma unroll
    for (u32 word = 0; word < 4u; ++word) {
        for (u32 mask = source_mask[word]; mask; mask &= mask - 1u) {
            u32 pk = wb.sources->reefs[word * 32u + u32(__builtin_ctz(mask))];
            if (distance_squared(pk) <= reef_d2) {
                u32 fl = pk >> 20;
                if (fl & 1u) reef_beacon = true;
                if (fl & 2u) reef_ripe = true;
                if (fl & 4u) in_warm_reef = true; else in_cool_reef = true;
                if (fl & 8u) in_reef = true; else in_decoy = true;
            }
        }
    }

    if (!polar_winter) {
        if (in_warm_reef && reef_beacon) {
            // Pure reflected sunlight off warm shoal reefs (no artificial night glow — eyes truly go blind in pitch-black night!)
            if (sun_phase >= 0.12f) {
                light_val = clampf(light_val + 0.90f * clampf(sun_phase * 1.15f, 0.0f, 1.0f), 0.05f, 2.0f);
            }
            t_out = clampf(t_out + 0.075f, 0.05f, 1.25f);
        }
        if (in_cool_reef && reef_beacon) {
            light_val += 0.065f; // Light scattered by the mineral plume
            t_out = clampf(t_out - 0.055f, 0.05f, 1.25f);
        }
    } else {
        // Dormant polar winter: reefs go dim & drop to low geothermal trickle (keeps active deep-cortex swimmers alive while rewarding nocturnal prey/pod hunters!)
        reef_beacon = false;
    }
    if (in_decoy && reef_ripe) light_val = clampf(light_val + 0.24f, 0.02f, 2.0f); // Phosphorescent corrosive dinoflagellate bloom visible to TK_EYE!
    wb.light[idx] = f32_to_f16(light_val);

    // Oligotrophic Open Ocean + Nomadic Reef Oases + Cryo-Drought Famine Cycles:
    // - Passive coastal shelves stay truly oligotrophic (0.0105 in C2) so blind/deaf chem grazers CANNOT saturate pop slots!
    // - Fast-shifting nomadic alternating Warm/Cool reef oases stay lush (pp_reef >= 0.60x) -> rewards long-range sight, sonar & learning!
    // - Polar winter / Cryo-Eclipse drops shelf plankton to 0.30x -> rewards prey hunting, tools, caches & shelters!
    float win_shelf = polar_winter ? 0.30f : 1.0f;
    float win_reef = polar_winter ? 0.62f : 1.0f;
    bool is_shelf = (!in_decoy && !abyss_tile && w > 0.25f && ter > 1.18f && ter < 2.12f);
    // Long-lived basins concentrate thousands of units, while individual fluxes can be below 1e-5.
    double sediment = wb.sediment[idx];
    float available;
    asm("cvt.rm.f32.f64 %0, %1;" : "=f"(available) : "d"(sediment));
    float dissolving = in_reef && ca < 1.35f ? 0.095f * win_reef : (is_shelf && ca < 0.72f ? 0.0125f * win_shelf : 0.0f);
    float released = clampf(dissolving + weathering, 0.0f, available);
    ca += released;
    float reef_base = (challenge_tier >= 2u) ? (reef_ripe ? 0.60f : 0.26f) : (reef_ripe ? 0.56f : 0.24f);
    float reef_pk = reef_base * win_reef;
    float shelf_base = (challenge_tier >= 2u) ? 0.0105f : 0.0205f;
    float shelf_pk = is_shelf ? (shelf_base * win_shelf) : 0.0f;
    float photo_k = (in_reef ? reef_pk : shelf_pk) * (polar_winter ? 0.55f : light_val) * clampf(w, 0.0f, 1.5f);
    float d_ab = ca * clampf(photo_k * (1.0f - clampf(cb, 0.0f, 1.0f)), 0.0f, 1.0f);
    ca -= d_ab;
    cb += d_ab;

    float cat_boost = (mat == MAT_CATALYST || mat == MAT_VENT)
                          ? (bloom_phase == 1u ? 0.14f : 0.09f)
                          : (in_reef && reef_ripe ? 0.105f : 0.0004f);
    float therm_gate = (t_new > 0.42f) ? (t_new - 0.32f) : 0.06f;
    float d_abc = clampf(cat_boost * therm_gate * ca * cb * (1.0f - clampf(cc, 0.0f, 1.0f)),
                         0.0f, 2.0f * (ca < cb ? ca : cb));
    ca -= d_abc * 0.5f;
    cb -= d_abc * 0.5f;
    cc += d_abc;

    // Corrosive mimic reef: blind/frozen foraging into the wrong seasonal/hemispheric reef causes severe toxic burn!
    float acid_demand = in_decoy && (reef_ripe || reef_beacon) ? (reef_ripe ? 0.420f : 0.175f) : 0.0f;
    if (bloom_phase == 0u && mat == MAT_VENT) acid_demand += 0.024f;

    // 5. Multi-cell storms overlapping this tile.
    float storm_acoust = 0.0f;
    for (u32 mask = source_mask[4]; mask; mask &= mask - 1u) {
        u32 spk = wb.sources->storms[u32(__builtin_ctz(mask))];
        if (spk == 0u) continue;
        u32 smode = spk >> 20;
        i32 d2 = distance_squared(spk);
        if (smode == 1u && d2 <= 180) {
            storm_acoust = 3.80f;
        } else if (smode == 2u && d2 <= 1220 && !is_wall) {
            float atten = 1.0f - shelter_f * 0.85f;
            acid_demand += (challenge_tier >= 2u ? 0.235f : 0.195f) * atten;
            t_out = clampf(t_out - 0.110f * atten, 0.05f, 1.25f);
        }
    }

    // Hydrodynamic Fish-Weir / Nutrient Catch Basin + 100% Closed-Mass Mineral Remineralization!
    // Open-water plankton remineralizes crisply (keeping reef blooms optically localized -> rewards TK_EYE & built fish-weirs!)
    bool in_weir = (wall_nbrs >= 2u && !is_wall);
    float b_dec = in_weir ? 0.9988f : 0.9956f;
    float c_dec = in_weir ? 0.9990f : 0.9964f;
    float d_dec = 0.9580f;
    float acid = clampf(acid_demand, 0.0f, ca);
    ca -= acid;
    cd += acid;
    float loss_b = cb * (1.0f - b_dec), loss_c = cc * (1.0f - c_dec), loss_d = cd * (1.0f - d_dec);
    cb -= loss_b; cc -= loss_c; cd -= loss_d;
    ca += loss_b + loss_c + loss_d;

    // Reactions redistribute material inside this tile. Only the signed face
    // fluxes change its total. Settle the measured change in dissolved stocks
    // once, avoiding four biased small additions to a much larger bed.
    auto dissolved = [](float amount) __attribute__((always_inline)) -> u16 {
        u16 bits;
        float capped = clampf(amount, 0.0f, 2.0f);
        asm("cvt.rz.f16.f32 %0, %1;" : "=h"(bits) : "f"(capped));
        return bits;
    };
    u16 ha = dissolved(ca), hb = dissolved(cb), hc = dissolved(cc), hd = dissolved(cd);
    float ab = (h4_lane(ch_c, 0u) - f16_to_f32(ha)) + (h4_lane(ch_c, 1u) - f16_to_f32(hb));
    float cd_change = (h4_lane(ch_c, 2u) - f16_to_f32(hc)) + (h4_lane(ch_c, 3u) - f16_to_f32(hd));
    double bed = sediment + double(transported + (ab + cd_change));
    u16 liquid;
    asm("cvt.rz.f16.f32 %0, %1;" : "=h"(liquid) : "f"(w_new));
    wb.vapor[idx] = vapor + (w_new - f16_to_f32(liquid));
    wb.wt_next[idx] = u32(liquid) | (u32(f32_to_f16(t_out)) << 16);
    wb.chem_next[idx] = u64(ha) | (u64(hb) << 16) | (u64(hc) << 32) | (u64(hd) << 48);
    wb.sediment[idx] = bed > 0.0 ? bed : 0.0;

    // 6. Pure Physical 2D Damped Acoustic Wave Equations (4 Packed fp16 Wavefields: p, v0, v1, v2 — ZERO Semantic Scripts!)
    wb.tile_obj_id_next[idx] = 0u;
    if (is_wall) {
        wb.acoust_prev[idx] = 0ull;
        return;
    }
    bool wL = (s_ter[sy][sx - 1u] > 3.6f || s_mat[sy][sx - 1u] == MAT_POLYMER);
    bool wR = (s_ter[sy][sx + 1u] > 3.6f || s_mat[sy][sx + 1u] == MAT_POLYMER);
    bool wU = (s_ter[sy - 1u][sx] > 3.6f || s_mat[sy - 1u][sx] == MAT_POLYMER);
    bool wD = (s_ter[sy + 1u][sx] > 3.6f || s_mat[sy + 1u][sx] == MAT_POLYMER);
    u64 ac_c = s_ac[sy][sx];
    u64 ac_p = ld_nc_u64(wb.acoust_prev + idx);
    u64 ac_L = wL ? ac_c : s_ac[sy][sx - 1u];
    u64 ac_R = wR ? ac_c : s_ac[sy][sx + 1u];
    u64 ac_U = wU ? ac_c : s_ac[sy - 1u][sx];
    u64 ac_D = wD ? ac_c : s_ac[sy + 1u][sx];
    // A silent neighborhood with a zero previous sample stays silent, including after a buffer swap.
    if (!(ac_c | ac_p | ac_L | ac_R | ac_U | ac_D) && storm_acoust == 0.0f && tri_precursor_p == 0.0f) return;
    auto step_band = [&](u32 lane, float c1, float c2, float cl, float src_add, float &c0_out) __attribute__((always_inline)) -> float {
        float c0 = h4_lane(ac_c, lane);
        c0_out = c0;
        float cp = h4_lane(ac_p, lane);
        float lap = h4_lane(ac_L, lane) +
                    h4_lane(ac_R, lane) +
                    h4_lane(ac_U, lane) +
                    h4_lane(ac_D, lane) - 4.0f * c0;
        return clampf((c1 * c0 - c2 * cp) + cl * lap + src_add, -2.5f, 2.5f);
    };
    // Thorp/Stokes frequency-dependent SOFAR ocean wave propagation (alpha ~ f^2) + shallow-water benthic friction!
    // Deep water (w>=0.85) preserves long-range SOFAR acoustics (~35-45t); shallow sunlit shoals (w<0.85) damp
    // acoustic waves via bottom friction so vision (sunlit shoals) & acoustics (deep/dark) fill distinct niches!
    float sd = (w < 0.85f) ? clampf((0.85f - w) * 0.22f, 0.0f, 0.14f) : 0.0f;
    float ap0, av00, av10, av20;
    float ap_next  = step_band(0u, 1.930f - sd, 0.942f - sd, 0.38f, storm_acoust + tri_precursor_p, ap0);
    float av0_next = step_band(1u, 1.976f - sd, 0.980f - sd, 0.44f, 0.0f, av00);
    float av1_next = step_band(2u, 1.922f - sd, 0.934f - sd, 0.36f, 0.0f, av10);
    float av2_next = step_band(3u, 1.958f - sd, 0.964f - sd, 0.40f, 0.0f, av20);
    if (wL || wR || wU || wD) {
        // Pure wavelength-dependent wall scattering: short-wave v1 & mid-wave v2 reflect off cliffs/walls into pressure p!
        if (fabsf_dev(av10) > 0.06f) ap_next = clampf(ap_next + av10 * 0.48f, -2.5f, 2.5f);
        if (fabsf_dev(av20) > 0.08f) ap_next = clampf(ap_next + av20 * 0.30f, -2.5f, 2.5f);
    }
    wb.acoust_prev[idx] = pack_h4(ap_next, av0_next, av1_next, av2_next);
}

// ---------------------------------------------------------------------------
// Persistent Physical World Objects & Reactive Evasive Prey Step!
//   - Slots 0..383   : Sparse giant cooperative nutrient pods (OBJ_POD -> OBJ_FUEL, 36 ATP feast!)
//   - Slots 384..767 : Fast shy bioluminescent gliders (OBJ_PREY, 24 ATP — flees noisy approaches!)
//   - Slots 768..1023: Chipped carryable mineral anvil stones (OBJ_STONE!)
// ---------------------------------------------------------------------------
AX_FN void world_step_objects(WorldBuffers wb, const CreatureState *creatures, SimCounters *ctr,
                              u32 pop_n, u32 tick, u32 seed, u32 shift_chem) {
    u32 oid = cta_x() * ntid_x() + tid_x();
    if (oid >= wb.max_objects) return;
    u32 W = wb.w, H = wb.h, MX = wb.mask_x, MY = wb.mask_y, SY = wb.shift_y;
    float WF = float(W), HF = float(H);
    u32 n_reefs = min_u32(wb.num_reefs ? wb.num_reefs : 16u, 128u);
    u32 half_reefs = max_u32(1u, n_reefs >> 1);
    u32 s_pod = (wb.max_objects * 6u) >> 5;   // 192 @ 1024, 768 @ 4096
    u32 s_mega = (wb.max_objects * 10u) >> 5; // 320 @ 1024, 1280 @ 4096
    u32 s_prey = (wb.max_objects * 18u) >> 5; // 576 @ 1024, 2304 @ 4096
    u32 s_apex = (wb.max_objects * 21u) >> 5; // 672 @ 1024, 2688 @ 4096 (50% stronger predator presence; rest = OBJ_STONE!)
    WorldObject &ob = wb.objects[oid];
    // A drop becomes visible at its new coordinates when this phase rebuilds the tile map.
    if (ob.carrier_id == RESERVED_OBJECT_OWNER) ob.carrier_id = INVALID_OBJ;

    float impact = wb.object_impulse[oid];
    wb.object_impulse[oid] = 0.0f;
    if (impact > 0.0f && ob.carrier_id == INVALID_OBJ && (ob.kind == OBJ_PREY || ob.kind == OBJ_APEX)) {
        ob.vx = ob.vy = 0.0f;
        ob.integrity -= impact;
        if (ob.kind == OBJ_PREY && ob.integrity <= 0.25f) {
            ob.kind = OBJ_FUEL; ob.age = 0u; ob.flags |= 1u;
        }
    }

    if (ob.kind == OBJ_NONE) {
        ob.solid_material = 0.0f;
        if (ob.carrier_id != INVALID_OBJ) ob.carrier_id = INVALID_OBJ; // Ensure freshly zeroed slots match CAS!
        if (oid < s_pod && ((tick + oid * 17u) & 63u) == 0u) {
            u32 r = mix(seed ^ (tick * 0x9e3779b9u) ^ (oid * 0x85ebca6bu));
            u32 bloom_phase = ((tick / 180u) ^ shift_chem) & 1u;
            u32 rf = ((r % half_reefs) * 2u) + (bloom_phase & 1u);
            u32 reef_epoch = (tick + rf * 59u) / 300u;
            u32 rx = mix(seed + reef_epoch * 1993u + rf * 4099u + (shift_chem ? 7717u : 0u)) & MX;
            u32 ry = mix(seed + reef_epoch * 3571u + rf * 7919u + (shift_chem ? 2203u : 0u)) & MY;
            u32 px = u32((i32(rx) + i32((r >> 8) % 19u) - 9) & i32(MX));
            u32 py = u32((i32(ry) + i32((r >> 16) % 19u) - 9) & i32(MY));
            u32 pidx = (py << SY) | px;
            if (ld_temp(wb.wt, pidx) < 0.56f && wb.material[pidx] != MAT_VENT && wb.material[pidx] != MAT_CATALYST) {
                ob.x = float(px) + 0.5f; ob.y = float(py) + 0.5f;
                ob.vx = 0.0f; ob.vy = 0.0f;
                ob.energy = FOOD_ATP_PER_UNIT * take_chem(wb.chem, pidx, 1u, 0.25f);
                if (ob.energy <= 0.0f) return;
                ob.kind = OBJ_POD;
                ob.integrity = 1.65f;
                ob.carrier_id = INVALID_OBJ;
                ob.age = 0u;
                ob.flags = 0u;
                ob.hardness = 110u; ob.thermal_cond = 90u; ob.buoyancy = 115u; ob.sharpness = 0u;
                ob.bond_count = 0u; ob.trigger_mode = 0u; ob.signal_band = 0u; ob.creator_lin = 0u;
            }
        } else if (oid >= s_pod && oid < s_mega && ((tick + oid * 19u) & 63u) == 0u) {
            u32 r = mix(seed ^ (tick * 0x517cc1b7u) ^ (oid * 0x9e3779b9u));
            u32 px = 0u, py = 0u;
            bool abyss_slot = ((oid % 3u) == 0u);
            if (abyss_slot) {
                // Deep Midnight-Zone abyssal trenches naturally hold calcified 340 ATP treasure vaults!
                px = r & MX;
                py = (r >> 10) & MY;
            } else {
                u32 bloom_phase = ((tick / 180u) ^ shift_chem) & 1u;
                u32 rf = ((r % half_reefs) * 2u) + (bloom_phase & 1u);
                u32 reef_epoch = (tick + rf * 59u) / 300u;
                u32 rx = mix(seed + reef_epoch * 1993u + rf * 4099u + (shift_chem ? 7717u : 0u)) & MX;
                u32 ry = mix(seed + reef_epoch * 3571u + rf * 7919u + (shift_chem ? 2203u : 0u)) & MY;
                px = u32((i32(rx) + i32((r >> 8) % 17u) - 8) & i32(MX));
                py = u32((i32(ry) + i32((r >> 16) % 17u) - 8) & i32(MY));
            }
            u32 pidx = (py << SY) | px;
            float pw_m = 0.0f, pt_m = 0.0f;
            ld_wt(wb.wt, pidx, pw_m, pt_m);
            bool biome_ok = abyss_slot ? (wb.terrain[pidx] < 0.90f && pw_m > 1.25f) : true;
            if (biome_ok && pt_m < 0.56f && wb.material[pidx] != MAT_VENT && wb.material[pidx] != MAT_CATALYST) {
                ob.x = float(px) + 0.5f; ob.y = float(py) + 0.5f;
                ob.vx = 0.0f; ob.vy = 0.0f;
                ob.energy = FOOD_ATP_PER_UNIT * take_chem(wb.chem, pidx, 1u, 0.25f);
                if (ob.energy <= 0.0f) return;
                ob.kind = OBJ_MEGAPOD;
                ob.integrity = 3.60f;
                ob.carrier_id = INVALID_OBJ;
                ob.age = 0u;
                ob.flags = u16((((oid % 3u) & 3u) << 4) | ((oid & 1u) << 6));
                ob.hardness = 220u; ob.thermal_cond = 80u; ob.buoyancy = 40u; ob.sharpness = 0u;
                ob.bond_count = 0u; ob.trigger_mode = 0u; ob.signal_band = u8(oid % 3u); ob.creator_lin = 0u;
            }
        } else if (oid >= s_mega && oid < s_prey && ((tick + oid * 23u) & 31u) == 0u) {
            u32 r = mix(seed ^ (tick * 0x85ebca6bu) ^ (oid * 0x27d4eb2du));
            u32 px = r & MX;
            u32 py = (r >> 10) & MY;
            u32 pidx = (py << SY) | px;
            if (ld_water(wb.wt, pidx) > 0.30f && ld_chem_lane(wb.chem, pidx, 3u) < 0.15f && wb.terrain[pidx] < 2.6f) {
                ob.x = float(px) + 0.5f; ob.y = float(py) + 0.5f;
                ob.vx = 0.0f; ob.vy = 0.0f;
                ob.energy = FOOD_ATP_PER_UNIT * take_chem(wb.chem, pidx, 1u, 0.25f);
                if (ob.energy <= 0.0f) return;
                ob.kind = OBJ_PREY;
                ob.integrity = 1.0f;
                ob.carrier_id = INVALID_OBJ;
                ob.age = 0u;
                ob.flags = u16((oid & 1u) ? 8u : 0u);
                ob.hardness = 40u; ob.thermal_cond = 100u; ob.buoyancy = 150u; ob.sharpness = 0u;
                ob.bond_count = 0u; ob.trigger_mode = 0u; ob.signal_band = 0u; ob.creator_lin = 0u;
            }
        } else if (oid >= s_prey && oid < s_apex && ((tick + oid * 29u) & 127u) == 0u) {
            u32 r = mix(seed ^ (tick * 0x27d4eb2du) ^ (oid * 0x9e3779b9u));
            u32 px = r & MX;
            u32 py = (r >> 10) & MY;
            u32 pidx = (py << SY) | px;
            if (ld_water(wb.wt, pidx) > 0.25f && wb.terrain[pidx] < 2.5f && wb.material[pidx] != MAT_POLYMER) {
                ob.x = float(px) + 0.5f; ob.y = float(py) + 0.5f;
                ob.vx = 0.0f; ob.vy = 0.0f;
                ob.energy = FOOD_ATP_PER_UNIT * take_chem(wb.chem, pidx, 1u, 0.25f);
                if (ob.energy <= 0.0f) return;
                ob.kind = OBJ_APEX;
                ob.integrity = 2.20f;
                ob.carrier_id = INVALID_OBJ;
                ob.age = 0u;
                ob.flags = 0u;
                ob.hardness = 180u; ob.thermal_cond = 90u; ob.buoyancy = 130u; ob.sharpness = 160u;
                ob.bond_count = 0u; ob.trigger_mode = 0u; ob.signal_band = 1u; ob.creator_lin = 0u;
            }
        } else if (oid >= s_apex && oid < s_apex + (wb.max_objects >> 4) && ((tick + oid * 31u) & 63u) == 0u) {
            // Natural Geological Weathering: loose raw cobbles (OBJ_STONE) weather off rocky MAT_ORE outcrops & reefs!
            u32 r = mix(seed ^ (tick * 0x9e3779b9u) ^ (oid * 0x517cc1b7u));
            u32 px = r & MX;
            u32 py = (r >> 10) & MY;
            u32 pidx = (py << SY) | px;
            if (wb.material[pidx] == MAT_ORE || (wb.terrain[pidx] > 1.55f && wb.terrain[pidx] < 2.75f && ld_water(wb.wt, pidx) > 0.2f)) {
                float fragment = take_sediment(wb.sediment + pidx, 0.0625f);
                if (fragment <= 0.0f) return;
                ob.solid_material = fragment;
                ob.x = float(px) + 0.5f; ob.y = float(py) + 0.5f;
                ob.vx = 0.0f; ob.vy = 0.0f;
                ob.kind = OBJ_STONE;
                ob.energy = 0.0f;
                ob.integrity = 1.0f;
                ob.carrier_id = INVALID_OBJ;
                ob.age = 0u;
                ob.flags = 0u;
                ob.hardness = 105u; ob.thermal_cond = 170u; ob.buoyancy = 35u; ob.sharpness = 45u;
                ob.bond_count = 0u; ob.trigger_mode = 0u; ob.signal_band = 0u; ob.creator_lin = 0u;
            }
        }
        return;
    }

    ++ob.age;
    // If carried by a living creature, follow carrier position; mark handled (flags |= 1)!
    if (ob.carrier_id != INVALID_OBJ) {
        if (ob.carrier_id < pop_n && creatures[ob.carrier_id].alive == 1u && creatures[ob.carrier_id].carried_obj == oid) {
            ob.x = creatures[ob.carrier_id].x;
            ob.y = creatures[ob.carrier_id].y;
            ob.vx = creatures[ob.carrier_id].vx;
            ob.vy = creatures[ob.carrier_id].vy;
            ob.flags |= 1u;
        } else {
            ob.carrier_id = INVALID_OBJ;
        }
    } else if (ob.kind == OBJ_PREY) {
        // True 360° (8-Directional Cardinal + Diagonal) Alert Prey Evasion — ZERO diagonal blind spots for blind Roombas!
        i32 ix = i32(ob.x + WF * 2.0f) & i32(MX);
        i32 iy = i32(ob.y + HF * 2.0f) & i32(MY);
        u32 idx = (u32(iy) << SY) | u32(ix);
        float fx_ev = 0.0f, fy_ev = 0.0f;
        auto threat_at = [&](u32 wi) -> float {
            return float(ld_nc_u32(wb.cell_occ + wi)) + fabsf_dev(ld_acoust_lane(wb.acoust, wi, 0u)) * 3.4f;
        };
        #pragma unroll
        for (i32 d = 1; d <= 5; ++d) {
            float wt = (d == 1) ? 1.85f : (d == 2 ? 1.28f : (d == 3 ? 0.82f : (d == 4 ? 0.52f : 0.32f)));
            u32 iL = (u32(iy) << SY) | u32((ix - d) & i32(MX));
            u32 iR = (u32(iy) << SY) | u32((ix + d) & i32(MX));
            u32 iU = (u32((iy - d) & i32(MY)) << SY) | u32(ix);
            u32 iD = (u32((iy + d) & i32(MY)) << SY) | u32(ix);
            fx_ev += wt * (threat_at(iL) - threat_at(iR));
            fy_ev += wt * (threat_at(iU) - threat_at(iD));
            if (d <= 3) {
                float dwt = wt * 0.707f;
                u32 iUL = (u32((iy - d) & i32(MY)) << SY) | u32((ix - d) & i32(MX));
                u32 iUR = (u32((iy - d) & i32(MY)) << SY) | u32((ix + d) & i32(MX));
                u32 iDL = (u32((iy + d) & i32(MY)) << SY) | u32((ix - d) & i32(MX));
                u32 iDR = (u32((iy + d) & i32(MY)) << SY) | u32((ix + d) & i32(MX));
                float tUL = threat_at(iUL), tUR = threat_at(iUR), tDL = threat_at(iDL), tDR = threat_at(iDR);
                fx_ev += dwt * ((tUL + tDL) - (tUR + tDR));
                fy_ev += dwt * ((tUL + tUR) - (tDL + tDR));
            }
        }
        u32 fL = (u32(iy) << SY) | u32((ix - 3) & i32(MX));
        u32 fR = (u32(iy) << SY) | u32((ix + 3) & i32(MX));
        u32 fU = (u32((iy - 3) & i32(MY)) << SY) | u32(ix);
        u32 fD = (u32((iy + 3) & i32(MY)) << SY) | u32(ix);
        float fx = fx_ev * 0.85f + (ld_chem_lane(wb.chem, fR, 1u) - ld_chem_lane(wb.chem, fL, 1u)) * 0.18f;
        float fy = fy_ev * 0.85f + (ld_chem_lane(wb.chem, fD, 1u) - ld_chem_lane(wb.chem, fU, 1u)) * 0.18f;
        u32 rr = mix(seed ^ (tick * 31337u) ^ (oid * 997u));
        fx += (float(i32(rr & 255u) - 128) * 0.0014f);
        fy += (float(i32((rr >> 8) & 255u) - 128) * 0.0014f);
        float cur_vx = 0.0f, cur_vy = 0.0f;
        ld_flow(wb.flow, idx, cur_vx, cur_vy);
        ob.vx = clampf(ob.vx * 0.72f + fx + cur_vx * 0.12f, -1.95f, 1.95f);
        ob.vy = clampf(ob.vy * 0.72f + fy + cur_vy * 0.12f, -1.95f, 1.95f);
        // Pure physical swimming wake + deep-sea bioluminescence & morph fin-beat resonance:
        // - In daylight: silent laminar gliding (spotted visually by TK_EYE!)
        // - In darkness: localized bioluminescence (+0.42 photons so TK_EYE still discriminates warm vs cool morphs in Cryo-Eclipses!)
        //   + physical turbulent wake (p=0.55) + morph-distinct fin-beat resonance (warm->v0, cool->v1) so ears ALSO discriminate morphs!
        float l_here = ld_nc_f16(wb.light + idx);
        bool dark_now = (l_here < 0.14f);
        if (dark_now) atomic_add_f16(&wb.light[idx], 0.42f);
        if ((dark_now || (tick & 1u) == 0u) && (fabsf_dev(ob.vx) + fabsf_dev(ob.vy)) > 0.10f) {
            float wake_amp = dark_now ? 0.55f : ((l_here >= 0.24f) ? 0.0f : 0.25f);
            if (wake_amp > 0.0f) atomic_add_acoust(wb.acoust, idx, 0u, wake_amp);
            if (dark_now && ((tick + oid) & 1u) == 0u) {
                u32 m_band = ((ob.flags & 8u) == 0u) ? 1u : 2u; // Warm morph -> v0 (lane 1), Cool morph -> v1 (lane 2)
                atomic_add_acoust(wb.acoust, idx, m_band, 0.36f);
            }
        }
        float nx = ob.x + ob.vx;
        float ny = ob.y + ob.vy;
        if (nx < 0.0f) nx += WF;
        if (nx >= WF) nx -= WF;
        if (ny < 0.0f) ny += HF;
        if (ny >= HF) ny -= HF;
        u32 nidx = (u32(i32(ny) & i32(MY)) << SY) | u32(i32(nx) & i32(MX));
        if (wb.terrain[nidx] > 3.2f || wb.material[nidx] == MAT_POLYMER) {
            ob.vx = -ob.vx * 0.5f; ob.vy = -ob.vy * 0.5f; // Cornered against a built polymer weir or cliff!
        } else {
            ob.x = nx; ob.y = ny;
        }
    } else if (ob.kind == OBJ_APEX) {
        // True 360° (8-Directional Cardinal + Diagonal) Physical Apex Predator: hunts blind swimmers day & night!
        i32 ix = i32(ob.x + WF * 2.0f) & i32(MX);
        i32 iy = i32(ob.y + HF * 2.0f) & i32(MY);
        u32 idx = (u32(iy) << SY) | u32(ix);
        float px_tr = 0.0f, py_tr = 0.0f;
        u32 crowd = ld_nc_u32(wb.cell_occ + idx);
        auto sig_at = [&](u32 wi) -> float {
            u64 ac = ld_nc_u64(wb.acoust + wi);
            return fabsf_dev(h4_lane(ac, 0u)) * 0.55f +
                   (fabsf_dev(h4_lane(ac, 1u)) + fabsf_dev(h4_lane(ac, 2u)) +
                    fabsf_dev(h4_lane(ac, 3u))) * 0.75f; // Predator eavesdropping prunes meaningless vocal chatter!
        };
        #pragma unroll
        for (i32 d = 1; d <= 6; ++d) {
            float wt = 1.35f / float(d);
            u32 iL = (u32(iy) << SY) | u32((ix - d) & i32(MX));
            u32 iR = (u32(iy) << SY) | u32((ix + d) & i32(MX));
            u32 iU = (u32((iy - d) & i32(MY)) << SY) | u32(ix);
            u32 iD = (u32((iy + d) & i32(MY)) << SY) | u32(ix);
            u32 oL = ld_nc_u32(wb.cell_occ + iL), oR = ld_nc_u32(wb.cell_occ + iR);
            u32 oU = ld_nc_u32(wb.cell_occ + iU), oD = ld_nc_u32(wb.cell_occ + iD);
            if (d <= 2) crowd += oL + oR + oU + oD;
            px_tr += wt * ((float(oR) + sig_at(iR)) - (float(oL) + sig_at(iL)));
            py_tr += wt * ((float(oD) + sig_at(iD)) - (float(oU) + sig_at(iU)));
            if (d <= 4) {
                float dwt = wt * 0.707f;
                u32 iUL = (u32((iy - d) & i32(MY)) << SY) | u32((ix - d) & i32(MX));
                u32 iUR = (u32((iy - d) & i32(MY)) << SY) | u32((ix + d) & i32(MX));
                u32 iDL = (u32((iy + d) & i32(MY)) << SY) | u32((ix - d) & i32(MX));
                u32 iDR = (u32((iy + d) & i32(MY)) << SY) | u32((ix + d) & i32(MX));
                u32 oUL = ld_nc_u32(wb.cell_occ + iUL), oUR = ld_nc_u32(wb.cell_occ + iUR);
                u32 oDL = ld_nc_u32(wb.cell_occ + iDL), oDR = ld_nc_u32(wb.cell_occ + iDR);
                if (d == 1) crowd += oUL + oUR + oDL + oDR;
                float sUL = float(oUL) + sig_at(iUL), sUR = float(oUR) + sig_at(iUR);
                float sDL = float(oDL) + sig_at(iDL), sDR = float(oDR) + sig_at(iDR);
                px_tr += dwt * ((sUR + sDR) - (sUL + sDL));
                py_tr += dwt * ((sDL + sDR) - (sUL + sUR));
            }
        }
        float dir_sign = (crowd >= 3u || ob.integrity < 0.70f) ? -0.65f : 0.52f;
        float fx = px_tr * dir_sign;
        float fy = py_tr * dir_sign;
        u32 rr = mix(seed ^ (tick * 19937u) ^ (oid * 4099u));
        fx += float(i32(rr & 255u) - 128) * 0.0022f;
        fy += float(i32((rr >> 8) & 255u) - 128) * 0.0022f;
        // Symmetric Day/Night Ambush Duality:
        // - By day (light >= 0.24): silent laminar visual ambush shark (0.0 wake, fast 1.24, spotted 26 tiles out ONLY by TK_EYE!)
        // - By night / Midnight Zone: invisible in pitch darkness, faster (1.55) & heavy loud footsteps (1.25 -> detected by TK_EAR!)
        float l_here = ld_nc_f16(wb.light + idx);
        bool dark_now = (l_here < 0.16f);
        float apex_cap = dark_now ? 1.55f : 1.24f;
        ob.vx = clampf(ob.vx * 0.80f + fx, -apex_cap, apex_cap);
        ob.vy = clampf(ob.vy * 0.80f + fy, -apex_cap, apex_cap);
        if (dark_now) atomic_add_acoust(wb.acoust, idx, 0u, 1.25f);
        else if (l_here < 0.24f && (tick & 3u) == 0u) atomic_add_acoust(wb.acoust, idx, 0u, 0.12f);
        float nx = ob.x + ob.vx;
        float ny = ob.y + ob.vy;
        if (nx < 0.0f) nx += WF;
        if (nx >= WF) nx -= WF;
        if (ny < 0.0f) ny += HF;
        if (ny >= HF) ny -= HF;
        u32 nidx = (u32(i32(ny) & i32(MY)) << SY) | u32(i32(nx) & i32(MX));
        if (wb.terrain[nidx] > 3.1f || wb.material[nidx] == MAT_POLYMER) {
            ob.vx = -ob.vx * 0.65f; ob.vy = -ob.vy * 0.65f;
        } else {
            ob.x = nx; ob.y = ny;
        }
    } else {
        i32 ix = i32(ob.x + WF * 2.0f) & i32(MX);
        i32 iy = i32(ob.y + HF * 2.0f) & i32(MY);
        u32 idx = (u32(iy) << SY) | u32(ix);
        float b_drift = (ob.buoyancy > 0u) ? (float(ob.buoyancy) * (0.22f / 255.0f)) : 0.12f;
        if (ob.kind == OBJ_TRAP || ob.kind == OBJ_CACHE) b_drift = 0.0f;
        float cur_vx = 0.0f, cur_vy = 0.0f;
        ld_flow(wb.flow, idx, cur_vx, cur_vy);
        ob.vx = ob.vx * 0.75f + cur_vx * b_drift;
        ob.vy = ob.vy * 0.75f + cur_vy * b_drift;
        if (ob.kind == OBJ_BEACON && ob.trigger_mode == 1u) {
            // Motion drives a coated resonator at its material's frequency.
            float speed2 = ob.vx * ob.vx + ob.vy * ob.vy;
            if (speed2 > 0.0f) {
                ob.vx *= 0.875f;
                ob.vy *= 0.875f;
                float amplitude = 0.25f * fast_sqrt(speed2);
                atomic_add_acoust(wb.acoust, idx, ob.signal_band % 3u + 1u, amplitude);
            }
        } else if (ob.kind == OBJ_CACHE && ob.energy > 0.5f) {
            atomic_add_f16(&wb.light[idx], 0.22f); // Faint bioluminescent pantry marker
        } else if (ob.kind == OBJ_TRAP && ob.trigger_mode == 2u && (ob.flags & 128u) != 0u) {
            // Armed Mechanical Pressure Snare: physically springs on any passing OBJ_PREY or OBJ_APEX within 2 tiles!
            bool sprung = false;
            for (i32 dy_t = -2; dy_t <= 2 && !sprung; ++dy_t) {
                u32 ty_t = u32((iy + dy_t + i32(H)) & i32(MY));
                for (i32 dx_t = -2; dx_t <= 2 && !sprung; ++dx_t) {
                    u32 ti = (ty_t << SY) | u32((ix + dx_t + i32(W)) & i32(MX));
                    u32 tid_o = u32(wb.tile_obj_id[ti]);
                    if (tid_o != 0u && (tid_o - 1u) != oid && (tid_o - 1u) < wb.max_objects) {
                        WorldObject &tgt = wb.objects[tid_o - 1u];
                        if ((tgt.kind == OBJ_PREY || tgt.kind == OBJ_APEX) && tgt.carrier_id == INVALID_OBJ) {
                            float damage = 0.70f + float(ob.hardness) * 0.006f + float(ob.sharpness) * 0.005f;
                            atomic_add_f32(wb.object_impulse_next + tid_o - 1u, damage);
                            ob.flags &= u16(~128u);
                            ob.integrity -= 0.45f;
                            atomic_add_acoust(wb.acoust, idx, 0u, 1.45f); // Crisp audible trap-snap ping alerting trapper!
                            atomic_add_f16(&wb.light[idx], 0.85f);
                            if (ctr) atomic_add_u32(&ctr->total_traps_sprung, 1u);
                            sprung = true;
                        }
                    }
                }
            }
            if (ob.integrity <= 0.0f) {
                release_object_solids(wb, idx, ob);
                deposit_chem(wb, idx, 1u, ob.energy / FOOD_ATP_PER_UNIT);
                ob.energy = 0.0f; ob.kind = OBJ_NONE; ob.flags = 0u;
                return;
            }
        }
        ob.x += ob.vx; ob.y += ob.vy;
        if (ob.x < 0.0f) ob.x += WF;
        if (ob.x >= WF) ob.x -= WF;
        if (ob.y < 0.0f) ob.y += HF;
        if (ob.y >= HF) ob.y -= HF;
    }

    i32 ix = i32(ob.x + WF * 2.0f) & i32(MX);
    i32 iy = i32(ob.y + HF * 2.0f) & i32(MY);
    u32 idx = (u32(iy) << SY) | u32(ix);

    // Biomass accumulates from dissolved food. The staggered feeding interval
    // limits atomic contention while the per-object energy capacity stays fixed.
    if (((tick + oid) & 15u) == 0u && ob.carrier_id == INVALID_OBJ &&
        (ob.kind == OBJ_PREY || ob.kind == OBJ_POD || ob.kind == OBJ_MEGAPOD || ob.kind == OBJ_APEX)) {
        float capacity = ob.kind == OBJ_MEGAPOD ? 400.0f : (ob.kind == OBJ_POD ? 55.0f : (ob.kind == OBJ_PREY ? 72.0f : 88.0f));
        float portion = clampf((capacity - ob.energy) / FOOD_ATP_PER_UNIT, 0.0f, 0.12f);
        ob.energy += FOOD_ATP_PER_UNIT * take_chem(wb.chem, idx, 1u, portion);
    }

    if (ob.kind == OBJ_PREY || ob.kind == OBJ_APEX) {
        float work = 0.003f + 0.004f * (ob.vx * ob.vx + ob.vy * ob.vy);
        float previous = ob.energy;
        ob.energy = clampf(previous - work, 0.0f, previous);
        deposit_chem(wb, idx, 0u, (previous - ob.energy) / FOOD_ATP_PER_UNIT);
        if (ob.energy <= 0.0f) {
            release_object_solids(wb, idx, ob);
            ob.kind = OBJ_NONE; ob.flags = 0u; return;
        }
    }

    // Physical Cooking & Cracking: heat at geothermal vent softens/cracks OBJ_POD & OBJ_MEGAPOD -> OBJ_FUEL!
    // STRICT HONESTY: ONLY count pods_cracked when a creature ACTUALLY handled/transported/struck the pod (flags & 1)!
    if (ob.kind == OBJ_POD || ob.kind == OBJ_MEGAPOD) {
        if (ld_temp(wb.wt, idx) > 0.70f) ob.integrity -= (ob.kind == OBJ_MEGAPOD ? 0.09f : 0.11f);
        if (ob.integrity <= 0.0f) {
            bool was_mega = (ob.kind == OBJ_MEGAPOD);
            ob.kind = OBJ_FUEL;
            ob.integrity = 0.0f;
            ob.age = 0u;
            atomic_add_f16(&wb.light[idx], 0.90f);
            atomic_add_acoust(wb.acoust, idx, 0u, was_mega ? 1.60f : 0.65f);
            if (was_mega) {
                float released = clampf(ob.energy / FOOD_ATP_PER_UNIT, 0.0f, 0.95f);
                ob.energy -= released * FOOD_ATP_PER_UNIT;
                deposit_chem(wb, idx, 1u, released);
            }
            if (ctr && (ob.flags & 1u)) atomic_add_u32(&ctr->total_pods_cracked, 1u);
        }
    }

    if (ob.kind == OBJ_APEX && ob.integrity <= 0.0f) {
        // Slain Apex Predator turns into a 72 ATP communal trophy feast!
        ob.kind = OBJ_FUEL;
        ob.integrity = 0.0f;
        ob.age = 0u;
        atomic_add_f16(&wb.light[idx], 1.15f);
        atomic_add_acoust(wb.acoust, idx, 0u, 0.90f);
        if (ctr) atomic_add_u32(&ctr->total_apex_kills, 1u);
    }

    // Stage-2 Compositional Tool Smelting/Tempering: placing/carrying raw STONE, SHARD, or COMPOSITE into
    // geothermal heat (>0.66), an organism-built polymer thermal hearth/kiln, or catalytic silt tempers hardness & sharpness!
    if ((ob.kind == OBJ_STONE || ob.kind == OBJ_SHARD || ob.kind == OBJ_COMPOSITE) && (ob.flags & 2u) == 0u) {
        u32 tx = u32(ix), ty = u32(iy);
        u32 wn = (wb.material[(ty << SY) | ((tx + 1u) & MX)] == MAT_POLYMER ? 1u : 0u) +
                 (wb.material[(ty << SY) | ((tx + W - 1u) & MX)] == MAT_POLYMER ? 1u : 0u) +
                 (wb.material[(((ty + 1u) & MY) << SY) | tx] == MAT_POLYMER ? 1u : 0u) +
                 (wb.material[(((ty + H - 1u) & MY) << SY) | tx] == MAT_POLYMER ? 1u : 0u);
        float t_here = ld_temp(wb.wt, idx);
        bool kiln_hot = (wn >= 1u) && (t_here > 0.55f || wb.material[idx] == MAT_ORE || wb.material[idx] == MAT_CATALYST);
        if (t_here > 0.66f || wb.material[idx] == MAT_CATALYST || kiln_hot) {
            ob.flags |= 2u;
            ob.hardness = u8(min_u32(255u, u32(ob.hardness) + (kiln_hot ? 80u : 65u)));
            ob.sharpness = u8(min_u32(255u, u32(ob.sharpness) + (kiln_hot ? 95u : 80u)));
            atomic_add_f16(&wb.light[idx], 0.95f);
            atomic_add_acoust(wb.acoust, idx, 0u, 0.50f);
            if (ctr) {
                atomic_add_u32(&ctr->total_tempered_tools, 1u);
                if (kiln_hot) atomic_add_u32(&ctr->total_kiln_smelts, 1u);
            }
        }
    }

    // Insulated Polymer Granary Food Caching: OBJ_FUEL cached next to a built MAT_POLYMER wall preserves 3x longer!
    bool cached_fuel = false;
    if (ob.kind == OBJ_FUEL && ob.carrier_id == INVALID_OBJ) {
        u32 tx = u32(ix), ty = u32(iy);
        cached_fuel = (wb.material[(ty << SY) | ((tx + 1u) & MX)] == MAT_POLYMER) ||
                      (wb.material[(ty << SY) | ((tx + W - 1u) & MX)] == MAT_POLYMER) ||
                      (wb.material[(((ty + 1u) & MY) << SY) | tx] == MAT_POLYMER) ||
                      (wb.material[(((ty + H - 1u) & MY) << SY) | tx] == MAT_POLYMER);
        if (cached_fuel) ob.flags |= 4u;
    }

    // Natural decay of old unharvested objects -> returns nutrients to the world!
    u32 fuel_life = cached_fuel ? 1950u : 650u;
    if (((ob.kind == OBJ_POD || ob.kind == OBJ_MEGAPOD) && ob.age > 1200u) ||
        (ob.kind == OBJ_FUEL && ob.age > fuel_life) ||
        (ob.kind == OBJ_CACHE && (ob.age > 3200u || ob.energy <= 0.5f)) ||
        (ob.kind == OBJ_PREY && (ob.age > 1200u || ld_chem_lane(wb.chem, idx, 3u) > 0.65f)) ||
        (ob.kind == OBJ_APEX && ob.age > 1800u) ||
        ((ob.kind == OBJ_STONE || ob.kind == OBJ_SHARD || ob.kind == OBJ_COMPOSITE) && ob.age > 4200u) ||
        (ob.kind == OBJ_BEACON && ob.age > 4800u) ||
        (ob.kind == OBJ_TRAP && ob.age > 2400u)) {
        release_object_solids(wb, idx, ob);
        deposit_chem(wb, idx, 1u, ob.energy / FOOD_ATP_PER_UNIT);
        ob.energy = 0.0f;
        ob.kind = OBJ_NONE;
        ob.carrier_id = INVALID_OBJ;
        ob.flags = 0u;
        return;
    }

    if (ob.carrier_id == INVALID_OBJ) {
        u16 owner;
        asm volatile("atom.global.cas.b16 %0, [%1], 0, %2;" : "=h"(owner)
                     : "l"(wb.tile_obj_id_next + idx), "h"(u16(oid + 1u)) : "memory");
        // Real Physical Object Echolocation: high-freq v1 sonar chirps reflect crisply off solid objects & nocturnal wildlife!
        // Translucent sunlit pelagic prey & daytime reef sharks have water-matched acoustic impedance (visual-only by day, sonar by night!)
        float l_obj = ld_nc_f16(wb.light + idx);
        float v1_hit = fabsf_dev(ld_acoust_lane(wb.acoust, idx, 2u));
        bool stealth_day_soft = ((ob.kind == OBJ_PREY || ob.kind == OBJ_APEX) && l_obj >= 0.22f);
        if (v1_hit > 0.03f && !stealth_day_soft) {
            atomic_add_acoust(wb.acoust, idx, 0u, 1.80f * v1_hit);
            if (ctr) atomic_add_u32(&ctr->total_echo_hits, 1u);
        }
        // Objects reflect ambient sunlight by day (virtually invisible in pitch-black night so EARS + v1 sonar own night!)
        float day_scale = (l_obj < 0.12f) ? 0.0f : clampf(l_obj * 0.9f, 0.0f, 1.0f);
        if (day_scale > 0.0f) {
            float l_add = (ob.kind == OBJ_FUEL) ? 0.34f
                        : (ob.kind == OBJ_PREY ? 0.85f
                        : (ob.kind == OBJ_MEGAPOD ? 0.44f
                        : ((ob.kind == OBJ_BEACON || (ob.kind == OBJ_STONE && (ob.flags & 2u))) ? 0.22f : 0.0f)));
            if (l_add > 0.0f) wb.light[idx] = f32_to_f16(clampf(l_obj + l_add * day_scale, 0.05f, 2.0f));
        }
    }
}

} // namespace axion::genesis::gpu
