# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v63 — 250k-Tick / 1,173-Generation Pure-Emergence World, Seed-to-Creature Growth & 10-Layer 3D Spiking Brain](journal/runs/00000006-genesis/infographic.webp)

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

## Latest Official Published Milestone — **Axion Genesis v63 (Blackwell 13× GPU Turbo, Opposing Hemispheric Seasons & 250,000-Tick / 1,173-Generation Pure-Emergence Civilization)** (`examples/genesis-v63.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **250,000 uninterrupted continuous ticks** (`30,000` E1 Challenge 1 in `41.5s` + `220,000` E2 Challenge 2 Trisolaran opposing-hemisphere crucible in `8.5 min` — **`1,115,152` natural births (`986,669` E2) and EXACTLY ZERO extinction-guard rescues across all 220,000 E2 ticks!**) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `16,384`-object, `128`-reef, `56`-vent)** world:

- **Major Blackwell SM 12.0 GPU Turbo (`7.6×–13.3×` Speedup, `0 B` Spill Across ALL 12 CUDA Kernels) & Pure-Physics Ecology (`AGENTS.md` 100% Compliant):**
  - **Concurrent 3-Stream 3-Tier Brain Engine (`<= 64` regs = 4 CTAs/SM, `0 B` spill):** Exact per-layer tier packing (`1-warp <=32`, `2-warp <=64`, `dense <=256`) routes ~90–96% of layers into the zero-`bar.sync` 1-warp engine (`brain_step_warp`), launching `dense → b64 → warp` concurrently on 3 non-blocking CUDA streams with heavy-first LPT work-stealing, 32-cell warp-tiled coalesced `v4.u32` synaptic slabs, `q3 == 0` sentinel-load elimination, fused external STP + immediate hot-tag (`|elig| > 6`) expression with 4-tick cold-tail consolidation, and zero integer `div/rem` or `.local` PTX ops.
  - **Layer-Parallel Split Morphogenesis (`dev_grow` → `dev_wire` → `dev_finish`, `64` regs, `0 B` spill):** Splits 3D axon growth-cone wiring to 1 CTA per `(creature, target_layer)` across all 26 Blackwell SMs with kernel-scoped shared memory (`5.1–23.7 KiB`), cutting evolved `1024`-organism morphogenesis **`8.5×`** (`~180 ms → 21.2 ms`) and in-loop `dev_us` by `3.3×–4.0×`; CTA bounding-box culling accelerates `512×512` `world_physics` to **`74.3 µs` (`3,528 Mcells/s`)**.
  - **Opposing Hemispheric Seasons & Selective Bioacoustics (Pure World Physics):** Hemispheric seasonal polarity (`hemi = ((x >> (SY-1)) ^ (y >> (SY-1))) & 1`) flips every `95` ticks in Challenge 2 (`95 < 100t` maturity, forcing true within-lifetime adaptation over fixed weights!), paired with silent sunlit pelagic prey (`96 ATP` day), silent laminar daytime ambush sharks, `1.35×` cooperative armed megapod leverage, and selective bioacoustics (`0.048 ATP`, `5t` refractory, `0.75×` predator eavesdropping).
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Verified Across ALL 12 GPU Kernels):**
  - `snn_inference`: **210.53 GSynOps/s** (`13.158 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **152.72 GSynOps/s** (`64 regs`, `0 B` spill — all-time record!)
  - `world_physics`: **`24.50 µs` (`2,675 Mcells/s`) @ `256×256`**, **`74.31 µs` (`3,528 Mcells/s`) @ `512×512`**, **`574.65 µs` (`1,825 Mcells/s`) @ `1024×1024`** (`64 regs`, `0 B` spill)
  - `ca_morphogenesis` (`1,024` creatures): **`8.63 µs/org` (`8.84 ms`) fresh**, **`20.73 µs/org` (`21.23 ms`) evolved `v62` (`8.5×` speedup!)** (`64 regs`, `0 B` spill)
  - `coupled_alife` (Full Coupled Physics + Spiking Brains + Live Plasticity + Ecology):
    - Default `256×256` (`1,024` minds): **`3,022.1 ticks/s` (`3.095 Mcreature-ticks/s`, `3.69×` v62!)**; `tests/genesis.py`: **`6,135.3 ticks/s` (`3.08×` v62!)**
    - Real evolved `v62` colonies: **`2,179.9 ticks/s` @ `256×256` (`9.30×`!)**, **`1,242.2 ticks/s` @ `512×512` (`13.29×`!)**, **`525.4 ticks/s` @ `1024×1024` (`7.57×`!)**
    - Real deep 10-layer `v63` colonies (`7,754` active layers @ 1024!): **`1,042.1 ticks/s` @ `512×512` (`4,059` layers)**, **`510.8 ticks/s` @ `1024×1024` (`7,754` layers = `134 ns/layer`!)**, and **`430.8 ticks/s` sustained over 220,000 ticks with live NVENC AV1 video recording!**
- **All-Time Deep-Time Pure-Emergence Records (`Gen 1 → Gen 1,173`, `1,115,152` Total Births, `ZERO` E2 Rescues):**
  - **10-Layer Cortical Depth, Record 62-Rule Genomes & 100% Bilateral Symmetry (`alive = 1,018/1,024`, `194` species, `344` lineages):** Mean brain depth more than doubled to **`9.66` cortical layers (`max 15` peaked / `13` final)** with **`mean_rules = 56.8` (`max 62 / 64` — shattered v62's 43.5/51 record!)**, **`mean_fanin = 152.3` (`max 192`)**, **`100%` population bilateral symmetry**, all 7 organs & all 4 cortical cell classes co-evolved (`ear = 6.51`, `muscle = 8.14`, `grasp = 3.15`, `gland = 2.92`, `struct = 4.23`, `eye = 0.05`, `chem = 0.04`; **`67.9` avg neurons = `37.0 PYR / 10.5 PV / 19.1 SST / 1.2 MOD` — textbook `55% E / 45% I` cortical balance!**), and a **`100%` bilateral `10`-layer, `57`-rule, `86`-neuron, `7,569`-synapse champion (`Gen 1,166`, `4,452` basal + `3,117` apical, `5,683` WM syn, `91,060` lifetime weight edits)**!
  - **Shattered Every Material Culture, Hunting, Cooperation & Bioacoustic Record (`220,000`-tick E2 Crucible):** **`112,520` live fleeing prey hunted (`125,178` total — `7.7×` v62!)**, **`1,627` hard megapods cracked (`511` tool-cracked `3.5×`, `321` cooperative!)**, **`3,491` apex predators slain (`3,812` total — `3.5×` v62!)**, **`68,959` stones quarried**, **`43,023` tempered tools**, **`38,471` bound composite spears (`3.8×`)**, **`20,486` mechanical snare traps (`3.8×`)**, **`18,665` etched tribal beacons (`3.5×`)**, **`1,925` nocturnal shelters**, **`2,187,488` polymer walls built**, **`489` cached feasts**, **`83` thermal kiln smelts (`3.1×`)**, **`20,187` kin energy shares (`10.8×` v62!)**, **`109.61 MILLION` echolocation hits**, **`20.07M` vocals (`4.97M` acoustic listener turns `12.1×`, `7.05M` vocal replies, `1.11M` vocal mimics `4.4×`)**, **`20.72 BILLION` spikes**, and **`71.23 BILLION` live local plasticity weight edits**!
- **Honest `1024×1024` Held-Out Physical Ablations (`1,200` ticks, Challenge 2 — Record `-99.6%` Deaf Collapse & First Clean `-7.1%` Frozen Energy Drop at 1024!):**
  - **`Intact` (`449,206.3 ATP`, `alive = 1,018`, `5,406` births, `1,473` prey, `509` built)** vs:
    - **`Deaf` (Ears OFF):** **`1,729.5 ATP (-99.6% ENERGY COLLAPSE!)`**, **`alive 1,018 → 3 (-99.7%)`**, **`births -99.3%`**, **`prey 1,473 → 8 (-99.5%)`**, **`built -100%`** — all-time `1024×1024` sensory ablation record!
    - **`Zero-Delay` (3D Axon Delays Flat):** **`399,777.0 ATP (-11.0%)`**, **`prey -16.2%` (`1,235`)**, **`bites -54.4%`**!
    - **`Frozen` (Plasticity LUTs OFF):** **`417,206.1 ATP (-7.1% ENERGY DROP!)`**, **`prey -4.3%`**, **`built -20.6%`**, `0` edits!
    - **`No-Apical` (Apical Dendrites OFF):** **`437,808.5 ATP (-2.5%)`**, **`built -44.6%`**, **`dug -32.3%`**!
    - **`Blind` (Eyes OFF):** `455,288.4 ATP (+1.4%` — nocturnal sonar lineage has `eye=0.05` vs `ear=6.51`, yet vision still causally drove **`-54.2%` built** and **`-41.9%` dug**!).
    - **`No-Internal-Sig` (`chem_sig[0..3]` OFF):** `458,254.3 ATP (+2.0%` E, `-3.6%` births, **`-28.2%` plasticity edits**: `246.96M → 177.32M`).
    - **`Drift` (Unselected Genetic Drift):** **`964.5 ATP (-99.8% COLLAPSE!)`**, `alive 1,018 → 14`, `1.52` layers vs `9.48` layers!
- **All-Time Cognitive Probe Breakthroughs (`./axion genesis probe --load examples/genesis-v63.gen`):**
  - `reversal_learning`: **`+17.3%` STDP live-plasticity gain (`187,032.6` Intact vs `159,393.3` Frozen — `24.7×` v62!)** + **`+0.7%` apical BAC gain**!
  - `working_memory` (`60t` pitch darkness): **`698.1×` sustained dark working-memory persistence** (`0.0 → 171.4 → 698.1 spk/t` across **`9.87` layers** — **`39×` v62!**) + `+1.22` tiles East dark drift!
  - `episodic_delayed_recall` (`24t` dark delay): **`3.75×` cue SNR (`2.1×` v62!)**; `laminar_snr`: spontaneous 4-layer cortical hierarchy (**`L1 2.14× → L2 2.86× → L3 1.99× → L4 1.45×`**)!
  - `grounded_3concept_naming`: **`0.128 → 0.161` (`+26%`)**; `compositional_2syl_syntax`: **`0.062 → 0.095` (`+53%`, `syl1 0.418 / syl2 0.433`)**; `compositional_generalization`: **`voc_hit 0.359 → 0.397`, `joint_hit 0.031 → 0.063` (`2×`)**; `episodic_distractor_reasoning`: **`0.422 → 0.460` (`epA 0.52 / epB 0.40`)**; `relational_transitive_inference`: **`pre_trans 0.508 / post_trans 0.414` (`ca 0.44`)**; `cultural_peer_teaching`: **`8×` student separation (`0.001 → 0.008`, `8,208` replies)**; `td_multistep_planning`: `td_sep = 0.017` vs `0.000` unmodulated!

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000006-genesis/infographic.webp`)](journal/runs/00000006-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, 10-layer 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v63.mp4`)](journal/genesis-v63.mp4) (`40.19s`, `1280×768`, `av1` `yuv420p`)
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

# Audit the evolved pure-emergence v63 colony (Gen 1,173)
./axion genesis probe --load examples/genesis-v63.gen
./axion genesis inspect --load examples/genesis-v63.gen

# Evolve a fresh 1024x1024 1,000+-generation pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --ticks 30000 --seed 6303 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 196608 --ticks 220000 --seed 6304 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v63.gen` (plus `v58`–`v62`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
