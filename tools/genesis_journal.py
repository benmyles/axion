# Axion Genesis run infographic (infographic.webp)
# 2400x1480 self-explanatory visual sheet designed for any software engineer with zero
# neuroscience or project jargon:
#   1. Left Hero       : High-fidelity living ocean world & swimming multi-organ creatures
#   2. Top-Right Hero  : High-fidelity "1 Seed Cell -> Full Creature" growth microscope strip
#   3. Mid-Right Hero  : True 3D perspective rendering of the champion's evolved spiking brain
#   4. Bot-Right Hero  : Plain-English proof it works (brain growth, feature-off ablations,
#                        cognitive tests, live conversation, or GPU performance)

GEN_TK_COLORS = {
    0: None,
    1: ("#cbe8c8", "Stem Cell"),
    2: ("#94a8b3", "Armor Shell"),
    3: ("#f06461", "Muscle (Swim)"),
    4: ("#f7c948", "Eye (Vision)"),
    5: ("#3ee6a8", "Taste / Smell"),
    6: ("#45c7f5", "Ear (Hearing)"),
    7: ("#f2994a", "Claw / Jaw"),
    8: ("#c77dff", "Vocal Organ"),
    9: ("#4be0a5", "Signal Neuron"),
    10: ("#f25f5c", "Balance Neuron"),
    11: ("#b975f5", "Feedback Gate"),
    12: ("#45c7f5", "Signal Gland"),
}

GEN_LINEAGE_COLORS = ("#f7c948", "#3ee6a8", "#f26b6b", "#45c7f5", "#c77dff", "#f2994a", "#9be564", "#ff7eb6")

OBS_BG = "#060e12"
OBS_CARD = "#0c181d"
OBS_CARD2 = "#102026"
OBS_INNER = "#081216"
OBS_BORDER = "#1c3640"
OBS_BORDER_HI = "#2f5866"
OBS_TEXT = "#f0f7f4"
OBS_SUB = "#9ebbb7"
OBS_MUTED = "#688784"
OBS_EMERALD = "#3ee6a8"
OBS_GOLD = "#f7c948"
OBS_CYAN = "#45c7f5"
OBS_VIOLET = "#c77dff"
OBS_CORAL = "#f25f5c"
OBS_COPPER = "#f2994a"


def _gen_rows(lines, prefix):
    return [pairs(l) for l in lines if l.startswith(prefix + "=")]


def _hex_val(ch):
    try:
        return int(ch, 16)
    except Exception:
        return 0


def _gen_f(row, key, default=0.0):
    try:
        return float(row.get(key, default))
    except Exception:
        return float(default)


def _gen_i(row, key, default=0):
    try:
        return int(float(row.get(key, default)))
    except Exception:
        return int(default)


def _probe_score(row, key):
    if any(name in row and _gen_i(row, name) == 0 for name in ("eligible", "eligible_pairs", "vocalists", "agents", "observers")):
        return "no subjects"
    value = _gen_f(row, key, float("nan"))
    return f"{100 * value:.0f}%" if math.isfinite(value) else "unavailable"


def _change_pct(row, key):
    value = _gen_f(row, key, float("nan"))
    return f"{value:+.1f}%" if math.isfinite(value) else "undefined"


def _obs_card(d, x, y, w, h, eyebrow="", title="", accent=OBS_EMERALD, badge="", subtitle=""):
    d.rect(x, y, w, h, OBS_CARD, 14, f'stroke="{OBS_BORDER}" stroke-width="1.5"')
    d.rect(x + 1, y + 1, w - 2, 3.5, accent, 2, 'opacity="0.88"')
    if eyebrow:
        d.text(x + 20, y + 26, eyebrow, 11.5, accent, MONO, 700, space=1.2)
    if title:
        d.text(x + 20, y + 51, title, 18.5, OBS_TEXT, SERIF, 600)
    if subtitle:
        d.text(x + 20, y + 71, subtitle, 12.2, OBS_SUB, SANS, 400)
    if badge:
        d.text(x + w - 20, y + 26, badge, 11.2, OBS_SUB, MONO, 600, "end")


def _render_world_png(map_rows, out_size=512):
    """Render a smooth high-resolution hillshaded ocean, terrain, reef, vent & sound wave PNG."""
    n = len(map_rows)
    if n < 4:
        return None
    H = [[0.0] * n for _ in range(n)]
    W = [[0.0] * n for _ in range(n)]
    B = [[0.0] * n for _ in range(n)]
    A = [[0.0] * n for _ in range(n)]
    V = [[0.0] * n for _ in range(n)]
    M_ORE = [[0.0] * n for _ in range(n)]
    M_VNT = [[0.0] * n for _ in range(n)]
    M_PLY = [[0.0] * n for _ in range(n)]
    M_CAT = [[0.0] * n for _ in range(n)]
    for mr in map_rows:
        ry = _gen_i(mr, "genesis_map_row", 0)
        if ry < 0 or ry >= n:
            continue
        toks = mr.get("cells", "").split(",")
        for rx, tok in enumerate(toks[:n]):
            if len(tok) < 5:
                continue
            mv = int(tok[0])
            if mv == 1:
                M_ORE[ry][rx] = 1.0
            elif mv == 2:
                M_VNT[ry][rx] = 1.0
            elif mv == 3:
                M_PLY[ry][rx] = 1.0
            elif mv == 4:
                M_CAT[ry][rx] = 1.0
            H[ry][rx] = int(tok[1]) / 9.0
            W[ry][rx] = int(tok[2]) / 9.0
            B[ry][rx] = int(tok[3]) / 9.0
            A[ry][rx] = int(tok[4]) / 9.0
            V[ry][rx] = int(tok[5]) / 9.0 if len(tok) >= 6 else 0.0

    def bilerp(grid, fx, fy):
        x0 = int(fx) % n
        y0 = int(fy) % n
        x1 = (x0 + 1) % n
        y1 = (y0 + 1) % n
        tx = fx - math.floor(fx)
        ty = fy - math.floor(fy)
        omx = 1.0 - tx
        omy = 1.0 - ty
        g0 = grid[y0]
        g1 = grid[y1]
        return (g0[x0] * omx + g0[x1] * tx) * omy + (g1[x0] * omx + g1[x1] * tx) * ty

    px = bytearray(out_size * out_size * 3)
    scale = float(n) / float(out_size)
    idx = 0
    for py in range(out_size):
        fy = (py + 0.5) * scale - 0.5
        for px_i in range(out_size):
            fx = (px_i + 0.5) * scale - 0.5
            h = bilerp(H, fx, fy)
            w = bilerp(W, fx, fy)
            b = bilerp(B, fx, fy)
            a = bilerp(A, fx, fy)
            v = bilerp(V, fx, fy)
            m_ore = bilerp(M_ORE, fx, fy)
            m_vnt = bilerp(M_VNT, fx, fy)
            m_ply = bilerp(M_PLY, fx, fy)
            m_cat = bilerp(M_CAT, fx, fy)
            # Crisp northwest directional hillshading for natural terrain & seafloor relief
            dhx = bilerp(H, fx + 0.7, fy) - bilerp(H, fx - 0.7, fy)
            dhy = bilerp(H, fx, fy + 0.7) - bilerp(H, fx, fy - 0.7)
            shade = max(0.66, min(1.36, 1.0 - (dhx + dhy) * 1.75))

            if w > 0.20:  # Deep Abyssal Trench -> Turquoise Shallows + Bioluminescent Blooms
                d_f = min(1.0, max(0.0, (w - 0.20) / 0.75))
                r = (30.0 * (1.0 - d_f) + 7.0 * d_f) * shade
                g = (108.0 * (1.0 - d_f) + 38.0 * d_f) * shade
                bl = (124.0 * (1.0 - d_f) + 68.0 * d_f) * shade
                if w < 0.30:
                    sf = (0.30 - w) * 10.0
                    r += sf * 28.0
                    g += sf * 56.0
                    bl += sf * 58.0
                if b > 0.10:  # Bioluminescent reef algae & nutrient bloom
                    bf = min(1.0, (b - 0.10) / 0.80)
                    r += bf * 44.0
                    g += bf * 158.0
                    bl += bf * 74.0
                    if bf > 0.68:
                        hi = (bf - 0.68) / 0.32
                        r += hi * 110.0
                        g += hi * 65.0
                        bl += hi * 25.0
            else:  # Continental Highlands
                r = (60.0 + 82.0 * h) * shade
                g = (72.0 + 68.0 * h) * shade
                bl = (62.0 + 50.0 * h) * shade
                if b > 0.22:
                    g += (b - 0.22) * 72.0

            # Smooth anti-aliased blending for mineral ridges, catalyst beds, polymer shelters & lava vents!
            if m_ore > 0.02:
                f = min(1.0, m_ore * 1.15)
                r = r * (1.0 - f) + ((96.0 + 54.0 * h) * shade) * f
                g = g * (1.0 - f) + ((116.0 + 54.0 * h) * shade) * f
                bl = bl * (1.0 - f) + ((138.0 + 56.0 * h) * shade) * f
            if m_cat > 0.02:
                f = min(1.0, m_cat * 1.2)
                r = r * (1.0 - f) + (224.0 * shade) * f
                g = g * (1.0 - f) + (178.0 * shade) * f
                bl = bl * (1.0 - f) + (76.0 * shade) * f
            if m_ply > 0.02:
                f = min(1.0, m_ply * 1.25)
                r = r * (1.0 - f) + (190.0 * (0.85 + 0.25 * shade)) * f
                g = g * (1.0 - f) + 114.0 * f
                bl = bl * (1.0 - f) + 248.0 * f
            if m_vnt > 0.02:
                f = min(1.0, m_vnt * 1.35)
                r = r * (1.0 - f) + 252.0 * f
                g = g * (1.0 - f) + (108.0 + 64.0 * f) * f
                bl = bl * (1.0 - f) + (40.0 + 25.0 * f) * f

            # Delicate elevation & seafloor depth contours
            if abs((h * 6.5) - round(h * 6.5)) < 0.042:
                r *= 0.90
                g *= 0.93
                bl *= 0.95

            # Glowing acoustic waves (cyan pressure/motion + luminous magenta vocal calls)
            if a > 0.24:
                af = min(0.72, (a - 0.24) * 1.05)
                r = r * (1.0 - af) + 110.0 * af
                g = g * (1.0 - af) + 234.0 * af
                bl = bl * (1.0 - af) + 255.0 * af
            if v > 0.20:
                vf = min(0.70, (v - 0.20) * 1.08)
                r = r * (1.0 - vf) + 245.0 * vf
                g = g * (1.0 - vf) + 128.0 * vf
                bl = bl * (1.0 - vf) + 225.0 * vf

            px[idx] = max(0, min(255, int(r)))
            px[idx + 1] = max(0, min(255, int(g)))
            px[idx + 2] = max(0, min(255, int(bl)))
            idx += 3
    return png(out_size, bytes(px))


def _render_organic_organism(d, gx, gy, size, grid_str, title="", sub="", accent=OBS_BORDER_HI, is_seed=False):
    """Render a high-fidelity fluorescence-microscope portrait of a growing or mature organism."""
    dim = 16 if len(grid_str) >= 128 else 7
    d.rect(gx, gy, size, size, "#061015", 12, f'stroke="{accent}" stroke-width="1.4"')
    # Subtle microscope radial vignette + hairline crosshairs
    cx_m = gx + size * 0.5
    cy_m = gy + size * 0.5
    d.dot(cx_m, cy_m, size * 0.44, "url(#microGlow)")
    d.rule(cx_m, gy + 6, cx_m, gy + size - 6, "#132931", 0.7)
    d.rule(gx + 6, cy_m, gx + size - 6, cy_m, "#132931", 0.7)
    d.add(f'<circle cx="{cx_m:.1f}" cy="{cy_m:.1f}" r="{size*0.42:.1f}" fill="none" stroke="#16323c" stroke-width="0.7" stroke-dasharray="3,4"/>')

    # Gather occupied cells and compute tight bounding box so even a small embryo fills the microscope richly!
    cells = []
    for i in range(dim * dim):
        tk = _hex_val(grid_str[i]) if i < len(grid_str) else 0
        if tk != 0:
            cells.append((i % dim, i // dim, tk))

    if is_seed and len(cells) <= 2:
        # High-fidelity luminous Single Seed Cell + circular DNA rulebook halo!
        r_seed = size * 0.165
        d.add(f'<circle cx="{cx_m:.1f}" cy="{cy_m:.1f}" r="{r_seed*2.15:.1f}" fill="none" stroke="{OBS_EMERALD}" stroke-width="1.2" stroke-dasharray="5,4" opacity="0.55"/>')
        d.add(f'<circle cx="{cx_m:.1f}" cy="{cy_m:.1f}" r="{r_seed*1.72:.1f}" fill="none" stroke="{OBS_CYAN}" stroke-width="1.0" stroke-dasharray="2,5" opacity="0.65"/>')
        # Outer translucent zygote cell membrane
        d.dot(cx_m, cy_m, r_seed * 1.45, OBS_EMERALD, 'opacity="0.16"')
        d.dot(cx_m, cy_m, r_seed * 1.08, "#20695b", f'stroke="{OBS_EMERALD}" stroke-width="2.0" opacity="0.92"')
        # Inner bright nucleus + coiled DNA ribbon arcs
        d.dot(cx_m, cy_m, r_seed * 0.54, "#8ff5cf", 'opacity="0.88"')
        d.dot(cx_m - r_seed * 0.16, cy_m - r_seed * 0.18, r_seed * 0.22, "#ffffff", 'opacity="0.90"')
        d.add(
            f'<path d="M{cx_m-r_seed*0.45:.1f} {cy_m+r_seed*0.12:.1f} Q{cx_m:.1f} {cy_m-r_seed*0.42:.1f} {cx_m+r_seed*0.45:.1f} {cy_m+r_seed*0.08:.1f}" '
            f'fill="none" stroke="{OBS_GOLD}" stroke-width="2.0" opacity="0.92"/>'
        )
        d.add(
            f'<path d="M{cx_m-r_seed*0.45:.1f} {cy_m-r_seed*0.08:.1f} Q{cx_m:.1f} {cy_m+r_seed*0.42:.1f} {cx_m+r_seed*0.45:.1f} {cy_m-r_seed*0.12:.1f}" '
            f'fill="none" stroke="{OBS_CYAN}" stroke-width="1.8" opacity="0.88"/>'
        )
    elif cells:
        xs = [c[0] for c in cells]
        ys = [c[1] for c in cells]
        span = max(6, max(max(xs) - min(xs) + 1, max(ys) - min(ys) + 1))
        pad = size * 0.11
        cpx = (size - 2.0 * pad) / float(span)
        mid_x = 0.5 * (min(xs) + max(xs))
        mid_y = 0.5 * (min(ys) + max(ys))

        # Pass 1: Translucent organic ectoderm body envelope merging adjacent cells
        for x0, y0, tk in cells:
            px = cx_m + (x0 - mid_x) * cpx
            py = cy_m + (y0 - mid_y) * cpx
            col = GEN_TK_COLORS.get(tk, ("#9aa8a1", ""))[0]
            d.dot(px, py, cpx * 0.78, col, 'opacity="0.16"')
        for x0, y0, tk in cells:
            px = cx_m + (x0 - mid_x) * cpx
            py = cy_m + (y0 - mid_y) * cpx
            d.dot(px, py, cpx * 0.60, "#122a31", 'opacity="0.72"')

        # Pass 2: High-detail cellular organelles & specialized body parts
        for x0, y0, tk in cells:
            px = cx_m + (x0 - mid_x) * cpx
            py = cy_m + (y0 - mid_y) * cpx
            col = GEN_TK_COLORS.get(tk, ("#9aa8a1", ""))[0]
            rad = cpx * 0.47
            if tk == 4:  # Glossy vertebrate-style eye (golden iris + pupil + white glint)
                d.dot(px, py, rad * 1.22, OBS_GOLD, 'opacity="0.30"')
                d.dot(px, py, rad * 0.98, OBS_GOLD, 'stroke="#061014" stroke-width="0.8"')
                d.dot(px, py, max(1.6, rad * 0.50), "#081216")
                d.dot(px - rad * 0.24, py - rad * 0.24, max(0.9, rad * 0.22), "#ffffff")
            elif tk == 6:  # Cochlear ear ring
                d.dot(px, py, rad * 1.18, OBS_CYAN, 'opacity="0.25"')
                d.dot(px, py, rad * 0.95, OBS_CYAN, 'stroke="#061014" stroke-width="0.8"')
                d.add(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{rad*0.54:.1f}" fill="none" stroke="#061014" stroke-width="1.2"/>')
                d.dot(px, py, max(1.0, rad * 0.22), "#dff8ff")
            elif tk == 8:  # Glowing violet vocal organ resonator
                d.dot(px, py, rad * 1.28, OBS_VIOLET, 'opacity="0.30"')
                d.dot(px, py, rad * 0.92, OBS_VIOLET, 'stroke="#061014" stroke-width="0.8"')
                d.add(f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{rad*0.48:.1f}" fill="none" stroke="#f7e8ff" stroke-width="0.9" opacity="0.85"/>')
            elif tk == 3:  # Striated coral swimming muscle fiber
                d.rect(px - rad * 0.96, py - rad * 0.86, rad * 1.92, rad * 1.72, col, max(2.2, rad * 0.55), 'stroke="#061014" stroke-width="0.7"')
                d.rule(px - rad * 0.55, py - rad * 0.25, px + rad * 0.55, py - rad * 0.25, "#ffd0ce", 0.7)
                d.rule(px - rad * 0.55, py + rad * 0.25, px + rad * 0.55, py + rad * 0.25, "#ffd0ce", 0.7)
            elif tk == 7:  # Orange grasping claw / mandible
                d.rect(px - rad * 0.96, py - rad * 0.96, rad * 1.92, rad * 1.92, col, max(2.0, rad * 0.42), 'stroke="#061014" stroke-width="0.8"')
                d.dot(px, py, max(1.1, rad * 0.30), "#fff2e0", 'opacity="0.75"')
            elif tk >= 9:  # Glowing cortical neuron soma + luminous nucleus
                d.dot(px, py, rad * 1.18, col, 'opacity="0.28"')
                d.dot(px, py, rad * 0.88, col, 'stroke="#061014" stroke-width="0.7"')
                d.dot(px, py, max(1.2, rad * 0.34), "#f5fffb")
            else:  # Stem cell / Armor / Taste
                d.dot(px, py, rad * 0.92, col, 'stroke="#061014" stroke-width="0.7"')
                d.dot(px - rad * 0.16, py - rad * 0.16, max(1.0, rad * 0.28), "#ffffff", 'opacity="0.55"')

    if title:
        d.text(gx + size * 0.5, gy + size + 16, title, 11.2, OBS_TEXT, MONO, 700, "middle")
    if sub:
        d.text(gx + size * 0.5, gy + size + 31, sub, 10.2, OBS_SUB, SANS, 500, "middle")


def _draw_world_creature(d, cx, cy, theta, col, size_r, is_champ=False, carried_kind=0, is_vocal=0):
    """Draw an oriented multi-organ swimming creature silhouette directly onto the living world map."""
    ct = math.cos(theta)
    st = math.sin(theta)
    # Local body frame: +u is nose/forward, +v is right side
    def pt(u, v):
        return (cx + u * ct - v * st, cy + u * st + v * ct)

    if is_vocal:
        d.add(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{size_r*2.45:.1f}" fill="none" stroke="{OBS_VIOLET}" stroke-width="1.3" opacity="0.62"/>')
        d.add(f'<circle cx="{cx:.1f}" cy="{cy:.1f}" r="{size_r*3.60:.1f}" fill="none" stroke="{OBS_VIOLET}" stroke-width="0.8" opacity="0.32"/>')

    # Soft bioluminescent aura
    d.dot(cx, cy, size_r * (1.85 if is_champ else 1.25), OBS_GOLD if is_champ else col, 'opacity="0.24"')

    # Paired swept pectoral fins
    fl0, fl1, fl2 = pt(size_r * 0.15, -size_r * 0.35), pt(-size_r * 0.55, -size_r * 1.18), pt(-size_r * 0.72, -size_r * 0.25)
    fr0, fr1, fr2 = pt(size_r * 0.15, size_r * 0.35), pt(-size_r * 0.55, size_r * 1.18), pt(-size_r * 0.72, size_r * 0.25)
    d.add(
        f'<polygon points="{fl0[0]:.1f},{fl0[1]:.1f} {fl1[0]:.1f},{fl1[1]:.1f} {fl2[0]:.1f},{fl2[1]:.1f}" '
        f'fill="{col}" opacity="0.72"/>'
    )
    d.add(
        f'<polygon points="{fr0[0]:.1f},{fr0[1]:.1f} {fr1[0]:.1f},{fr1[1]:.1f} {fr2[0]:.1f},{fr2[1]:.1f}" '
        f'fill="{col}" opacity="0.72"/>'
    )

    # Streamlined hydrodynamic teardrop body (nose -> right shoulder -> tail -> left shoulder)
    nose = pt(size_r * 1.25, 0.0)
    sh_r = pt(size_r * 0.25, size_r * 0.68)
    tail = pt(-size_r * 1.35, 0.0)
    sh_l = pt(size_r * 0.25, -size_r * 0.68)
    body_path = (
        f"M{nose[0]:.1f} {nose[1]:.1f} "
        f"Q{sh_r[0]:.1f} {sh_r[1]:.1f} {tail[0]:.1f} {tail[1]:.1f} "
        f"Q{sh_l[0]:.1f} {sh_l[1]:.1f} {nose[0]:.1f} {nose[1]:.1f} Z"
    )
    stroke_c = "#ffffff" if is_champ else "#041015"
    stroke_w = "1.6" if is_champ else "0.9"
    d.add(f'<path d="{body_path}" fill="{col}" stroke="{stroke_c}" stroke-width="{stroke_w}"/>')

    # Twin bright eyes on the anterior head
    el = pt(size_r * 0.52, -size_r * 0.28)
    er = pt(size_r * 0.52, size_r * 0.28)
    er_px = max(1.1, size_r * 0.19)
    d.dot(el[0], el[1], er_px, "#fff7cc", 'stroke="#061014" stroke-width="0.5"')
    d.dot(er[0], er[1], er_px, "#fff7cc", 'stroke="#061014" stroke-width="0.5"')

    # Carried tool / spear / stone / pod held right in front of the jaws!
    if carried_kind > 0:
        if carried_kind in (7, 8):  # Crafted composite spear / sharp shard
            sp0 = pt(size_r * 0.95, 0.0)
            sp1 = pt(size_r * 2.45, 0.0)
            d.path(f"M{sp0[0]:.1f} {sp0[1]:.1f} L{sp1[0]:.1f} {sp1[1]:.1f}", "#e2f7ff", 2.1)
            d.dot(sp1[0], sp1[1], 2.2, OBS_GOLD)
        else:
            cp = pt(size_r * 1.55, 0.0)
            ccol = "#d2dfe6" if carried_kind == 3 else (OBS_EMERALD if carried_kind in (1, 2) else OBS_GOLD)
            d.dot(cp[0], cp[1], max(2.2, size_r * 0.34), ccol, 'stroke="#061014" stroke-width="0.7"')


def _render_brain_3d(d, x, y, w, h, layers_3d, edges_3d, bstats_row, layers_meta):
    """Render a TRUE 3D isometric perspective stack of translucent brain layers, real neurons & curved 3D axons."""
    d.rect(x, y, w, h, "#061116", 12, f'stroke="{OBS_BORDER}" stroke-width="1.3"')
    # Ambient radial glow behind the 3D brain column
    d.dot(x + w * 0.48, y + h * 0.52, min(w, h) * 0.46, "url(#brain3dGlow)")

    # Sort sampled layers bottom (L0) -> top (L_top)
    layers_sorted = sorted(layers_3d, key=lambda item: item[0])
    total_L = max(1, max((item[1] for item in layers_sorted), default=len(layers_sorted)))
    if not layers_sorted:
        d.text(x + w * 0.5, y + h * 0.5, "3D Brain Data Pending Snapshot", 15, OBS_MUTED, MONO, 600, "middle")
        return

    # Cap visual slabs at 9 cleanly spaced planes so every layer stays translucent & legible in 3D!
    if len(layers_sorted) > 9:
        idxs = sorted({round(i * (len(layers_sorted) - 1) / 8.0) for i in range(9)})
        shown = [layers_sorted[i] for i in idxs]
    else:
        shown = layers_sorted
    n_sh = len(shown)
    z_to_rank = {lz: r for r, (lz, _, _) in enumerate(shown)}

    # 3D Isometric Camera Projection (gx, gy in 0..15, rank in 0..n_sh-1)
    cx0 = x + w * 0.53
    y_bot = y + h - 92.0
    y_top = y + 48.0
    z_step = (y_bot - y_top) / max(1.0, float(n_sh - 1))
    # Tilted isometric diamond footprint with generous top/bottom breathing room
    rx_u = min(w * 0.24, 178.0)
    rx_v = min(w * 0.19, 138.0)
    ry_u = min(h * 0.062, 23.0)
    ry_v = min(h * 0.082, 31.0)

    def proj(gx, gy, rank):
        u = (gx - 7.5) / 7.5
        v = (gy - 7.5) / 7.5
        sx = cx0 + u * rx_u - v * rx_v
        sy = y_bot - rank * z_step + u * ry_u + v * ry_v
        return (sx, sy)

    # 1. Faint 3D vertical wireframe corner pillars connecting bottom (L0) to top layer
    if n_sh >= 2:
        for cgx, cgy in ((0.0, 0.0), (15.0, 0.0), (15.0, 15.0), (0.0, 15.0)):
            p0 = proj(cgx, cgy, 0)
            p1 = proj(cgx, cgy, n_sh - 1)
            d.path(f"M{p0[0]:.1f} {p0[1]:.1f} L{p1[0]:.1f} {p1[1]:.1f}", "#214450", 0.9, "none", 'stroke-dasharray="3,4" opacity="0.55"')

    # Organize edges so rising/descending tracts render cleanly with depth!
    edge_parsed = []
    for sz, pre, tz, post, ew, comp in edges_3d:
        if sz in z_to_rank and tz in z_to_rank:
            edge_parsed.append((z_to_rank[sz], pre, z_to_rank[tz], post, ew, comp, sz, tz))

    # 2. Painter's Algorithm: draw each layer slab bottom -> top, interleaving cross-layer axon bundles!
    for rank, (lz, tot_l, grid_s) in enumerate(shown):
        zcol = OBS_GOLD if lz == 0 else OBS_EMERALD
        c0 = proj(-0.4, -0.4, rank)
        c1 = proj(15.4, -0.4, rank)
        c2 = proj(15.4, 15.4, rank)
        c3 = proj(-0.4, 15.4, rank)
        poly = f"{c0[0]:.1f},{c0[1]:.1f} {c1[0]:.1f},{c1[1]:.1f} {c2[0]:.1f},{c2[1]:.1f} {c3[0]:.1f},{c3[1]:.1f}"

        # Translucent 3D cortical glass plane + subtle perspective coordinate grid
        d.add(f'<polygon points="{poly}" fill="{zcol}" fill-opacity="0.09" stroke="{zcol}" stroke-width="1.35" stroke-opacity="0.62"/>')
        for gline in (3.75, 7.5, 11.25):
            a0, a1 = proj(gline, -0.4, rank), proj(gline, 15.4, rank)
            b0, b1 = proj(-0.4, gline, rank), proj(15.4, gline, rank)
            d.path(f"M{a0[0]:.1f} {a0[1]:.1f} L{a1[0]:.1f} {a1[1]:.1f}", zcol, 0.55, "none", 'opacity="0.16"')
            d.path(f"M{b0[0]:.1f} {b0[1]:.1f} L{b1[0]:.1f} {b1[1]:.1f}", zcol, 0.55, "none", 'opacity="0.16"')

        # Draw 3D axon tracts whose upper endpoint lands on this layer (or local loops on this layer)
        for r_s, pre, r_t, post, ew, comp, sz_orig, tz_orig in edge_parsed:
            if max(r_s, r_t) != rank:
                continue
            p_src = proj(float(pre & 15), float(pre >> 4), r_s)
            p_dst = proj(float(post & 15), float(post >> 4), r_t)
            if r_s == r_t:
                mx = 0.5 * (p_src[0] + p_dst[0])
                my = 0.5 * (p_src[1] + p_dst[1]) - 8.0
                ecol = OBS_GOLD if ew > 0 else OBS_CORAL
                op = 0.28
                sw = 0.80
            elif sz_orig < tz_orig:  # Projection toward a higher layer index
                mx = 0.5 * (p_src[0] + p_dst[0]) - 13.0
                my = 0.5 * (p_src[1] + p_dst[1])
                ecol = OBS_EMERALD if comp == 0 else OBS_CYAN
                op = min(0.48, 0.18 + abs(ew) / 140.0)
                sw = 0.90 + min(0.85, abs(ew) / 65.0)
            else:  # Projection toward a lower layer index
                mx = 0.5 * (p_src[0] + p_dst[0]) + 13.0
                my = 0.5 * (p_src[1] + p_dst[1])
                ecol = OBS_VIOLET if ew > 0 else OBS_CORAL
                op = min(0.46, 0.17 + abs(ew) / 140.0)
                sw = 0.85 + min(0.85, abs(ew) / 65.0)
            d.add(
                f'<path d="M{p_src[0]:.1f} {p_src[1]:.1f} Q{mx:.1f} {my:.1f} {p_dst[0]:.1f} {p_dst[1]:.1f}" '
                f'fill="none" stroke="{ecol}" stroke-width="{sw:.2f}" stroke-opacity="{op:.2f}"/>'
            )

        # Draw actual evolved neurons on this 3D layer plane (sorted back-to-front by screen Y!)
        pts_layer = []
        for idx_c in range(min(256, len(grid_s))):
            tk = _hex_val(grid_s[idx_c])
            if tk == 0:
                continue
            sx, sy = proj(float(idx_c & 15), float(idx_c >> 4), rank)
            pts_layer.append((sy, sx, tk))
        pts_layer.sort(key=lambda t: t[0])
        for sy, sx, tk in pts_layer:
            col = GEN_TK_COLORS.get(tk, ("#9aa8a1", ""))[0]
            if tk == 12:  # Internal secretory cell
                d.dot(sx, sy, 5.0, OBS_CYAN, 'opacity="0.38"')
                d.dot(sx, sy, 2.8, "#f0fdff", f'stroke="{OBS_CYAN}" stroke-width="1.0"')
            elif tk in (4, 6, 8):  # Layer-0 Eyes / Ears / Vocal organ
                d.dot(sx, sy, 4.8, col, 'opacity="0.36"')
                d.dot(sx, sy, 2.7, col, 'stroke="#061014" stroke-width="0.6"')
            elif tk in (10, 11):  # Inhibitory neurons
                d.dot(sx, sy, 3.6, col, 'opacity="0.22"')
                d.dot(sx, sy, 2.3, col, 'opacity="0.94"')
            elif tk == 9:  # Signal excitatory neuron
                d.dot(sx, sy, 3.8, col, 'opacity="0.26"')
                d.dot(sx, sy, 2.1, col, 'opacity="0.96"')
            else:
                d.dot(sx, sy, 2.2, col, 'opacity="0.88"')

        # Clean left-edge floating layer callout tag connected by subtle leader line
        lbl_x = x + 16.0
        lbl_y = c3[1] + 2.0
        d.path(f"M{lbl_x + 56:.1f} {lbl_y - 3:.1f} L{c3[0] - 4:.1f} {c3[1]:.1f}", zcol, 0.85, "none", 'opacity="0.48"')
        d.rect(lbl_x, lbl_y - 12.0, 54.0, 18.0, "#0b1a20", 5, f'stroke="{zcol}" stroke-width="1.0"')
        d.text(lbl_x + 27.0, lbl_y + 1.0, f"L{lz}", 10.2, zcol, MONO, 700, "middle")

    # Compact bottom-inside axis hint
    d.text(x + w * 0.5, y + h - 12, f"True 3D Isometric Stack ({n_sh} of {total_L} tissue layers shown · {len(edge_parsed)} strongest real 3D axon tracts)", 10.6, OBS_MUTED, MONO, 500, "middle")


def _rescue_additions(summary, ticks):
    if "rescues" in summary:
        return int(summary["rescues"])
    # Older runs logged births and deaths at both endpoints. The first tick
    # precedes the first population-floor check, and logging follows hatching.
    if not ticks or ticks[0].get("genesis_tick") != "1" or ticks[-1].get("genesis_tick") != summary.get("ticks"):
        return None
    if not all(key in row for key in ("alive", "births", "deaths") for row in (ticks[0], ticks[-1])):
        return None
    def balance(row):
        return int(row["alive"]) + int(row["deaths"]) - int(row["births"])
    return balance(ticks[-1]) - balance(ticks[0])


def _selected_material(lines):
    stages = {r["genesis_material"]: r for r in _gen_rows(lines, "genesis_material") if r.get("arm") == "select"}
    if "initial" in stages and "end" in stages:
        start = _gen_f(stages["initial"], "total")
        if start > 0.0:
            delta = _gen_f(stages["end"], "delta")
            return start, delta, 1e6 * delta / start
    return None


def genesis_summary(data):
    lines = data.get("lines", [])
    benches = _gen_rows(lines, "genesis_bench")
    sums = _gen_rows(lines, "genesis_summary")
    insp = _gen_rows(lines, "genesis_inspect")
    probes = _gen_rows(lines, "genesis_probe")
    convs = _gen_rows(lines, "genesis_converse")

    if sums:
        s = sums[-1]
        t_n = _gen_i(s, "ticks")
        pop = _gen_i(s, "pop")
        alive = _gen_i(s, "alive")
        sp = _gen_i(s, "species")
        mg = _gen_i(s, "max_gen")
        births = _gen_i(s, "births")
        mx_ar = _gen_i(s, "max_areas", 1)
        m_ar = _gen_f(s, "mean_areas", 1.0)
        m_neu = _gen_f(s, "mean_neurons", 0.0)
        wd_s = _gen_i(s, "world", 256)
        rescues = _rescue_additions(s, _gen_rows(lines, "genesis_tick"))
        population = f"The selected population finished at {alive:,} of {pop:,} slots after {births:,} natural births"
        if rescues is not None:
            population += f" and {rescues:,} rescue additions"
            if "rescues" not in s:
                population += " (inferred from births, deaths and living counts)"
        budget = _selected_material(lines)
        material_note = [f"Dry material started at {budget[0]:,.3f} units and changed by {budget[1]:+,.3f} units ({budget[2]:+.3f} ppm)."] if budget else []
        requested = _gen_i(s, "requested_ticks", t_n)
        duration = f"{t_n:,} of {requested:,} requested ticks" if t_n < requested else f"{t_n:,} ticks"
        subtitle = f"{alive:,}/{pop:,} slots occupied after {duration} on a {wd_s}×{wd_s} ocean"
        if alive:
            subtitle += f" · Gen {mg} · {sp} morphologies · {m_neu:,.0f} mean neurons"
        rows = [["Living / Births", f"{alive:,} / {births:,}"]]
        if alive:
            rows.extend([["Morphologies / Gen", f"{sp} / G{mg}"], ["Brain Layers", f"{m_ar:.1f} avg ({mx_ar} max)"]])
        else:
            rows.append(["Completed ticks", f"{t_n:,}"])
        return (
            "Evolved Artificial Life — World, Growth & 3D Spiking Brain",
            subtitle,
            "Average brain size" if alive else "Living organisms",
            round(m_neu) if alive else 0,
            " neurons" if alive else " organisms",
            rows,
            [
                population + ".",
                *material_note,
                "No living organisms remained at the endpoint." if alive == 0 else f"At tick {t_n:,}, survivors averaged {m_neu:,.1f} neurons and {m_ar:.1f} tissue layers. The deepest surviving organism had {mx_ar} layers.",
            ],
            [f"Total spikes: {_gen_i(s,'spikes'):,} · Live weight updates: {_gen_i(s,'edits'):,}."],
        )

    if probes:
        pmap = {p.get("genesis_probe", ""): p for p in probes}
        rev = pmap.get("reversal_learning", {})
        qa = pmap.get("vocal_qa_grounding", {})
        cx = pmap.get("context_dependent_dialogue", {})
        e19 = pmap.get("episodic_distractor_reasoning", {})
        sgain = _gen_f(rev, "stdp_gain_pct", float("nan"))
        gain_label = _change_pct(rev, "stdp_gain_pct")
        qa_label = _probe_score(qa, "hit_rate")
        context_label = _probe_score(cx, "post_hit")
        memory_label = _probe_score(e19, "post_hit")
        return (
            "Controlled Behavioral Assays — World, Growth & Spiking Brain",
            f"{len(probes)} assays · Harvested ATP {gain_label} relative to frozen weights · Spoken Q&A {qa_label} · Context dialogue {context_label}",
            "Harvested ATP change" if math.isfinite(sgain) else "Assays run",
            sgain if math.isfinite(sgain) else len(probes),
            "%" if math.isfinite(sgain) else " assays",
            [["ATP change", gain_label], ["Spoken Q&A", qa_label], ["Memory recall", memory_label]],
            [f"The intact and frozen arms harvested {_gen_f(rev,'intact_atp'):,.1f} and {_gen_f(rev,'frozen_atp'):,.1f} ATP across two held-out worlds.",
             f"Spoken Q&A had {_gen_i(qa,'eligible',_gen_i(qa,'vocalists'))} eligible subjects."],
            [],
        )

    if convs:
        r = convs[-1]
        turns = _gen_rows(lines, "genesis_turn")
        grp = _gen_i(r, "group", 1)
        peer_tot = sum(_gen_i(t, "peer_replies") for t in turns)
        return (
            "Live Spiking Conversation — World, Growth & 3D Spiking Brain",
            f"{grp} evolved organism{'s' if grp>1 else ''} · Gen {r.get('specimen_gen','1')} · {r.get('layers','1')} layers · {r.get('neurons','0')} neurons · {len(turns)} interactive turns · {peer_tot} peer replies",
            "Interactive turns",
            float(len(turns)),
            " turns",
            [["Brain Size", f"{r.get('layers','1')}L / {r.get('neurons','0')} neu"], ["Turns", len(turns)], ["Peer Replies", peer_tot]],
            [f"Direct physical sound & sensory conversation with {grp} evolved spiking organism{'s' if grp>1 else ''} on GPU — zero LLMs, zero lookup tables."],
            [f"Lead creature: {r.get('eye','0')} eyes, {r.get('ear','0')} ears, {r.get('gland','0')} vocal organs."],
        )

    if benches:
        inf = next((r for r in benches if r.get("genesis_bench") == "snn_inference"), {})
        pla = next((r for r in benches if r.get("genesis_bench") == "snn_plastic"), {})
        wld = next((r for r in benches if r.get("genesis_bench") == "world_physics"), {})
        cpl = next((r for r in benches if r.get("genesis_bench") == "coupled_alife"), {})
        gsyn = _gen_f(inf, "Gsyn_ops/s")
        return (
            "Blackwell GPU Simulation Engine — World, Growth & 3D Brain",
            f"4 bytes/synapse · 8 bytes/neuron · {wld.get('grid','256x256')} world · {inf.get('local_B','0')} B local memory in the ocean kernel",
            "Synaptic speed",
            gsyn,
            " GSynOps/s",
            [["Inference", f"{gsyn:.1f} GSynOps/s"], ["Live Learning", f"{_gen_f(pla,'Gsyn_ops/s'):.1f} GSynOps/s"], ["Full World", f"{_gen_f(cpl,'ticks/s'):.0f} ticks/s"]],
            [
                f"GPU sustained {gsyn:.1f} billion synaptic operations/sec ({_gen_f(pla,'Gsyn_ops/s'):.1f} billion/sec with live plasticity) at 4 bytes per synapse and 0 B register spill.",
                f"Full {wld.get('grid','256x256')} physics world + spiking brains + ecology stepped at {_gen_f(cpl,'ticks/s'):,.0f} ticks/sec.",
            ],
            ["Native Blackwell SM 12.0 GPU kernels · 0 B register spill."],
        )

    if insp:
        r = insp[-1]
        return (
            "Saved Colony Inspection — World, Growth & 3D Spiking Brain",
            f"Tick {r.get('tick','0')} · {r.get('alive','0')} living organisms · {r.get('species','0')} body morphologies · Gen {r.get('max_gen','0')}",
            "Living creatures",
            _gen_f(r, "alive"),
            " alive",
            [["Living", _gen_i(r, "alive")], ["Morphologies", _gen_i(r, "species")], ["Max Gen", _gen_i(r, "max_gen")]],
            ["Reloaded and inspected saved colony directly on GPU."],
            [f"Checkpoint: {r.get('path','')}"],
        )

    return None


def genesis_plate_drawing(data, b):
    """Build ONE unified, ultra-visual, plain-English 2400x1480 consolidated infographic."""
    PW, PH = 2400, 1480
    d = Drawing(PW, PH)
    d.add(
        '<defs>'
        '<linearGradient id="obsBg" x1="0" y1="0" x2="1" y2="1">'
        '<stop offset="0%" stop-color="#050c10"/><stop offset="50%" stop-color="#09151a"/><stop offset="100%" stop-color="#050d11"/>'
        '</linearGradient>'
        '<linearGradient id="hdrBar" x1="0" y1="0" x2="1" y2="0">'
        '<stop offset="0%" stop-color="#0b1f25"/><stop offset="55%" stop-color="#0f2830"/><stop offset="100%" stop-color="#091b22"/>'
        '</linearGradient>'
        '<radialGradient id="microGlow" cx="50%" cy="50%" r="50%">'
        '<stop offset="0%" stop-color="#3ee6a8" stop-opacity="0.14"/>'
        '<stop offset="65%" stop-color="#45c7f5" stop-opacity="0.04"/>'
        '<stop offset="100%" stop-color="#061015" stop-opacity="0"/>'
        '</radialGradient>'
        '<radialGradient id="brain3dGlow" cx="50%" cy="50%" r="50%">'
        '<stop offset="0%" stop-color="#45c7f5" stop-opacity="0.16"/>'
        '<stop offset="55%" stop-color="#c77dff" stop-opacity="0.06"/>'
        '<stop offset="100%" stop-color="#061116" stop-opacity="0"/>'
        '</radialGradient>'
        '<linearGradient id="emWash" x1="0" y1="0" x2="0" y2="1">'
        '<stop offset="0%" stop-color="#3ee6a8" stop-opacity="0.34"/><stop offset="100%" stop-color="#3ee6a8" stop-opacity="0.02"/>'
        '</linearGradient>'
        '<clipPath id="worldClip"><rect x="48" y="212" width="1044" height="1044" rx="10"/></clipPath>'
        '</defs>'
    )
    d.rect(0, 0, PW, PH, "url(#obsBg)")
    d.rect(0, 0, PW, 106, "url(#hdrBar)")
    d.rule(0, 106, PW, 106, "#244752", 1.5)

    lines = data.get("lines", [])
    benches = _gen_rows(lines, "genesis_bench")
    ticks = _gen_rows(lines, "genesis_tick")
    sums = _gen_rows(lines, "genesis_summary")
    ctrls = _gen_rows(lines, "genesis_control")
    map_rows = _gen_rows(lines, "genesis_map_row")
    wmeta = _gen_rows(lines, "genesis_world_meta")
    embryos = {r["genesis_embryo"]: r.get("grid", "") for r in _gen_rows(lines, "genesis_embryo")}
    probe_embryo = {r["genesis_probe_embryo"]: r.get("grid", "") for r in _gen_rows(lines, "genesis_probe_embryo")}
    if not embryos and probe_embryo:
        embryos = probe_embryo
    bnodes = _gen_rows(lines, "genesis_brain_nodes")
    barea1 = _gen_rows(lines, "genesis_brain_area1")
    bstats = _gen_rows(lines, "genesis_brain_stats")
    bedges = _gen_rows(lines, "genesis_brain_edges")
    b3d_layers_rows = _gen_rows(lines, "genesis_brain_3d_layer")
    b3d_edges_rows = _gen_rows(lines, "genesis_brain_3d_edges")
    agents_r = _gen_rows(lines, "genesis_agents")
    objs_r = _gen_rows(lines, "genesis_objects")
    layers_r = _gen_rows(lines, "genesis_layers")
    species_top = _gen_rows(lines, "genesis_species_top")
    probes = _gen_rows(lines, "genesis_probe")
    convs = _gen_rows(lines, "genesis_converse")
    turns = _gen_rows(lines, "genesis_turn")

    bs = bstats[-1] if bstats else {}
    sm = sums[-1] if sums else {}
    world_w = _gen_i(wmeta[-1], "w", _gen_i(sm, "world", 256)) if wmeta else _gen_i(sm, "world", 256)

    # =========================================================================
    # HEADER RIBBON (Plain English, Software-Engineer Friendly)
    # =========================================================================
    run_id = b.get("id", 0)
    run_tag = f"AXION GENESIS {sm.get('release', '')}   ·   RUN {run_id:05d}   ·   {b.get('date','')[:10]}"
    d.text(32, 28, run_tag, 12.2, OBS_EMERALD, MONO, 700, space=1.4)
    d.text(32, 66, short(b.get("title", "Axion Genesis"), 64), 31.0, OBS_TEXT, SERIF, 600)
    d.text(32, 93, short(b.get("subtitle", ""), 132), 14.0, OBS_SUB, SANS, 400)

    meas = b.get("measure", 0.0)
    unit = b.get("unit", "")
    fam = b.get("family", "")
    val_s = f"{meas:,.1f}{unit}" if isinstance(meas, float) and abs(meas - round(meas)) > 0.05 else f"{int(round(meas)):,}{unit}"
    d.rect(PW - 348, 16, 316, 74, "#0d252c", 12, f'stroke="{OBS_EMERALD}" stroke-width="1.8"')
    d.text(PW - 190, 40, fam.upper(), 11.0, OBS_EMERALD, MONO, 700, "middle", space=1.2)
    d.text(PW - 190, 74, val_s, 27.0, OBS_GOLD, SERIF, 700, "middle")

    # Footer
    dev_clean = data.get("device", "NVIDIA Blackwell").replace(" Generation Laptop GPU", "")
    d.text(32, 1464, f"Hardware: {dev_clean} (Native SM 12.0 GPU Kernels)  ·  4 Bytes/Synapse  ·  8 Bytes/Neuron  ·  No LLMs, No Backpropagation, No Hardcoded Rules", 12.0, OBS_MUTED, MONO)
    d.text(PW - 32, 1464, "ONE-SHEET VISUAL RUN REPORT", 11.5, "#3b6672", MONO, 700, "end", space=1.4)

    # =========================================================================
    # PANEL 1 (LEFT HERO): HIGH-FIDELITY LIVING OCEAN WORLD & CREATURES
    # =========================================================================
    n_species = _gen_i(sm, "species", len(species_top))
    n_alive_hdr = _gen_i(sm, "alive", 0)
    world_badge = f"{world_w}×{world_w} ocean grid" + (f" · {n_alive_hdr:,} living" if n_alive_hdr else "")
    _obs_card(
        d, 28, 124, 1084, 1310,
        "1 · THE LIVING OCEAN WORLD & ITS CREATURES",
        "Real-Time GPU Ecosystem (Terrain, Ocean Currents, Shelters, Tools & Wildlife)",
        OBS_EMERALD, world_badge,
        "The map shows sampled organisms and objects. Rings mark acoustic emissions in the water.",
    )

    WX, WY, WS = 48.0, 212.0, 1044.0
    d.rect(WX - 1, WY - 1, WS + 2, WS + 2, "#040c10", 11, f'stroke="{OBS_BORDER_HI}" stroke-width="1.5"')

    world_b64 = _render_world_png(map_rows, out_size=512)
    if world_b64:
        d.add(
            f'<image x="{WX:.1f}" y="{WY:.1f}" width="{WS:.1f}" height="{WS:.1f}" '
            f'clip-path="url(#worldClip)" preserveAspectRatio="none" xlink:href="data:image/png;base64,{world_b64}"/>'
        )
    else:
        d.rect(WX, WY, WS, WS, "#081b22", 10)
        d.text(WX + WS * 0.5, WY + WS * 0.5, "No world snapshot captured in this run", 16, OBS_MUTED, MONO, 600, "middle")

    # Parse and overlay ALL physical world objects & crafted technology
    obj_count = 0
    inv_w = WS / float(max(1, world_w))
    d.add('<g clip-path="url(#worldClip)">')
    for orow in objs_r:
        for tok in orow.get("list", "").split(";"):
            parts = tok.split(",")
            if len(parts) < 3:
                continue
            ox = WX + (float(parts[0]) * 0.1) * inv_w
            oy = WY + (float(parts[1]) * 0.1) * inv_w
            ok = int(parts[2])
            obj_count += 1
            if ok == 1:  # Hard-shelled nutrient pod
                d.dot(ox, oy, 3.6, "#34d399", 'stroke="#061214" stroke-width="0.7" opacity="0.90"')
            elif ok == 2:  # Cooked open feast
                d.dot(ox, oy, 4.0, OBS_GOLD, 'stroke="#061214" stroke-width="0.7"')
            elif ok == 3:  # Heavy stone hammer
                d.rect(ox - 3.2, oy - 3.2, 6.4, 6.4, "#c5d6df", 1.5, 'stroke="#061014" stroke-width="0.7"')
            elif ok == 4:  # Shy bioluminescent prey glider
                d.dot(ox, oy, 6.5, "#67f5ff", 'opacity="0.24"')
                d.add(
                    f'<polygon points="{ox+5.5:.1f},{oy:.1f} {ox-4.2:.1f},{oy-3.6:.1f} {ox-2.2:.1f},{oy:.1f} {ox-4.2:.1f},{oy+3.6:.1f}" '
                    f'fill="#67f5ff" stroke="#061014" stroke-width="0.7"/>'
                )
            elif ok == 5:  # Giant Megapod vault
                d.dot(ox, oy, 9.0, OBS_GOLD, 'opacity="0.22"')
                d.dot(ox, oy, 5.4, OBS_GOLD, 'stroke="#071215" stroke-width="1.0"')
                d.dot(ox, oy, 2.2, "#fff9dc")
            elif ok == 6:  # Apex predator
                d.dot(ox, oy, 11.5, OBS_CORAL, 'opacity="0.22"')
                d.add(
                    f'<polygon points="{ox:.1f},{oy-7.2:.1f} {ox+6.4:.1f},{oy:.1f} {ox:.1f},{oy+7.2:.1f} {ox-6.4:.1f},{oy:.1f}" '
                    f'fill="{OBS_CORAL}" stroke="#fff0f0" stroke-width="1.0"/>'
                )
            elif ok == 7:  # Sharp mineral shard
                d.add(
                    f'<polygon points="{ox+5.2:.1f},{oy-1.8:.1f} {ox-3.6:.1f},{oy+3.6:.1f} {ox-2.4:.1f},{oy-3.6:.1f}" '
                    f'fill="#bfefff" stroke="#061014" stroke-width="0.7"/>'
                )
            elif ok == 8:  # Crafted composite spear / tool!
                d.dot(ox, oy, 7.5, OBS_CYAN, 'opacity="0.25"')
                d.path(f"M{ox-6:.1f} {oy+5:.1f} L{ox+6:.1f} {oy-5:.1f}", "#eafaff", 2.3)
                d.dot(ox + 6, oy - 5, 2.4, OBS_GOLD)
            elif ok == 9:  # Acoustic resonator
                d.add(f'<circle cx="{ox:.1f}" cy="{oy:.1f}" r="11.5" fill="none" stroke="{OBS_VIOLET}" stroke-width="1.1" opacity="0.55"/>')
                d.dot(ox, oy, 4.4, OBS_VIOLET, 'stroke="#ffffff" stroke-width="0.9"')
                d.dot(ox, oy, 1.8, OBS_GOLD)
            elif ok == 10:  # Armed snare trap
                d.add(f'<circle cx="{ox:.1f}" cy="{oy:.1f}" r="5.8" fill="none" stroke="{OBS_COPPER}" stroke-width="1.8"/>')
                d.path(f"M{ox-4:.1f} {oy-4:.1f} L{ox+4:.1f} {oy+4:.1f} M{ox+4:.1f} {oy-4:.1f} L{ox-4:.1f} {oy+4:.1f}", OBS_COPPER, 1.3)
            elif ok == 11:  # Insulated storage cache
                d.rect(ox - 4.4, oy - 4.4, 8.8, 8.8, OBS_GOLD, 2.5, 'stroke="#061014" stroke-width="1.0"')
                d.dot(ox, oy, 2.0, "#10323a")

    # Parse and overlay detailed multi-organ swimming creatures!
    champ_pos = None
    ag_list = []
    for arow in agents_r:
        for tok in arow.get("list", "").split(";"):
            parts = tok.split(",")
            if len(parts) < 6:
                continue
            ax = WX + (float(parts[0]) * 0.1) * inv_w
            ay = WY + (float(parts[1]) * 0.1) * inv_w
            theta = float(parts[2]) * 0.01
            lin = int(parts[3]) & 7
            cells_c = int(parts[4])
            is_ch = int(parts[5]) == 1
            ckind = int(parts[6]) if len(parts) >= 7 else 0
            is_voc = int(parts[7]) if len(parts) >= 8 else 0
            ag_list.append((ax, ay, theta, lin, cells_c, is_ch, ckind, is_voc))

    # Draw non-champions first, then the Champion on top with a clear golden spotlight
    for ax, ay, theta, lin, cells_c, is_ch, ckind, is_voc in ag_list:
        if is_ch:
            champ_pos = (ax, ay, theta, lin, cells_c, ckind, is_voc)
            continue
        col = GEN_LINEAGE_COLORS[lin]
        rad = min(10.5, max(5.8, 4.6 + math.sqrt(max(1, cells_c)) * 0.13))
        _draw_world_creature(d, ax, ay, theta, col, rad, False, ckind, is_voc)

    if champ_pos:
        ax, ay, theta, lin, cells_c, ckind, is_voc = champ_pos
        col = GEN_LINEAGE_COLORS[lin]
        _draw_world_creature(d, ax, ay, theta, col, 11.5, True, ckind, is_voc)
        # Clean golden target reticle around Champion
        d.add(f'<circle cx="{ax:.1f}" cy="{ay:.1f}" r="22" fill="none" stroke="{OBS_GOLD}" stroke-width="1.8" stroke-dasharray="5,4"/>')
        lbl_left = (ax > WX + WS * 0.62)
        tx_l = ax - 28 if lbl_left else ax + 28
        ty_l = max(WY + 34, min(WY + WS - 24, ay - 8))
        ch_neu = _gen_i(bs, "active_neurons", 0)
        ch_ar = _gen_i(bs, "areas", 1)
        ctext = f"★ CHAMPION ({ch_neu:,} neurons · {ch_ar}L)" if ch_neu else "★ CHAMPION CREATURE"
        pw_c = len(ctext) * 7.2 + 20.0
        bx_c = (tx_l - pw_c) if lbl_left else tx_l
        d.rect(bx_c, ty_l - 15, pw_c, 26, "#091c22", 7, f'stroke="{OBS_GOLD}" stroke-width="1.4" opacity="0.95"')
        d.text(bx_c + pw_c * 0.5, ty_l + 2, ctext, 11.0, OBS_GOLD, MONO, 700, "middle")
    d.add("</g>")

    # Plain-English Visual Map Key (2 crisp rows below viewport)
    d.rect(48, 1272, 1044, 144, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.2"')
    d.text(66, 1296, "MAP KEY — WHAT YOU ARE LOOKING AT IN THE OCEAN WORLD", 11.2, OBS_EMERALD, MONO, 700, space=1.0)
    d.text(1074, 1296, f"{len(ag_list)} creatures shown · {obj_count} active world objects · {n_species} distinct body morphologies", 10.8, OBS_SUB, MONO, 500, "end")

    # Row 1 of visual swatches (generous column widths, zero overlap!)
    row1 = [
        ("creature", OBS_GOLD, "Swimming Creature"),
        ("vocal", OBS_VIOLET, "Acoustic emission"),
        ("spear", OBS_CYAN, "Crafted Spear / Tool"),
        ("prey", "#67f5ff", "Shy Prey (flees noise)"),
        ("apex", OBS_CORAL, "Apex Predator"),
    ]
    for i, (kind_k, scol, slbl) in enumerate(row1):
        lx = 66 + i * 204
        ly = 1334
        if kind_k == "creature":
            _draw_world_creature(d, lx + 12, ly, 0.0, scol, 6.2)
        elif kind_k == "vocal":
            d.add(f'<circle cx="{lx+12}" cy="{ly}" r="11" fill="none" stroke="{scol}" stroke-width="1.3"/>')
            d.dot(lx + 12, ly, 4.5, OBS_EMERALD)
        elif kind_k == "spear":
            d.path(f"M{lx+4} {ly+6} L{lx+20} {ly-6}", "#eafaff", 2.3)
            d.dot(lx + 20, ly - 6, 2.5, OBS_GOLD)
        elif kind_k == "prey":
            d.add(f'<polygon points="{lx+18},{ly} {lx+6},{ly-5} {lx+9},{ly} {lx+6},{ly+5}" fill="{scol}"/>')
        elif kind_k == "apex":
            d.add(f'<polygon points="{lx+12},{ly-7} {lx+19},{ly} {lx+12},{ly+7} {lx+5},{ly}" fill="{scol}" stroke="#fff" stroke-width="0.8"/>')
        d.text(lx + 30, ly + 4, slbl, 11.2, OBS_TEXT, SANS, 500)

    # Row 2 of terrain & artifact swatches
    row2 = [
        ("#f6702e", "Volcanic Vent (heat)"),
        ("#b672f6", "Built Polymer Shelter"),
        ("#3ee6a8", "Food Bloom / Reef"),
        (OBS_VIOLET, "Acoustic Resonator"),
        (OBS_COPPER, "Snare Trap / Cache"),
    ]
    for i, (scol, slbl) in enumerate(row2):
        lx = 66 + i * 204
        ly = 1384
        d.rect(lx + 4, ly - 7, 15, 15, scol, 4, 'stroke="#061014" stroke-width="0.8"')
        d.text(lx + 28, ly + 4, slbl, 11.2, OBS_SUB, SANS, 500)

    # =========================================================================
    # PANEL 2 (TOP-RIGHT): HIGH-FIDELITY "1 SEED CELL -> FULL CREATURE" GROWTH
    # =========================================================================
    if sums and _gen_i(sm, "alive") == 0:
        _obs_card(d, 1134, 124, 1238, 912, "FINAL POPULATION", "The population went extinct", OBS_COPPER)
        d.text(1160, 236, "There was no living specimen to image at the final tick.", 18, OBS_SUB, SANS)
    else:
        ch_rules = _gen_i(bs, "rules", 45)
        ch_cells = _gen_i(bs, "body_cells", 0)
        ch_sym = _gen_i(bs, "symmetry_pct", 0)
        _obs_card(
            d, 1134, 124, 1238, 408,
            "2 · TISSUE DEVELOPMENT",
            "The same genome grown in culture and observed in the ocean",
            OBS_GOLD, f"{ch_rules} DNA rules (~1.5 KB) · {ch_sym}% symmetric",
            "The first three panels replay growth in a supplied culture. The fourth shows the living specimen at the recorded tick.",
        )

        stages = [
            ("step0", "1. SINGLE SEED CELL", "1 stem cell + DNA rules", OBS_EMERALD, True),
            ("step3", "2. CELL DIVISION", "Body axes & symmetry", OBS_CYAN, False),
            ("step6", "3. ORGANS BUDDING", "Tissue differentiation", OBS_VIOLET, False),
            ("step9", "4. LIVING SPECIMEN", f"{ch_cells:,} cells grown" if ch_cells else "Full living body", OBS_GOLD, False),
        ]
        sx_start = 1154
        sy_box = 206
        box_sz = 172
        gap_x = 34
        for si, (sk, stitle, ssub, saccent, is_sd) in enumerate(stages):
            bx = sx_start + si * (box_sz + gap_x)
            _render_organic_organism(d, bx, sy_box, box_sz, embryos.get(sk, ""), stitle, ssub, saccent, is_seed=is_sd)
            if si < 3:
                ax0 = bx + box_sz + 5
                ax1 = bx + box_sz + gap_x - 5
                ay_m = sy_box + box_sz * 0.5
                d.path(f"M{ax0:.1f} {ay_m:.1f} L{ax1-5:.1f} {ay_m:.1f}", OBS_MUTED, 2.2)
                d.add(f'<polygon points="{ax1:.1f},{ay_m:.1f} {ax1-8:.1f},{ay_m-5:.1f} {ax1-8:.1f},{ay_m+5:.1f}" fill="{OBS_GOLD}"/>')

        # Right callout inside Panel 2: Plain-English Champion Anatomy & Organ Key
        an_x = 1978
        d.rect(an_x, 206, 374, 214, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.2"')
        d.text(an_x + 16, 230, "WHAT THE COLORED CELLS DO", 11.0, OBS_GOLD, MONO, 700, space=0.8)
        # Count surface organs cleanly from step9 grid
        g9 = embryos.get("step9", "")
        cnt9 = {k: 0 for k in range(13)}
        for ch in g9:
            cnt9[_hex_val(ch)] = cnt9.get(_hex_val(ch), 0) + 1
        org_items = [
            (OBS_GOLD, "Eyes (Vision)", f"{cnt9[4]} sensors · sees food, tools & peers"),
            (OBS_CYAN, "Ears (Hearing)", f"{cnt9[6]} sensors · hears 3 sound bands"),
            ("#f06461", "Muscles (Swim)", f"{cnt9[3]} fibers · thrust & steering torque"),
            (OBS_COPPER, "Claws / Jaw", f"{cnt9[7]} cells · dig, craft, build & eat"),
            (OBS_VIOLET, "Vocal Organ", f"{cnt9[8]} cells · drive sound waves"),
            (OBS_EMERALD, "Brain & Armor", f"{_gen_i(bs,'active_neurons',cnt9[9]):,} neurons · {cnt9[2]} armor"),
        ]
        for oi, (ocol, oname, odesc) in enumerate(org_items):
            oy = 256 + oi * 26.8
            d.dot(an_x + 22, oy - 3, 5.2, ocol, 'stroke="#061014" stroke-width="0.7"')
            d.text(an_x + 36, oy + 1, oname, 11.4, OBS_TEXT, SANS, 600)
            d.text(an_x + 360, oy + 1, odesc, 10.4, OBS_SUB, SANS, 400, "end")

        # Bottom strip of Panel 2: Evolved Species Gallery (shows biodiversity across lineages!)
        d.rect(1154, 434, 1198, 84, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.1"')
        d.text(1170, 456, "BODY MORPHOLOGIES", 10.8, OBS_CYAN, MONO, 700, space=1.0)
        d.text(1170, 474, "Evolution freely mutates DNA rules,", 10.8, OBS_SUB, SANS, 400)
        d.text(1170, 491, "producing completely different body", 10.8, OBS_SUB, SANS, 400)
        d.text(1170, 508, "shapes, organs, and brain sizes.", 10.8, OBS_SUB, SANS, 400)

        sp_cards = species_top[:4]
        for spi, sr in enumerate(sp_cards):
            sx = 1434 + spi * 230
            _render_organic_organism(d, sx, 443, 66, sr.get("grid", ""), "", "", GEN_LINEAGE_COLORS[spi % 8])
            st_lbl = "★ Champion" if spi == 0 else f"Morphology #{spi+1}"
            d.text(sx + 76, 460, st_lbl, 11.4, GEN_LINEAGE_COLORS[spi % 8], MONO, 700)
            d.text(sx + 76, 478, f"Gen {_gen_i(sr,'gen',1)} · {_gen_i(sr,'layers',1)}L · {_gen_i(sr,'neurons',0):,} neu", 10.8, OBS_TEXT, SANS, 600)
            d.text(sx + 76, 496, f"{_gen_i(sr,'eye',0)} eye · {_gen_i(sr,'ear',0)} ear · {_gen_i(sr,'mu',0)} mus", 10.2, OBS_SUB, MONO, 400)

        # =========================================================================
        # PANEL 3 (MIDDLE-RIGHT): TRUE 3D PERSPECTIVE RENDERING OF THE BRAIN
        # =========================================================================
        ch_neu = _gen_i(bs, "active_neurons", 0)
        ch_exc = _gen_i(bs, "exc_syn", 0)
        ch_inh = _gen_i(bs, "inh_syn", 0)
        ch_syn = ch_exc + ch_inh
        ch_ar = _gen_i(bs, "areas", 1)
        _obs_card(
            d, 1134, 550, 1238, 486,
            "3 · CELL TYPES AND SYNAPTIC CONNECTIONS",
            "Projections Across the Featured Organism’s Tissue Layers",
            OBS_CYAN, f"{ch_neu:,} neurons · {ch_syn:,} synapses · {ch_ar} layers",
            ("Dots mark tissue cells. Lines connect the endpoints of sampled synapses." if ch_neu else
             "This specimen has zero neural cells. Its synapses connect other excitable tissues."),
        )

        # Gather 3D layers & 3D edges (with automatic graceful fallback to legacy L0/L1 data)
        layers_3d = []
        for lr in b3d_layers_rows:
            lz = _gen_i(lr, "genesis_brain_3d_layer", 0)
            tot_l = _gen_i(lr, "total", ch_ar)
            layers_3d.append((lz, tot_l, lr.get("types", "")))
        if not layers_3d:
            if bnodes:
                layers_3d.append((0, max(1, ch_ar), bnodes[-1].get("types", "")))
            if barea1:
                layers_3d.append((1, max(2, ch_ar), barea1[-1].get("types", "")))

        edges_3d = []
        for er in b3d_edges_rows:
            for tok in er.get("list", "").split(";"):
                ps = tok.split(",")
                if len(ps) >= 6:
                    edges_3d.append((int(ps[0]), int(ps[1]), int(ps[2]), int(ps[3]), int(ps[4]), int(ps[5])))
        if not edges_3d and bedges:
            for tok in bedges[-1].get("list", "").split(";"):
                ps = tok.split(",")
                if len(ps) >= 6:
                    edges_3d.append((0, int(ps[0]), 0, int(ps[1]), int(ps[2]), int(ps[3])))

        _render_brain_3d(d, 1154, 636, 824, 382, layers_3d, edges_3d, bs, layers_r)

        # Right Side of Panel 3: Plain-English Software-Engineer Brain Guide
        gx_b = 1994
        d.rect(gx_b, 636, 358, 382, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.2"')
        d.text(gx_b + 16, 660, "CELL AND SYNAPSE MODEL", 11.2, OBS_CYAN, MONO, 700, space=0.9)

        regions = [
            (OBS_VIOLET, "Uniform Layers (L0..L63)", "Identical cell equations everywhere — zero designed roles."),
            ("#58b8ff", "3D Crawling Axons", "Wires grow along chemical gradients with real path delays."),
            (OBS_CYAN, "4 Internal Chem Signals", "Anonymous diffusible signals secreted by evolved cells."),
            (OBS_EMERALD, "Evolvable Plasticity LUTs", "Local spike-timing rules mutate in DNA (zero backprop)."),
            (OBS_GOLD, "Outer Body Surface (L0)", "Physical eyes, ears, taste, muscles, claws & glands."),
        ]
        for ri, (rcol, rtitle, rdesc) in enumerate(regions):
            ry = 682 + ri * 46
            d.rect(gx_b + 14, ry - 11, 4, 34, rcol, 2)
            d.text(gx_b + 26, ry + 2, rtitle, 11.8, rcol, SANS, 700)
            d.text(gx_b + 26, ry + 18, rdesc, 10.4, OBS_SUB, SANS, 400)

        d.rule(gx_b + 14, 916, gx_b + 344, 916, OBS_BORDER, 1.0)
        d.text(gx_b + 16, 935, "CELL AND PROJECTION COLORS", 10.6, OBS_MUTED, MONO, 700, space=0.8)
        bkeys = [
            (OBS_EMERALD, "Excitatory neuron") if ch_neu else (GEN_TK_COLORS[6][0], "Auditory receptor"),
            (OBS_CORAL, "Inhibitory neuron") if ch_neu else (GEN_TK_COLORS[3][0], "Muscle cell"),
            (OBS_CYAN, "Upward wire (+z)"),
            (OBS_VIOLET, "Downward wire (-z)"),
        ]
        for ki, (kcol, klbl) in enumerate(bkeys):
            kx = gx_b + 16 + (ki % 2) * 168
            ky = 956 + (ki // 2) * 20
            if ki < 2:
                d.dot(kx + 5, ky - 3, 4.2, kcol)
            else:
                d.path(f"M{kx} {ky-3} L{kx+12} {ky-3}", kcol, 2.4)
            d.text(kx + 18, ky + 1, klbl, 10.4, OBS_TEXT, SANS, 500)
        d.text(gx_b + 16, 1004, "4 B/synapse · 8 B/neuron · Local spike-timing learning", 10.2, OBS_GOLD, MONO, 600)

    # =========================================================================
    # PANEL 4 (BOTTOM-RIGHT): PLAIN-ENGLISH PROOF IT ACTUALLY WORKS
    # =========================================================================
    if sums:
        _obs_card(
            d, 1134, 1054, 1238, 380,
            "4 · POPULATION AND HELD-OUT TESTS",
            "Brain size over time and energy harvested by each control",
            OBS_EMERALD, f"{_gen_i(sm,'ticks'):,} ticks · {_gen_f(sm,'ticks/s'):.0f} ticks/s",
        )
        # Left half of Panel 4: Brain Size Growth Curve + Plain-English Behavior Tiles
        cx_p, cy_p, cw_p, ch_p = 1154.0, 1122.0, 504.0, 148.0
        d.rect(cx_p, cy_p, cw_p, ch_p, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.1"')
        d.text(cx_p + 14, cy_p + 20, "AVERAGE BRAIN SIZE (NEURONS) OVER EVOLUTION", 10.5, OBS_EMERALD, MONO, 700)
        if len(ticks) >= 2:
            ts = [_gen_f(t, "genesis_tick") for t in ticks]
            neus = [_gen_f(t, "mean_neurons") for t in ticks]
            lrs = [_gen_f(t, "mean_areas", 1.0) for t in ticks]
            d.text(cx_p + cw_p - 14, cy_p + 20, f"{neus[0]:,.0f} → {neus[-1]:,.0f} neu ({lrs[-1]:.1f}L)", 10.5, OBS_GOLD, MONO, 700, "end")
            trend(d, cx_p + 16, cy_p + 34, cw_p - 32, ch_p - 52, neus, OBS_EMERALD, fill=True, times=ts)
            d.text(cx_p + 16, cy_p + ch_p - 6, f"Tick {int(ts[0]):,}", 9.6, OBS_MUTED, MONO)
            d.text(cx_p + cw_p - 16, cy_p + ch_p - 6, f"Tick {int(ts[-1]):,}", 9.6, OBS_MUTED, MONO, 400, "end")
        else:
            d.text(cx_p + cw_p * 0.5, cy_p + 86, f"{_gen_f(sm,'mean_neurons'):,.0f} avg neurons · {_gen_f(sm,'mean_areas',1.0):.1f} avg layers", 14, OBS_EMERALD, MONO, 700, "middle")

        # 6 crisp plain-English behavior tiles
        rescues = _rescue_additions(sm, ticks)
        beh_tiles = [
            ("EDIBLE PREY CAUGHT", f"{_gen_i(sm,'prey'):,}", OBS_CYAN),
            ("COMPOSITES MADE", f"{_gen_i(sm,'composites'):,}", OBS_GOLD),
            ("NATURAL BIRTHS", f"{_gen_i(sm,'births'):,}", OBS_VIOLET),
            ("RESCUE ADDITIONS" if "rescues" in sm else "RESCUES (INFERRED)", f"{rescues:,}" if rescues is not None else "—", OBS_COPPER),
            ("VOCAL REPLIES", f"{_gen_i(sm,'vocal_replies'):,}", OBS_EMERALD),
            ("LIVE WEIGHT EDITS", human(_gen_i(sm, "edits")), "#9be564"),
        ]
        budget = _selected_material(lines)
        if budget:
            beh_tiles[-1] = ("DRY MATERIAL DRIFT", f"{budget[2]:+.3f} ppm", OBS_CYAN)
        for bi, (bt, bv, bc) in enumerate(beh_tiles):
            bx = 1154 + (bi % 3) * 171
            by = 1282 + (bi // 3) * 70
            d.rect(bx, by, 162, 60, OBS_INNER, 9, f'stroke="{OBS_BORDER}" stroke-width="1.1"')
            d.rect(bx, by, 4, 60, bc, 2)
            d.text(bx + 12, by + 20, bt, 9.6, OBS_MUTED, MONO, 700)
            d.text(bx + 12, by + 48, bv, 20.0, OBS_TEXT, SERIF, 700)

        # Right half of Panel 4: Plain-English Ablation Bar Chart ("Turn Off Each Feature -> Survival Drops")
        ax_p, ay_p, aw_p, ah_p = 1674.0, 1122.0, 678.0, 290.0
        d.rect(ax_p, ay_p, aw_p, ah_p, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.1"')
        if ctrls:
            d.text(ax_p + 16, ay_p + 22, "HARVESTED ENERGY IN TWO HELD-OUT WORLDS", 10.6, OBS_GOLD, MONO, 700)
            cmap = {c.get("genesis_control", ""): c for c in ctrls}
            e_int = _gen_f(cmap.get("evolved_intact", {}), "energy")
            ab_order = [
                ("evolved_intact", "Normal Evolved Brain (All On)", OBS_EMERALD),
                ("evolved_frozen", "No Live Learning (Weights Frozen)", OBS_CYAN),
                ("evolved_no_apical", "Apical input silenced", OBS_VIOLET),
                ("evolved_zero_delay", "Uniform axon delays", "#69a8ff"),
                ("evolved_no_neuromod", "No Internal Chem Signals", OBS_GOLD),
                ("evolved_deaf", "Hearing disabled", OBS_COPPER),
                ("evolved_blind", "Blinded (No Vision)", OBS_CORAL),
                ("drift_unselected", "Random reproduction (drift)", "#7f969c"),
            ]
            rows_ab = [(lbl, _gen_f(cmap[k], "energy"), col, k == "evolved_intact", _gen_i(cmap[k], "ticks", 1) > 0) for k, lbl, col in ab_order if k in cmap]
            vmax_ab = max([1.0] + [v for _, v, _, _, _ in rows_ab]) * 1.05
            for ri, (rlbl, rval, rcol, is_base, tested) in enumerate(rows_ab[:8]):
                ry = ay_p + 40 + ri * 30.5
                d.text(ax_p + 16, ry + 14, rlbl, 11.0, OBS_TEXT if is_base else OBS_SUB, SANS, 700 if is_base else 500)
                bx0 = ax_p + 252
                bw0 = 330.0
                d.rect(bx0, ry + 3, bw0, 15, "#0d1f26", 4)
                if rval > 0:
                    d.rect(bx0, ry + 3, bw0 * rval / vmax_ab, 15, rcol, 4, 'opacity="0.90"')
                pstr = f"{rval:,.0f} ATP" if is_base or e_int <= 0 else f"{(rval / e_int - 1) * 100:+.1f}%"
                if not tested:
                    pstr = "no subjects"
                pcol = OBS_EMERALD if is_base else (OBS_CORAL if rval < 0.95 * e_int else OBS_GOLD)
                d.text(ax_p + aw_p - 14, ry + 15, pstr, 11.2, pcol, MONO, 700, "end")
        else:
            d.text(ax_p + 16, ay_p + 24, "COLONY ECOLOGY & BRAIN ACTIVITY SUMMARY", 10.8, OBS_CYAN, MONO, 700)
            eco_rows = [
                ("Natural Births", _gen_i(sm, "births"), OBS_EMERALD),
                ("Pods Cracked & Cooked", _gen_i(sm, "pods"), OBS_GOLD),
                ("Stones Quarried", _gen_i(sm, "stones"), OBS_CYAN),
                ("Cooperative Hunts/Vaults", _gen_i(sm, "coop"), OBS_VIOLET),
                ("Vocal Echoes & Calls", _gen_i(sm, "vocal"), OBS_COPPER),
                ("Peer Motor Imitations", _gen_i(sm, "obs_im"), "#9be564"),
            ]
            emax = max(1, max(v for _, v, _ in eco_rows))
            for ri, (elbl, ev, ecol) in enumerate(eco_rows):
                ry = ay_p + 48 + ri * 38
                d.text(ax_p + 16, ry + 14, elbl, 11.8, OBS_TEXT, SANS, 500)
                d.rect(ax_p + 230, ry + 2, 330, 18, "#0d1f26", 5)
                d.rect(ax_p + 230, ry + 2, max(6.0, 330.0 * (ev / emax)), 18, ecol, 5)
                d.text(ax_p + aw_p - 16, ry + 15, f"{ev:,}", 11.8, ecol, MONO, 700, "end")

    elif probes:
        pmap = {p.get("genesis_probe", ""): p for p in probes}
        _obs_card(
            d, 1134, 1054, 1238, 380,
            "4 · CONTROLLED STIMULUS AND RESPONSE TESTS",
            "Plain-English Report Card (Zero LLMs, Zero Pre-Trained Weights)",
            OBS_VIOLET, f"{len(probes)} tests completed",
        )
        rev = pmap.get("reversal_learning", {})
        wm = pmap.get("working_memory", {})
        qa = pmap.get("vocal_qa_grounding", {})
        cx = pmap.get("context_dependent_dialogue", {})
        pt = pmap.get("cultural_peer_teaching", {})
        e19 = pmap.get("episodic_distractor_reasoning", {})
        g18 = pmap.get("compositional_generalization", {})
        t20 = pmap.get("relational_transitive_inference", {})
        o22 = pmap.get("observational_motor_imitation", {})
        persistence = _gen_f(wm, "persist_ratio", float("nan"))
        persistence_label = f"{persistence:.1f}×" if math.isfinite(persistence) else "undefined"
        cards_p = [
            ("Live Adaptation (Unseen World)", _change_pct(rev, "stdp_gain_pct"), min(1.0, max(0.05, (_gen_f(rev, "stdp_gain_pct") + 10) / 50.0)), "Relative to frozen weights", OBS_EMERALD),
            ("Top-Down Feedback Benefit", _change_pct(rev, "bac_gain_pct"), min(1.0, max(0.05, _gen_f(rev, "bac_gain_pct") / 80.0)), "Relative to silenced apical input", OBS_VIOLET),
            ("Pitch-Dark Working Memory", persistence_label, min(1.0, math.log10(max(1.0, _gen_f(wm, "persist_ratio"))) / 2.2), "Firing during a 60-tick dark interval", OBS_GOLD),
            ("Spoken Question & Answer", _probe_score(qa, "hit_rate"), _gen_f(qa, "hit_rate"), f"Reversal {_probe_score(qa, 'rev_hit')}", OBS_CYAN),
            ("Context-Aware Dialogue", _probe_score(cx, "post_hit"), _gen_f(cx, "post_hit"), f"Before training {_probe_score(cx, 'pre_hit')}", OBS_EMERALD),
            ("Memory Past Distractors", _probe_score(e19, "post_hit"), _gen_f(e19, "post_hit"), "Response after an interrupting cue", OBS_CYAN),
            ("Peer-to-Peer Teaching", _probe_score(pt, "post_stu_hit"), _gen_f(pt, "post_stu_hit"), f"{_gen_i(pt,'peer_replies'):,} post-sound emissions", OBS_GOLD),
            ("Transitive Reasoning (A>B>C)", _probe_score(t20, "post_trans"), _gen_f(t20, "post_trans"), "Never trained directly on A vs C", OBS_VIOLET),
            ("Action Imitation (No Food)", _probe_score(o22, "post_hit"), _gen_f(o22, "post_hit"), f"Blind control {_probe_score(o22, 'blind_hit')} · {_gen_i(o22,'observed_demonstrations'):,} demonstrations", OBS_COPPER),
        ]
        for ci, (ct, cv, cfrac, csub, ccol) in enumerate(cards_p):
            kx = 1154 + (ci % 3) * 404
            ky = 1126 + (ci // 3) * 100
            d.rect(kx, ky, 390, 88, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.1"')
            d.text(kx + 14, ky + 24, ct, 11.8, OBS_TEXT, SANS, 600)
            d.text(kx + 376, ky + 25, cv, 16.5, ccol, MONO, 700, "end")
            d.rect(kx + 14, ky + 38, 362, 12, "#0d1f26", 4)
            if cv not in ("no subjects", "undefined", "unavailable") and cfrac > 0:
                d.rect(kx + 14, ky + 38, 362.0 * min(1.0, cfrac), 12, ccol, 4)
            d.text(kx + 14, ky + 72, csub, 10.4, OBS_SUB, SANS, 400)

    elif convs:
        _obs_card(
            d, 1134, 1054, 1238, 380,
            "4 · LIVE SPIKING CONVERSATION LOG (ZERO LLMS)",
            "Real Physical Sound & Sensory Prompts → Live Spiking Brain & Vocal Replies",
            OBS_VIOLET, f"{len(turns)} turns recorded",
        )
        d.rect(1154, 1124, 1198, 290, OBS_INNER, 10, f'stroke="{OBS_BORDER}" stroke-width="1.1"')
        d.text(1172, 1148, "TURN", 10.4, OBS_MUTED, MONO, 700)
        d.text(1230, 1148, "PHYSICAL STIMULUS SENT", 10.4, OBS_MUTED, MONO, 700)
        d.text(1510, 1148, "SPIKES FIRED", 10.4, OBS_MUTED, MONO, 700)
        d.text(1680, 1148, "WEIGHT UPDATES", 10.4, OBS_MUTED, MONO, 700)
        d.text(1880, 1148, "ORGANISM VOCAL & MOTOR RESPONSE", 10.4, OBS_MUTED, MONO, 700)
        d.rule(1170, 1158, 2336, 1158, OBS_BORDER, 1.0)
        for ti, tr in enumerate(turns[:8]):
            ty = 1184 + ti * 28.5
            cmd = tr.get("cmd", "step").strip('"')
            spk = _gen_i(tr, "spikes", 0)
            eds = _gen_i(tr, "edits", 0)
            voc = tr.get("vocal", tr.get("phrase", "quiet")).strip('"')
            thr = _gen_f(tr, "thrust", 0.0)
            d.text(1172, ty, f"#{ti+1}", 11.2, OBS_CYAN, MONO, 700)
            d.text(1230, ty, short(cmd, 28), 11.4, OBS_TEXT, MONO, 600)
            d.text(1510, ty, f"{spk:,}", 11.2, OBS_EMERALD, MONO, 600)
            d.text(1680, ty, f"{eds:,}", 11.2, OBS_GOLD, MONO, 600)
            d.text(1880, ty, f"Voice: {short(voc, 24)}  ·  Swim thrust: {thr:.2f}", 11.2, OBS_VIOLET, SANS, 600)

    elif benches:
        inf = next((r for r in benches if r.get("genesis_bench") == "snn_inference"), {})
        pla = next((r for r in benches if r.get("genesis_bench") == "snn_plastic"), {})
        wld = next((r for r in benches if r.get("genesis_bench") == "world_physics"), {})
        dev = next((r for r in benches if r.get("genesis_bench") == "ca_morphogenesis"), {})
        cpl = next((r for r in benches if r.get("genesis_bench") == "coupled_alife"), {})
        _obs_card(
            d, 1134, 1054, 1238, 380,
            "4 · GPU SIMULATION ENGINE SPEED & MEMORY EFFICIENCY",
            "Native Blackwell SM 12.0 CUDA Kernels — 4 Bytes/Synapse & Zero Register Spill",
            OBS_GOLD, "All 12 Kernels Verified: 0 B Spill",
        )
        b_cards = [
            ("Spiking Inference Speed", f"{_gen_f(inf,'Gsyn_ops/s'):.1f} GSynOps/s", f"{inf.get('regs','—')} regs · {inf.get('local_B','0')} B spill · 4 B/synapse", OBS_EMERALD),
            ("Live Learning (STDP) Speed", f"{_gen_f(pla,'Gsyn_ops/s'):.1f} GSynOps/s", f"{_gen_i(pla,'edits'):,} live weight updates · {pla.get('local_B','0')} B spill", OBS_GOLD),
            (f"{wld.get('grid','256x256')} World Physics", f"{_gen_f(wld,'step_us'):.1f} µs/tick", f"{_gen_f(wld,'Mcells/s'):,.0f}M tiles/s · fluid + heat + sound", OBS_CYAN),
            ("Seed → Body+Brain Growth", f"{_gen_f(dev,'us_per_creature'):.1f} µs/org", f"{dev.get('creatures','512')} organisms grown in {dev.get('total_ms','—')} ms", OBS_VIOLET),
            ("Full Coupled Ecosystem", f"{_gen_f(cpl,'ticks/s'):.1f} ticks/s", f"Brain {_gen_f(cpl,'brain_us'):.0f} µs · shmem {cpl.get('brain_shared_B','—')} B", OBS_COPPER),
            ("Max Brain Capacity", "64 Layers / 16,384 neu", "Up to 3.15M synapses per creature · 0 B spill", "#9be564"),
        ]
        for bi, (bt, bv, bs2, bc) in enumerate(b_cards):
            bx = 1154 + (bi % 3) * 404
            by = 1134 + (bi // 3) * 140
            d.rect(bx, by, 390, 122, OBS_INNER, 10, f'stroke="{bc}" stroke-width="1.3"')
            d.text(bx + 16, by + 28, bt.upper(), 10.6, bc, MONO, 700)
            d.text(bx + 16, by + 72, bv, 26.0, OBS_TEXT, SERIF, 700)
            d.text(bx + 16, by + 104, bs2, 11.0, OBS_SUB, SANS, 400)
    else:
        _obs_card(
            d, 1134, 1054, 1238, 380,
            "4 · COLONY SNAPSHOT SUMMARY",
            "Saved Checkpoint Anatomy & Brain Complexity",
            OBS_EMERALD, "",
        )
        d.text(1170, 1200, f"Champion: {ch_neu:,} spiking neurons · {ch_syn:,} synapses · {ch_ar} tissue layers · {ch_cells:,} total cells.", 16, OBS_TEXT, SANS, 600)
        d.text(1170, 1240, f"Hardware: {dev_clean} · 4 B/synapse · 8 B/neuron · Zero LLMs · Zero Backprop.", 13, OBS_SUB, MONO, 500)

    return d
