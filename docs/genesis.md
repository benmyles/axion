# Axion Genesis — Pure-Emergence Architecture & Research Roadmap

Axion Genesis is an embodied, GPU-native Artificial Life and spiking-neuroscience simulator engineered for NVIDIA Blackwell (`SM 12.0`). Governed by [`AGENTS.md`](../AGENTS.md), its core philosophy is simple:

> **Provide universal physical & chemical laws in the world and minimal, uniform, evolvable cellular building blocks in the organism — then let natural selection invent bodies, brains, neuromodulation, planning, toolmaking, and language from a single seed cell.**

---

## 1. Minimal Seed & Uniform 3D Cellular Embryogenesis (`src/genesis_dna.cuh`)

Every founder begins as a tiny primitive 2–3 layer multicellular seed (`~24` mutable `CARule` entries, completely randomized `plast_lut[0..3]` and `bio_params[0..11]`), starting every lifetime from **one single stem cell** (`TK_STEM`) at `(8, 8, z=0)`:

- **Expandable CA-GRN Rulebook:** Up to `96` 16-byte rules (`OP_MITOSIS`, `OP_SIGNAL`, `OP_DIFF`, `OP_GROWTH_CONE`, `OP_APOPTOSIS`) conditioned on 4 diffusing local morphogen channels, cell state, tissue class, and embryonic/maturation stage. Rules mutate, cross over sexually, duplicate via Ohno gene duplication/divergence, and prune freely (`8..96` rules; `1..64` tissue layers).
- **100% Uniform Embryogenesis:** Zero forced interneuron migration ratios, zero hardcoded VTA coordinates, zero per-layer maturation schedules, and zero arbitrary organ-count penalty thresholds. `z = 0` forms the physical outer surface of the organism (sensors, effectors, armor), while `z = 1..63` form internal neural tissue layers.
- **Per-Cell Evolvable Biophysical Traits:** Each cell's `OP_DIFF` rule (`arg_b` bits) sets its intrinsic membrane/eligibility timescale (`slow_tau`) and short-term synaptic plasticity mode (`fast_plast`: STD vs. STF), identically on every layer `0..63`.
- **Uniform 3D Crawling Axon Growth Cones:** Every sensor and neuron crawls multi-branch axons through 3D morphogen space within physical reach (`|sz - tz| <= 4`, local `sz == tz` first), governed strictly by `OP_GROWTH_CONE` rules (`dir_mask`, `arg_a`, `arg_b`, `param0`, `param1`, `stage_pri`, `tag_bits`). Conduction delay (`0..7` substeps) equals crawled 3D axon path length; basal vs. apical targeting and receptor `rule_id` (`0..3`) are DNA-encoded.
- **Clean Linear Metabolic Upkeep:** Basal metabolic cost scales strictly linearly with physical surface cells, interior cells, synapses, and tissue mass.

---

## 2. Uniform Biophysical Spiking Substrate (`src/genesis_brain.cuh`)

Every neuron packs into **`8 bytes`** (`vs`, `va`, `ua`, 8-substep `ring`, `ema`, `tk`, `refrac`, `plat`, `slow_tau`, `fast_plast`), and every synapse packs into **`4 bytes`** (`pre`, signed 8-bit `w`, 7-bit `elig`, 3-bit `delay`, 1-bit `comp`, 2-bit `rule_id`, 3-bit `stp`). Cross-layer spike rings are double-buffered (`spike_ring` / `spike_ring_next`) for race-free Blackwell CTA execution at **`0 B` local memory spill** (`80 regs`, `5,192 B` shared memory).

**Every layer `0..63` executes the exact same biophysical laws:**
1. **Two-Compartment Spiking & 4-Synapse Coincident Dendritic Boost:** Basal (`comp=0`) and apical (`comp=1`) currents integrate with uniform `1/sqrt(K)` cable normalization. Coincident excitatory spikes within a 4-synapse `SynQuad` trigger a `+25%` local dendritic boost, and sustained apical depolarization (`va >= apic_thresh`) gates multiplicative somatic BAC amplification (`bac_gain`, silenced cleanly by `abl.silence_apical`).
2. **4 Anonymous Internal Diffusible Signaling Channels (`chem_sig[0..3]`):** Zero hardcoded dopamine, acetylcholine, norepinephrine, TD critics, or curiosity rewards. Spiking `TK_NEU_MOD` cells secrete signed pulses into `chem_sig[tid & 3]` (decayed exponentially each tick, clamped to `0` by `abl.silence_neuromod`). What drives `TK_NEU_MOD` — interoception, sensory change, internal feedback, or learned value predictors — is discovered purely by evolution.
3. **Universal Evolvable Local Plasticity LUT (`dna.plast_lut[rule_id]`):** Each synapse carries a 2-bit `rule_id` selecting both its evolvable 16-entry × 2-bit plasticity table and its anonymous chemical channel `chem_sig[rule_id]`. When `|elig| > 6`, the 4 local physical input bits are:
   - `b0`: STDP sign (`elig > 0` causal vs. acausal)
   - `b1`: apical dendritic plateau (`plat`)
   - `b2`: internal chemical signal active (`|sig_q| > 6`)
   - `b3`: signal polarity (`sig_q > 0`) when active, OR firing rate relative to setpoint (`ema > target_ema`) when unmodulated
   This 16-entry table allows evolution to discover 2-factor Hebbian/anti-Hebbian STDP, BCM/homeostatic scaling, apical-gated learning, 3-factor reward/error-gated learning, or inhibitory iSTDP with zero hardcoded learning equations — bounded by universal physical receptor soft-bounds and CaMKII eligibility tag consumption.
4. **Uniform DNA-Evolved Short-Term Plasticity (STD vs. STF) & Local Sprouting:** Cells with `fast_plast == 1` run facilitating vesicle dynamics (`stp: 2 → 7`) while `fast_plast == 0` cells run depressing dynamics (`stp: 6 → 1`), identically on any layer. Empty local Stripe-0 slots can sprout onto co-active neighbors every 64 ticks.
5. **Raw Embodied Sensing & Interoception:**
   - `TK_EYE`: Physical angular lens-cone optics (3-point center/left/right wedge at near/mid/far distances, occluded by walls, zero vision in pitch darkness `light < 0.10`).
   - `TK_EAR`: Physical binaural 4-wavefield mechano-acoustics (`acoust_v0`, `v1`, `v2`, `p` + local fluid flow/velocity) at lateral body offset — zero GPS compasses.
   - `TK_CHEM`: External local chemistry (`chem_a/b/c/d`) PLUS raw physical interoception (`last_d_atp`, `last_d_hp`, `body_temp - 0.5`, hunger `atp < 14`, carried/touched object).
   - `TK_MUSCLE` / `TK_GRASP` / `TK_GLAND`: Direct physical transduction of arriving spikes into thrust, center-of-mass lever-arm torque, digging/building/eating, catalysis, secretion, and raw acoustic wave emission — zero glottic WTA locks or air-sac shunts.

---

## 3. Closed-Mass Multi-Biome World Physics & Chemistry (`src/genesis_world.cuh`)

When evolution stalls, we invest in **world physics, conservation laws, and environmental affordances** — never creature shortcuts:

- **True Closed-Mass Elemental Cycle:** Dissolved inorganic mineral `chem_a` upwells onto sunlit reefs and continental shelves scaled by the global unsequestered nutrient pool (`wb.eco_state[2]`), converts via sunlight into `chem_b` and via geothermal heat/catalyst/kilns into `chem_c`, remineralizes 100% on natural decay, returns continuously via organism cellular respiration (`ATP burn → chem_a`), and recycles 100% on death (chemical plumes + physical edible `OBJ_FUEL` carcasses).
- **Multi-Biome Planetary Dynamics:** Sunlit coastal shelves, migrating nutrient upwelling reefs, dark cold abyssal trenches, ore ridges, geothermal vents, tidal gyres, hydrodynamic polymer fish-weirs, insulated thermal kilns, aperiodic 3-sun Trisolaran climate eras (syzygies & cryo-eclipses with barometric precursors), and roaming acoustic-precursor acid storms.
- **Physical Acoustics (Zero Semantic Cheats):** 4 damped 2D wavefields (`acoust_p`, `v0`, `v1`, `v2`) with wall and object echolocation reflections. No vocal band grants bonus food, predator immunity, or acid shielding.
- **Real Kinetic Predation & Compositional Objects:** Fast evasive `OBJ_PREY` (requiring real pursuit momentum, sharp tools, traps, or cornering against walls — zero stationary-rock catch!), autonomous wall-blocked `OBJ_APEX` predators, kinetic + sharp-tool inter-creature combat (strictly energy-conserving `gain <= 0.65 * stolen`), and property-driven craftable objects (`OBJ_STONE`, `OBJ_SHARD`, `OBJ_COMPOSITE`, `OBJ_TRAP`, `OBJ_BEACON`, `OBJ_CACHE`, `OBJ_POD`, `OBJ_MEGAPOD`).

---

## 4. Official Pure-Emergence Milestone Log

| Milestone | Key World / Engine Physics | Verified Results (`0 B` Spill, Blackwell SM 12.0) |
| :--- | :--- | :--- |
| **v59 (Published — Strict First-Law Thermodynamics, Acoustic Night & Mohs Tools)** | Sealed both hidden perpetual-motion energy loopholes (`synth_atp: 8.0 → 0.8` + strictly bounded death recycling & adult-only `age >= 120` carcasses); introduced pitch-black ~35% night/Cryo-Eclipse cycles (`light = 0.02`), silent laminar daytime prey vs. loud nocturnal thrashing prey + `1.60×` `v1` sonar & wavelength-dependent `v1/v2` wall reflections; Mohs hardness on calcified `OBJ_MEGAPOD` vaults (`0.02` solo bare-hand dmg -> tools/kilns/`>=2` coop allies required) + `2.5`-tile sharp spear reach + weathered coastal cobbles; scale-invariant `11.0%` reef (`128` reefs) & `1.2%` vent (`56` vents) coverage at `1024×1024`; lineage-preserving extinction guard; co-evolvable `birth_steps` (`6..48`) & realistic light neural mass (`0.0005`). | **`210.86 GSynOps/s` infer, `147.22 GSynOps/s` plastic, `32.79 µs` world, `858.1 ticks/s` coupled (`0 B` spill across all 5 SM 12.0 kernels!)** · Evolved `60,000` uninterrupted ticks (`1024×1024`, `Gen 1 → 284`, `197,850` natural births, **`ZERO` extinction-guard interventions!**) from minimal seed: `alive = 980/1,024`, `188` species, **`max 12` layers**, **`41` CA rules**, **`192` max fan-in**, all 7 organ types (`ear = 1.54`, `eye = 0.24`, `chem = 0.48`, `muscle = 3.19`, `grasp = 2.50`, `gland = 5.14`, `struct = 0.15`), **`5,006` live fleeing prey (`6.6×` v58!)**, **`5,113` tempered tools (`6.8×` v58!)**, **`1,575` composites**, **`160` traps**, **`964` beacons**, **`77` pods (`5` tool, `11` coop)**, **`55` apex kills**, **`2` kilns**, **`6.94M` echo hits**, **`9.58M` vocals (`1.15M` replies, `152k` mimics)**, `bites` cut `14×` (`115.8k`) · **Honest `1024×1024` Ablations:** **`Deaf -11.5%`** (flipped from `+0.7%`; **`-99.6%`** on `512×512` acoustic seed 596!), **`Frozen -8.7% (-42% built, -54% shared)`**, **`No-Apical -3.7%`**, **`Zero-Delay -24.1% prey`**, **`Drift -80.3% (-95.3% prey)`** · **`Assay 1` Reversal `+1.6%`**, **`1.434×` dark WM (`+4.46` East)**, **`12.8×` temporal sequence learning (`0.020 → 0.255`)**, **`10.6×` zero-shot transfer**, **`12.2%` MMN**, **`3.29×` episodic cue SNR**, **`60` prey / `41` pods (`8` tool, `25` coop)** in held-out agency probe. |
| **v58 (Published — Pure-Emergence Reset)** | Enshrined [`AGENTS.md`](../AGENTS.md); purged all hardcoded brain layers, neurotransmitters, vocal semantics, and organ-count multipliers; introduced minimal 2–3L blank-slate seed, 4 anonymous `chem_sig[0..3]` channels, universal 16×2b evolvable plasticity LUTs, raw physical interoception, angular lens-cone optics, true closed-mass respiration/remineralization/upwelling + carcass recycling, and Newtonian prey-pursuit physics. | **`270.73 GSynOps/s` infer, `189.61 GSynOps/s` plastic (`4×` speedup!), `1,147.6 ticks/s` coupled (`0 B` spill across all 5 SM 12.0 kernels!)** · Evolved `60,000` ticks (`1024×1024`, `Gen 1 → 299`, `312,398` births) from minimal seed: grew organically from **`2.45L` → `8.37L` (max `10L`)**, **`24.0` → `35.9` CA rules**, **`149.4` avg neurons**, **`154.2` mean / `192` max fan-in**, **`98%` bilateral symmetry**, spontaneous **`68% E / 32% I` balance (`67.6 PYR / 14.8 PV / 17.4 SST / 49.6 MOD`)**, compound eyes (`28.71`), **`424` apex kills**, **`762` prey**, **`677` pods**, **`4,935` composites**, **`4,588` beacons**, **`756` tempered tools**, **`403` traps**, **`1,830` cached feasts**, **`19` kiln smelts**, **`1,442` shelters**, **`1.62M` kinetic bites**, **`21.61B` LUT edits** · **Honest `1024×1024` Ablations:** **`Blind -51.2% E (-72% prey)`**, **`No-Internal-Sig -15.8% E (-49% prey, -69% built)`**, **`Zero-Delay -7.0% E (-48% prey)`**, **`Frozen -6.7% E (-43% prey)`**, **`Deaf -26% prey`**, **`No-Apical -5% prey`**, **`Drift -100.0% E`** · **`Assay 1` Reversal `+4.7%` STDP / `+2.1%` BAC**, **`+6.44` tiles dark WM**, **`Assay 21` pure `chem_sig` sep `+0.034` vs `0.000`**, **`Assay 22` `44.8%` sighted vs `1.7%` blind**. |

---

## 5. Pure-Emergence Roadmap (v60 → Beyond)

With strict First-Law thermodynamics, pitch-black acoustic ecology, and Mohs compositional physics validated at `0 B` spill, future iterations focus strictly on **world depth, physical causal chains, and multi-hundred-thousand-tick evolutionary scale**:

1. **v60 — Multi-Step Physical Causal Chains, Ecological Niches & Deep Encephalization:** Introduce physical multi-tile mechanisms (heavy boulders/sluice gates requiring `>= 2` synchronized pushers, persistent fluid-channeling weirs, heat-reactive composite metallurgy, distinct sunlit-pelagic vs. abyssal-cavern biomes so sighted diurnal and acoustic nocturnal specialists coexist and cross-breed into large-brained multimodal generalists, and multi-stage famine cycles where cached food and crafted tools are essential to survive).
2. **v61 — Emergent Social Signaling & Grounded Physical Coordination:** Create physical scenarios where real-world fitness depends on sharing non-local spatial/hazard information (e.g., obscured multi-creature cooperative megapod vaults, apex pack raids, and dark-water ambush predators with directional acoustic signatures) — still with ZERO vocal semantics or reward multipliers.
3. **v62+ — 250k–1M+ Tick Deep-Time Evolution & Open-Ended Speciation:** Leverage our `3,800+ ticks/s` (`256×256`) / `230+ ticks/s` (`512×512`) / `150+ ticks/s` (`1024×1024`) Blackwell throughput for multi-thousand-generation pure-emergence runs toward genuine autonomous planning, cumulative culture, and grounded language.
