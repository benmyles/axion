# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v65 — 300k-Tick / 236-Neuron Pure-Emergence World, Seed-to-Creature Growth & 13-Layer 554-Neuron 50,350-Synapse 3D Spiking Brain](journal/runs/00000008-genesis/infographic.webp)

---

## Core First-Principles Philosophy (`AGENTS.md`)

1. **Zero Layer-Index Specialization or Hardcoded Anatomy:** Every layer `0..63` in `brain_step_layer` (`src/genesis_brain.cuh`) runs the **exact same cellular equations**. `develop_organism_block` (`src/genesis_dna.cuh`) contains zero forced interneuron migration ratios, zero hardcoded cortical circuits, and zero pre-designed mammal seeds — founders start as a minimal 2–3 layer primitive seed (`~24` mutable rules, randomized plasticity LUTs & biophysical parameters) free to duplicate rules up to `96` and bud up to `64` layers (`16,384` neurons).
2. **Zero Hardcoded Neurotransmitters, Critics, Curiosity, or Mirror Neurons:** No hardcoded dopamine, acetylcholine, norepinephrine, TD value critics, curiosity bonuses, or vocal micro-controllers. Instead, organisms have minimal uniform building blocks:
   - **4 anonymous internal diffusible signaling channels** (`chem_sig[0..3]`) secreted strictly by evolved `TK_NEU_MOD` cells when they spike.
   - **Raw physical interoception & sensing** (`TK_EYE` physical lens-cone optics with zero dark vision, `TK_EAR` pure external binaural 4-wavefield + current hearing, `TK_CHEM` organic nutrient/toxin chemoreception + raw ATP/dATP/dHP/body-temperature/touch interoception).
   - **Evolvable 16-entry × 2-bit local plasticity LUTs** (`dna.plast_lut[0..3]`) reading local spike coincidence, apical plateau state, activity rate, and anonymous internal chemical concentration `chem_sig[rule_id]`, plus DNA-evolved cell-intrinsic timescales (`slow_tau`) and short-term facilitation/depression (`fast_plast`).
3. **Zero Semantic or Organ-Count Cheats in the World:** Sound is purely 4 physical 2D damped SOFAR-channel acoustic wavefields (`acoust_p`, `v0`, `v1`, `v2`). There are zero vocal-band reward multipliers and zero organ-count foraging/evasion dice rolls. Vision, hearing, muscles, brains, and technology earn fitness strictly through **real physics & chemistry**:
   - **True Closed-Mass Planetary Cycle:** Dissolved inorganic mineral `chem_a` upwells onto sunlit oligotrophic shelves & nomadic reef oases, photosynthesizes into `chem_b`, catalyzes at vents/kilns into `chem_c`, remineralizes 100% on decay, returns via organism respiration (`ATP burn → chem_a`), and recycles 100% on death (chemical plumes + physical edible `OBJ_FUEL` carcasses).
   - **Compositional Physics & Multi-Biome Geography:** Shallow-water hydrodynamics with quadratic drag and turbulent swimming wakes, tidal gyres, thermal conduction & polymer wall insulation, hydrodynamic fish-weirs, thermal kilns, permanent pitch-dark Midnight-Zone abyssal trenches, aperiodic 3-sun Trisolaran climate eras, barometric `acoust_p` storms, scale-invariant (`1/64`-tile) 360° 8-directional shy evasive `OBJ_PREY` and silent-day / loud-night `OBJ_APEX` predators, Newtonian collision & shell-fracture acoustic shockwaves, kinetic + sharp-tool inter-creature predation, and property-driven craftable objects (`hardness`, `thermal_cond`, `buoyancy`, `sharpness`, `bond_count`: `OBJ_STONE`, `OBJ_SHARD`, `OBJ_COMPOSITE`, `OBJ_TRAP`, `OBJ_BEACON`, `OBJ_CACHE`).
4. **Maximum Blackwell (`sm_120`) GPU Throughput:** Native Blackwell PTX/CUBIN kernels (`make NATIVE=1`) with **`0 B` local memory spill across all 12 GPU kernels**, `4 B/synapse`, `8 B/neuron`, 32-cell warp-tiled `v4.u32` (128-bit) synaptic slabs, concurrent 3-stream 3-tier dynamic work-stealing brain engine (`1-warp <=32`, `2-warp <=64`, `dense <=256`), and layer-parallel split morphogenesis (`dev_grow` → `dev_wire` → `dev_finish`) delivering **`7.6×–13.3×` speedup** on real evolved colonies (**up to `>1.9M` generations/day on a single 30W laptop GPU**).

---

## Latest Official Published Milestone — **Axion Genesis v65 (Blackwell `fp16` World + Brain Turbo, Thorp SOFAR Ocean Acoustics, Clear Pelagic Optics, Stag-Hunt Megaliths & 300,000-Tick / 236-Neuron Pure-Emergence Civilization)** (`examples/genesis-v65.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **300,000 uninterrupted ticks** (`30,000` Era-1 Cambrian seed at `829.1 ticks/s` with zero rescues + `270,000` Era-2 deep-time Challenge-2 crucible in **`8.4 min` at `535.4 ticks/s` with live NVENC AV1 capture — `+38.7%` faster than `v64` while evolving `2.07×` larger brains!** — **`1,030,379` total natural births** [`933,329` E2], **`ZERO` rescues across the final `189,000` continuous ticks**, reaching **`Gen 1,465`**!) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `16,384`-object, `128`-reef, `56`-vent)** world:

- **Blackwell SM 12.0 GPU Turbo & Pure-Physics Upgrades (`AGENTS.md` 100% Compliant, `0 B` Spill Across ALL 12 SM 12.0 Kernels):**
  - **Packed `fp16` World Buffers & Warp-Ballot Brain Engine (`include/axion/genesis.hpp`, `src/genesis_world.cuh`, `src/genesis_brain.cuh`):** Packed all 4 damped acoustic wavefields `[p, v0, v1, v2]` into `u64` `4×fp16` (`12,608 B` shmem vs. `15,200 B`), fluid flow `[vx, vy]` into `u32` `2×fp16`, `light` into `u16` `fp16`, and occupancy/object IDs into `u16` using native Blackwell `cvt.rn.f16.f32` / `red.global.add.noftz.f16` (`-35 MB` VRAM at `1024×1024`, **`1.30×` faster world physics**), while eliminating redundant per-layer barriers, switching shared atomics to `warp_or_u32` / `warp_ballot`, caching 4-substep local stripes in L1 (`L1::evict_last`), and restoring strict 4-tick volume-transmission consolidation (**`1.25×–1.26×` apples-to-apples coupled speedup on `v64` and `207 ns/layer` across `10,808` active layers on `v65`!**).
  - **Thorp/Stokes Frequency-Dependent SOFAR Ocean Acoustics ($\alpha \propto f^2$, Zero Vocal Semantics):** Distinct physical attenuation across frequency bands (`acoust_v0` ~35–45-tile long-range calls across `1024×1024`, `acoust_v2` ~25-tile mid-range, `acoust_v1` ~14-tile crisp local sonar, `acoust_p` barometric waves).
  - **Clear Pelagic Sunlit Optics & Newtonian Stag-Hunt Megalith Vaults (`src/genesis_world.cuh`, `src/genesis_brain.cuh`):** Extended sunlit clear-water `TK_EYE` horizon (`6 / 17 / 36` tiles, still 100% blind in darkness and occluded by walls) and hardened calcified `OBJ_MEGAPOD` vaults (`integrity = 3.60`, `hardness = 220`, `300/400 ATP` + `0.95` `chem_c` burst) with `0.60×` unbraced solo tool shear vs. `1.85×` cooperative counter-force bracing (`>= 2` allies).
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Verified Across ALL 12 GPU Kernels):**
  - `snn_inference`: **210.71 GSynOps/s** (`13.169 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **153.34 GSynOps/s** (`9.584 Gneuron-ticks/s`, `64 regs`, `0 B` spill — all-time record!)
  - `world_physics`: **`21.93 µs` (`2,989 Mcells/s`) @ `256×256`**, **`66.14 µs` (`3,964 Mcells/s`) @ `512×512`**, **`443.60 µs` (`2,364 Mcells/s`, `1.30×` vs. v64, `93,952 KiB`) @ `1024×1024`** (`64 regs`, `0 B` spill)
  - `coupled_alife`: **`3,074.1–3,284.1 ticks/s`** default `256×256` (**`6,428.8 ticks/s`** in `tests/genesis.py`!), **`923.0 ticks/s` (`1.26×`)** on `v64` @ `512×512` / **`477.3 ticks/s` (`1.25×`)** on `v64` @ `1024×1024`, **`567.3 ticks/s`** (`5,043` layers) @ `512×512` and **`292.8 ticks/s` (`10,808` active layers = `207 ns/layer`!)** @ `1024×1024` on **`236`-neuron `v65`**, and **`535.4 ticks/s` sustained over `270,000` ticks with live NVENC AV1 video recording!**
- **All-Time Pure-Emergence Brain Scale, Genome Complexity & Ecology Records (`Gen 1 → Gen 1,465`, `1,030,379` Total Births):**
  - **236-Neuron, 11.8-Layer Cortices & 88-Rule Genomes (`alive = 1,014/1,024`, `329` species, `329` lineages):** Mean active brain size MORE THAN DOUBLED over `v64` to **`235.8` neurons (`2.07×` v64 — ALL-TIME RECORD!: `143.8 PYR / 10.6 PV / 74.5 SST / 6.8 MOD`)**, **`11.77` average cortical layers (`max 19` mid-run / `15` final)**, **`mean_rules = 84.2` / `max 88 / 96` DNA rules (all-time record!)**, `144.0` avg / `192` max fan-in, **`96%` population bilateral symmetry**, crowned by a **`100%`-bilateral `13`-layer, `86`-rule, `554`-active-neuron, `50,350`-synapse (`40,686` exc / `9,664` inh, `38,779` WM, `28,011` basal + `22,339` apical, `mean_delay = 2.92`) champion (`582` body cells, `13` offspring, `225,090` live weight edits)**!
  - **Deep-Time Material Culture & Predation (`270,000`-tick E2 Crucible):** **`162,815` live fleeing prey hunted**, **`2,740` stag-hunt hard megapods cracked (`877` tool, `375` cooperative = `13.7%` coop share vs. `v64`'s `10.4%`)**, **`3,349` apex predators slain**, **`2,672` polymer shelters**, **`88,091` stones quarried**, **`52,298` tempered tools**, **`32,127` composite spears**, **`25,642` mechanical snare traps**, **`4,061` etched beacons**, **`231` cached feasts (`8` granaries)**, **`108` thermal kilns**, **`3.69M` dug / `2.88M` polymer walls built**, **`2.04M` sonar echoes**, **`2.36M` vocals (`15,360` responses, `28,032` replies, `9,396` mimics)**, **`17.96B` spikes**, and **`31.04 BILLION` live local plasticity weight edits**!
- **Honest `1024×1024` Held-Out Physical Ablations (`1,200` ticks, Challenge 2 — `6 / 7` Negative on Energy, ALL `7 / 7` Causally Impactful!):**
  - **`Intact` (`453,825.0 ATP`, `alive = 1,017`, `6,028` births, `1,561` prey, `20` pods, `1,632` bites, `10,146` built, `311.70M` edits)** vs:
    - **`Zero-Delay` (3D Axon Delays Flat):** **`377,384.9 ATP (-16.8% ENERGY DROP!)`**, **`prey -25.3%`**, **`pods -80.0%`**, **`bites -54.2%`**, **`built -53.4%`**!
    - **`No-Apical` (Apical Dendrites OFF):** **`439,177.3 ATP (-3.2%)`**, **`prey -3.8%`**, **`edits -5.2%`**!
    - **`Blind` (Eyes OFF):** **`440,985.2 ATP (-2.8%)`**, **`pods -75.0%` (`20 → 5`)**, **`bites -4.7%`**!
    - **`Frozen` (Plasticity LUTs OFF):** **`446,805.9 ATP (-1.5%)`**, **`pods -50.0%` (`20 → 10`)**, `0` edits!
    - **`Deaf` (Ears OFF):** **`453,271.5 ATP (-0.1%)`**, **`built -18.5%`**, **`dug -19.0%`**!
    - **`No-Internal-Sig` (`chem_sig[0..3]` OFF):** `465,074.8 ATP (+2.5% E)`, while causally dropping **`pods -20.0%` (`20 → 16`)** (and both our `512×512` 3-seed A/B [`Frozen -25.2%`, `No-Apical -13.7%`, `Zero-Delay -8.1%`, `No-Internal-Sig -2.4%`, `Blind -3.4%`, `Deaf -98.1%`, `Drift -99.4%`] and `30k` `1024×1024` E2 scout hit **ALL `7 / 7` ablations negative simultaneously**!).
    - **`Drift` (Unselected Genetic Drift):** **`0.0 ATP (-100.0% TOTAL COLLAPSE!)`**, `alive 1,017 → 5`, `3.42` layers vs `11.66` layers!
- **Cognitive Probe Highlights (`./axion genesis probe --load examples/genesis-v65.gen`):**
  - `laminar_snr`: **Monotonically ascending 3-layer cortical SNR hierarchy (`L1 6.09× → L2 10.57× → L3 14.24×` — ALL-TIME RECORD!)**
  - `working_memory` (`60t` pitch darkness): **`15.328×` sustained dark persistence (`285.4 → 3,814.6 → 4,374.6 spk/t`, `+4.89` tiles East dark drift)** across **`12.58` mean layers**!
  - `episodic_delayed_recall`: **`12.74×` cue SNR** (`cue_cos = 0.727 / cue_aa = 0.057`)!
  - `predictive_mmn`: **`+2.0%` oddball MMN vs. `+0.6%` no-BAC (`3.3×` apical dendritic amplification)**!
  - `grounded_3concept_naming`: **`0.081 → 0.121` (`+49%`), cross-modal `0.102 → 0.126` (`+24%`)**; `compositional_2syl_syntax`: **`0.023 → 0.055` (`2.4×`)**; `compositional_generalization`: **`0.100 → 0.600` (`6.0×` vocal generalization, `joint_hit 0.000 → 0.200`)**; `relational_transitive_inference`: **`adj 0.300 → 0.450`, `trans 0.400 → 0.500` (`ca 0.80`)**; `agency_language` (`600t` held-out): `183` prey, `9` pods, `42` tempered, `13` shelters, `1,776` sonar echoes, `19,761` calls, `128` replies, `vocal_mi_bits = 0.0033`.

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000008-genesis/infographic.webp`)](journal/runs/00000008-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, `13`-layer `554`-neuron `50,350`-synapse 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v65.mp4`)](journal/genesis-v65.mp4) (`40.19s`, `1280×768`, `av1` `yuv420p`)
- [First-Principles Engineering Constitution (`AGENTS.md`)](AGENTS.md)
- [Detailed Architecture, Biophysics & Pure-Emergence Roadmap (`docs/genesis.md`)](docs/genesis.md)

---

## Quick Start

Requires Linux with an NVIDIA Blackwell (`sm_120`) GPU (or update `SM` in `Makefile`), `clang++`, `g++`, Python 3 (`librsvg`/`cairo`/`libwebp`), and `ffmpeg` (optional, for NVENC AV1 evolution videos).

```sh
# Build native Blackwell SM 12.0 binary
make NATIVE=1 -j

# Run fast GPU unit, 0B-spill & pure-emergence regression suite
python3 tests/genesis.py

# Run fast 512x512 multi-seed A/B science harness from a fresh minimal seed
python3 tools/genesis_ab.py --load fresh --seeds 901,902 --ticks 8000 --challenge 1

# Run 12-kernel Blackwell SM 12.0 hardware roofline benchmark
./axion genesis bench --pop 1024 --substeps 256 --repeats 7

# Audit the evolved pure-emergence v65 colony (Gen 1,465, 236-neuron avg / 554-neuron champion)
./axion genesis probe --load examples/genesis-v65.gen
./axion genesis inspect --load examples/genesis-v65.gen

# Evolve a fresh 1024x1024 ~1,500-generation pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 30000 --seed 6514 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 270000 --seed 6520 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v65.gen` (plus `v58`–`v64`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
