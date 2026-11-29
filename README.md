# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v64 — 250k-Tick / Zero-Rescue Pure-Emergence World, Seed-to-Creature Growth & 9-Layer 217-Neuron 3D Spiking Brain](journal/runs/00000007-genesis/infographic.webp)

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

## Latest Official Published Milestone — **Axion Genesis v64 (Volume-Transmission Internal Neuromodulation, Coherent Vocal Cavity Zones, Chromatic-Toxin Optics & 250,000-Tick / Zero-Rescue Pure-Emergence Civilization)** (`examples/genesis-v64.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **250,000 uninterrupted continuous Challenge-2 ticks** (`30,000` primordial Challenge-2 seed + `220,000` deep-time Challenge-2 crucible in `9.5 min` at `386.1 ticks/s` — **`966,812` natural births (`859,013` E2) and EXACTLY ZERO extinction-guard rescues from tick 0 through Gen 974!**) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `16,384`-object, `128`-reef, `56`-vent)** world:

- **Pure-Physics & Uniform Cellular Building-Block Upgrades (`AGENTS.md` 100% Compliant, `0 B` Spill Across ALL 12 SM 12.0 Kernels):**
  - **Volume-Transmission Clearance on Anonymous `chem_sig[0..3]` (`src/genesis_brain.cuh`):** Slowed exponential clearance (`0.65 → 0.86`, `~4.6`-tick half-life / `~14`-tick behavioral integration window) on the 4 anonymous diffusible channels secreted strictly by evolved `TK_NEU_MOD` cells — unlocking a **`29×` spontaneous expansion of `TK_NEU_MOD` secretory neurons (`1.2 → 34.63`/organism)**, a **`2.5×` leap in lifetime synaptic learning dependence (`Frozen -17.9%` energy!)**, and clean causal **`No-Internal-Sig` (`-0.7%` E, `-37.3%` weight edits)** at full `1024×1024`.
  - **Coherent Anatomical Vocal Cavity Zones (`src/genesis_brain.cuh`):** Replaced the 1-cell `(ux + uy) % 3` gland checkerboard with contiguous anterior/mid/posterior acoustic cavity zones (`v0 / v2 / v1`, pure physical geometry with zero vocal semantics), driving **`2.6×` higher `1024×1024` vocal MI (`0.0018` bits; `0.0304` bits in the held-out 600t agency probe — `43×` v63!)** and up to **`0.0566` bits (`81×` v63!)** in `512×512` A/B trials.
  - **Chromatic-Toxin Optics, Acoustic-Stealth Daylight Wildlife & Reflected-Sunlight Reefs (`src/genesis_world.cuh`, `src/genesis_brain.cuh`):** Added optical `chem_d` toxin reflection (`ch 2`) + overlapping predator/prey optical channels (`ch 1/3`), water-matched acoustic impedance for sunlit daytime `OBJ_PREY` (`115 ATP` day vs `72 ATP` night) and `OBJ_APEX`, real reflected-sunlight warm reefs (zero artificial midnight glow), tightened `85`-tick opposing hemispheric seasonal flips (`< 100t` maturity), and lean `0.0105` passive shelves with `0.420` corrosive mimic decoy reefs.
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Verified Across ALL 12 GPU Kernels):**
  - `snn_inference`: **210.60 GSynOps/s** (`13.162 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **152.18 GSynOps/s** (`64 regs`, `0 B` spill)
  - `world_physics`: **`24.55 µs` (`2,669 Mcells/s`) @ `256×256`**, **`75.41 µs` (`3,476 Mcells/s`) @ `512×512`**, **`574.75 µs` (`1,824 Mcells/s`) @ `1024×1024`** (`64 regs`, `0 B` spill)
  - `coupled_alife`: **`2,989.2 ticks/s`** default `256×256` (`5,916.3 ticks/s` in `tests/genesis.py`), **`732.5 ticks/s`** on `114`-neuron evolved `v64` @ `512×512` (`3,049` active layers), **`380.5 ticks/s`** on `114`-neuron evolved `v64` @ `1024×1024` (`5,833` active layers), and **`386.1 ticks/s` sustained over 220,000 ticks with live NVENC AV1 video recording!**
- **All-Time Pure-Emergence Brain, Plasticity & Material-Culture Records (`Gen 1 → Gen 974`, `966,812` Total Births, `ZERO` Rescues From Tick 0):**
  - **114-Neuron Cortices, Record 72-Rule Genomes & 29× Internal Neuromodulatory Cortex (`alive = 1,019/1,024`, `232` species, `337` lineages):** Mean active brain size jumped **`+68%`** over `v63` to **`114.0` neurons** (`43.1 PYR / 1.1 PV / 35.2 SST / 34.6 MOD`, `7.02` avg / `11` max layers, `mean_rules = 61.8` / **`max 72 / 96` all-time record!**, `143.5` avg / `192` max fan-in, **`98%` population bilateral symmetry**), crowned by a **`100%` bilateral `9`-layer, `56`-rule, `217`-neuron, `9,486`-synapse (`4,563` exc / `4,923` inh, `6,745` WM, `5,194` apical) champion (`248` cells, `129,045` lifetime weight edits)**!
  - **Shattered Every Toolmaking, Shelter, Granary, Kiln & Predation Record (`220,000`-tick E2 Crucible):** **`128,872` live fleeing prey hunted (`142,275` total)**, **`7,264` hard megapods cracked (`4.5×` v63!: `2,860` tool-cracked `5.6×`, `753` cooperative `2.3×`)**, **`5,965` apex predators slain (`1.7×` v63!)**, **`12,422` polymer shelters (`6.5×` v63!)**, **`7,736` cached feasts & `1,236` insulated granary caches (`15.8×` v63!)**, **`157` thermal kiln smelts (`1.9×`)**, **`78,374` stones quarried**, **`45,938` tempered tools**, **`37,094` composite spears**, **`34,581` mechanical snare traps (`1.7×`)**, **`12,831` etched beacons**, **`3,488,588` polymer walls built**, **`8.88M` echo hits**, **`7.99M` vocals (`1.01M` replies, `506,943` mimics, `vocal_mi_bits = 0.0018` `2.6×` v63)**, **`19.78B` spikes**, and **`60.34 BILLION` live local plasticity weight edits**!
- **Honest `1024×1024` Held-Out Physical Ablations (`1,200` ticks, Challenge 2 — Record `-17.9%` Frozen Learning & Clean `-0.7%` / `-37.3%` Edits `No-Internal-Sig`!):**
  - **`Intact` (`355,726.3 ATP`, `alive = 1,021`, `4,853` births, `829` prey, `10,348` built, `988` bites, `371.93M` edits)** vs:
    - **`Deaf` (Ears OFF):** **`16,316.6 ATP (-95.4% ENERGY COLLAPSE!)`**, **`alive 1,021 → 169 (-83.4%)`**, **`prey 829 → 25 (-97.0%)`**, **`built -99.0%`**!
    - **`Frozen` (Plasticity LUTs OFF):** **`291,912.9 ATP (-17.9% ENERGY DROP — 2.5× v63!)`**, **`prey -55.4%` (`370`)**, **`built -57.6%` (`4,388`)**, **`bites -57.6%` (`419`)**, `0` edits!
    - **`Zero-Delay` (3D Axon Delays Flat):** **`302,460.3 ATP (-15.0%)`**, **`prey -46.2%` (`446`)**, **`pods -83.3%`**, **`bites -50.9%` (`485`)**, **`built -44.7%`**!
    - **`No-Internal-Sig` (`chem_sig[0..3]` OFF):** **`353,301.0 ATP (-0.7% E)`**, **`prey -4.9%`**, **`bites -17.2%`**, **`built -7.3%`**, **`edits -37.3%` (`371.93M → 233.03M`)**!
    - **`No-Apical` (Apical Dendrites OFF):** `363,699.8 ATP (+2.2% E)`, while causally dropping **`bites -13.8%`**, **`built -8.5%`**, **`edits -10.6%`**, **`rewires -9.2%`**!
    - **`Blind` (Eyes OFF):** `358,742.3 ATP (+0.8% E` — acoustic-dominant lineage has `eye=0.03` vs `ear=5.68`), while causally dropping **`prey -4.8%`** and **`bites -13.5%`** (and `512×512` multimodal A/B seeds hit **ALL `7/7` ablations negative** with `Blind -4.5%` to `-9.3%`, `Deaf -5.5%` to `-99.1%`, `MI` up to **`0.0566` bits**!).
    - **`Drift` (Unselected Genetic Drift):** **`0.0 ATP (-100.0% TOTAL COLLAPSE!)`**, `alive 1,021 → 4`, `1.27` layers vs `7.14` layers!
- **Cognitive Probe Highlights (`./axion genesis probe --load examples/genesis-v64.gen`):**
  - `reversal_learning`: **`+15.7%` STDP live-plasticity gain (`140,225.8` Intact vs `121,181.9` Frozen)**!
  - `working_memory` (`60t` pitch darkness): **`1,316.0×` sustained dark working-memory persistence (`1.9×` v63!)** (`0.0 → 566.2 → 1,316.0 spk/t`, **`+4.09` tiles East dark drift**)!
  - `agency_language` (`600t` held-out): **`vocal_mi_bits = 0.0304` bits (`43×` v63!)**, `2,804` calls, `2,248` replies, `1,249` mimics, `115` prey, `11` pods, `65` tempered, `25` shelters, `7` apex kills!
  - `laminar_snr`: spontaneous **5-layer** cortical hierarchy (`L1 1.65× → L2 1.51×` cue; **`L1 1.30× → L3 1.13× → L4 1.55× → L5 1.17×` deep dark persistence**!), `episodic_delayed_recall` `1.43×` dark / `1.49×` cue SNR, `predictive_mmn` `+2.5%` oddball / `+5.5%` omission, `compositional_generalization` `joint_hit 0.016 → 0.062` (`3.9×`), `episodic_distractor_reasoning` `0.039 → 0.070` (`+79%`), `relational_transitive_inference` `0.148 → 0.159` (`ac 0.32`).

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000007-genesis/infographic.webp`)](journal/runs/00000007-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, 9-layer 217-neuron 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v64.mp4`)](journal/genesis-v64.mp4) (`40.19s`, `1280×768`, `av1` `yuv420p`)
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

# Audit the evolved pure-emergence v64 colony (Gen 974, zero rescues)
./axion genesis probe --load examples/genesis-v64.gen
./axion genesis inspect --load examples/genesis-v64.gen

# Evolve a fresh 1024x1024 ~1,000-generation pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 30000 --seed 6411 --challenge 2 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 220000 --seed 6430 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v64.gen` (plus `v58`–`v63`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
