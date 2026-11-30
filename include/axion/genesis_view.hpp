#pragma once
#include "axion/genesis.hpp"

namespace axion::genesis {

struct OceanViewSample {
    float height, dx, dy, water;
    u8 material;
    float light, b, c, d, pressure, v0, v1, v2;
};

// Preserve the recorder's single-precision operations at color thresholds.
AX_FN u32 ocean_rgba(const OceanViewSample &sample) {
    auto product = [](float a, float b) {
#if defined(__CUDA__)
        // A contracted multiply-add can cross a byte boundary in the finished frame.
        float value;
        asm("mul.rn.f32 %0, %1, %2;" : "=f"(value) : "f"(a), "f"(b));
        return value;
#else
        return a * b;
#endif
    };
    auto clip = [](float value, float lo, float hi) {
        return value < lo ? lo : (value > hi ? hi : value);
    };
    float shade = clip(0.86f - product(0.30f, sample.dx) - product(0.30f, sample.dy), 0.45f, 1.32f);

    float w = sample.water;
    u8 mat = sample.material;
    float r = 0.0f, g = 0.0f, b = 0.0f;
    if (w > 0.25f) {
        float d = clip(w * 0.65f, 0.0f, 1.0f);
        r = 12.0f + product(1.0f - d, 14.0f);
        g = 34.0f + product(1.0f - d, 26.0f);
        b = 48.0f + product(1.0f - d, 30.0f);
    } else {
        float elev = clip(sample.height * 0.28f, 0.0f, 1.0f);
        r = 26.0f + product(elev, 52.0f);
        g = 34.0f + product(elev, 48.0f);
        b = 34.0f + product(elev, 42.0f);
    }
    if (mat == MAT_ORE) { r = 68.0f; g = 74.0f; b = 88.0f; }
    else if (mat == MAT_VENT) { r = 235.0f; g = 102.0f; b = 38.0f; }
    else if (mat == MAT_POLYMER) { r = 162.0f; g = 96.0f; b = 228.0f; }
    else if (mat == MAT_CATALYST) { r = 46.0f; g = 148.0f; b = 146.0f; }

    // Preserve visibility at night while showing the irradiance at this tile.
    float l = clip(sample.light, 0.05f, 2.0f);
    float lum = 0.42f + product(0.58f, clip(l, 0.0f, 1.35f));
    float lighting = shade * lum;
    r = product(r, lighting);
    g = product(g, lighting);
    b = product(b, lighting);

    // Dissolved nutrients, polymer and toxin
    float cb = clip(sample.b, 0.0f, 1.5f);
    float cc = clip(sample.c, 0.0f, 1.5f);
    float cd = clip(sample.d, 0.0f, 1.5f);
    if (cb > 0.08f || cc > 0.05f) {
        float nf = clip(product(cb, 0.42f) + product(cc, 0.95f), 0.0f, 1.0f);
        r += product(nf, 42.0f);
        g += product(nf, 145.0f);
        b += product(nf, 92.0f);
    }
    if (cd > 0.06f) {
        float tf = clip(cd * 0.85f, 0.0f, 1.0f);
        r += product(tf, 140.0f);
        g -= product(tf, 18.0f);
        b += product(tf, 48.0f);
    }
    if (l > 1.10f) {
        float glow = clip((l - 1.10f) * 0.8f, 0.0f, 0.7f);
        r += product(glow, 95.0f); g += product(glow, 85.0f); b += product(glow, 35.0f);
    }

    // Sound pressure and the three frequency bands
    float ap = __builtin_fabsf(sample.pressure);
    float v0 = __builtin_fabsf(sample.v0);
    float v1 = __builtin_fabsf(sample.v1);
    float v2 = __builtin_fabsf(sample.v2);
    if (ap > 0.06f) {
        float k = clip(ap * 0.75f, 0.0f, 1.0f);
        r += product(k, 75.0f);
        g += product(k, 105.0f);
        b += product(k, 140.0f);
    }
    if (v0 > 0.05f) {
        float k = clip(v0 * 1.10f, 0.0f, 1.0f);
        g += product(k, 125.0f);
        b += product(k, 85.0f);
    }
    if (v1 > 0.05f) {
        float k = clip(v1 * 1.15f, 0.0f, 1.0f);
        r += product(k, 140.0f);
        g += product(k, 110.0f);
        b += product(k, 25.0f);
    }
    if (v2 > 0.05f) {
        float k = clip(v2 * 1.15f, 0.0f, 1.0f);
        r += product(k, 115.0f);
        g += product(k, 55.0f);
        b += product(k, 155.0f);
    }

    return u32(clip(r, 0.0f, 255.0f)) | (u32(clip(g, 0.0f, 255.0f)) << 8) |
           (u32(clip(b, 0.0f, 255.0f)) << 16) | 0xff000000u;
}

} // namespace axion::genesis
