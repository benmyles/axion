# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v67 — 500k-Tick / Gen 2,294 Pure-Emergence World, 100%-Symmetric Growth & 6-Layer 122-Neuron 3D Spiking Brain](journal/runs/00000010-genesis/infographic.webp)

---

## Core First-Principles Philosophy (`AGENTS.md`)

1. **Zero Layer-Index Specialization or Hardcoded Anatomy:** Every layer `0..63` in `brain_step_layer` (`src/genesis_brain.cuh`) runs the **exact same cellular equations**. `develop_organism_block` (`src/genesis_dna.cuh`) contains zero forced interneuron migration ratios, zero hardcoded cortical circuits, and zero pre-designed mammal seeds — founders start as a minimal 2–3 layer primitive seed (`~24` mutable rules, randomized plasticity LUTs & biophysical parameters) free to duplicate rules up to `96` and bud up to `64` layers (`16,384` neurons).
2. **Zero Hardcoded Neurotransmitters, Critics, Curiosity, or Mirror Neurons:** No hardcoded dopamine, acetylcholine, norepinephrine, TD value critics, curiosity bonuses, or vocal micro-controllers. Instead, organisms have minimal uniform building blocks:
   - **4 anonymous internal diffusible signaling channels** (`chem_sig[0..3]`) secreted strictly by evolved `TK_NEU_MOD` cells when they spike.
   - **Raw physical interoception & sensing** (`TK_EYE` physical lens-cone optics with zero dark vision, `TK_EAR` pure external binaural 4-wavefield + current hearing, `TK_CHEM` organic nutrient/toxin chemoreception + raw ATP/dATP/dHP/body-temperature/touch interoception).
   - **Evolvable 16-entry × 2-bit local plasticity LUTs** (`dna.plast_lut[0..3]`) reading local spike coincidence, apical plateau state, activity rate, and anonymous internal chemical concentration `chem_sig[rule_id]`, plus DNA-evolved cell-intrinsic timescales (`slow_tau`) and short-term facilitation/depression (`fast_plast`).
3. **Zero Semantic or Organ-Count Cheats in the World:** Sound is purely 4 physical 2D damped SOFAR-channel acoustic wavefields (`acoust_p`, `v0`, `v1`, `v2`) with shallow-water benthic friction damping (`w < 0.85`). There are zero vocal-band reward multipliers and zero organ-count foraging/evasion dice rolls. Vision, hearing, muscles, brains, and technology earn fitness strictly through **real physics & chemistry**:
   - **True Closed-Mass Planetary Cycle:** Dissolved inorganic mineral `chem_a` upwells onto sunlit oligotrophic shelves & nomadic reef oases, photosynthesizes into `chem_b`, catalyzes at vents/kilns into `chem_c`, remineralizes 100% on decay, returns via organism respiration (`ATP burn → chem_a`), and recycles 100% on death (chemical plumes + physical edible `OBJ_FUEL` carcasses).
   - **Compositional Physics & Multi-Biome Geography:** Shallow-water hydrodynamics with quadratic drag and turbulent swimming wakes, tidal gyres, thermal conduction & polymer wall insulation, hydrodynamic fish-weirs, thermal kilns, shallow sunlit acoustic-damped shoals vs. deep SOFAR canyons & pitch-dark Midnight-Zone abyssal trenches, aperiodic 3-sun Trisolaran climate eras, barometric `acoust_p` storms, scale-invariant (`1/64`-tile) 360° 8-directional shy evasive `OBJ_PREY` and silent-day / loud-night `OBJ_APEX` predators, Newtonian collision & shell-fracture acoustic shockwaves, kinetic + sharp-tool inter-creature predation, and property-driven craftable objects (`hardness`, `thermal_cond`, `buoyancy`, `sharpness`, `bond_count`: `OBJ_STONE`, `OBJ_SHARD`, `OBJ_COMPOSITE`, `OBJ_TRAP`, `OBJ_BEACON`, `OBJ_CACHE`).
4. **Maximum Blackwell (`sm_120`) GPU Throughput:** Native Blackwell PTX/CUBIN kernels (`make NATIVE=1`) with **TRUE `0 B` local memory spill (`CU_FUNC_ATTRIBUTE_LOCAL_SIZE_BYTES == 0`) verified across ALL 17 GPU kernels**, packed `fp16` world buffers (`chem[4]` + `wt[2]` + `acoust[4]` + `flow[2]` + `light`), `4 B/synapse`, `8 B/neuron`, 32-cell warp-tiled `v4.u32` (128-bit) synaptic slabs, concurrent 3-stream 3-tier dynamic work-stealing brain engine (`1-warp/CTA <=32, src<=128, occ=24`, `2-warp <=64, src<=256`, `dense <=256`), and layer-parallel split morphogenesis (`dev_grow` → `dev_wire` → `dev_finish`) delivering **`694.9 ticks/s` at `1024×1024` (`1,385.4 ticks/s` at `512×512`, `7,830.7 ticks/s` in `tests/genesis.py`)** on a single 30W laptop GPU.

---

## Latest Official Published Milestone — **Axion Genesis v67 (Full Packed `fp16` World, 1-Warp-Per-CTA `warp-128` True `0 B`-Spill Blackwell Turbo, Shallow-Water SOFAR Physics & 500,000-Tick / Gen 2,294 / 2.1M-Birth Civilization)** (`examples/genesis-v67.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **500,000 continuous uninterrupted ticks** (`30,000` Era-1 Cambrian seed at **`1,180.6 ticks/s`** with zero rescues + `470,000` Era-2 deep-time Challenge-2 crucible in **`15.2 min` at `515.4 ticks/s` sustained with live NVENC AV1 capture** — **`2,106,882` cumulative natural births** [`2,065,953` E2], **`ZERO` extinction rescues across all 500,000 ticks**, reaching **`Gen 2,294`** — our first milestone past **2,000 continuous generations & 2 million births**!) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `16,384`-object, `128`-reef, `56`-vent)** world:

- **Blackwell SM 12.0 GPU Engine Turbo Phase 3 & Pure-Physics Upgrades (`AGENTS.md` 100% Compliant, TRUE `0 B` Local Spill Verified Across ALL 17 SM 12.0 Kernels):**
  - **Full Packed `fp16` World State (`src/genesis_world.cuh`, `include/axion/genesis.hpp`, `src/genesis.cpp`):** Packed `chem_a..d` (`4×f32 → u64 4×fp16`) and `water`/`temp` (`2×f32 → u32 2×fp16`) with native `red.global.add.noftz.f16` atomics — cutting `1024×1024` world VRAM **`94,000 → 69,376 KiB` (`-26.2%`)**, tile shared memory **`12,608 → 8,720 B`**, and world step time **`444 → 346 µs` (`1.28×` faster, `2,965 Mcells/s` @ `1024×1024`, `4,394 Mcells/s` @ `512×512`)** at `62 regs, 0 B spill`!
  - **1-Warp-Per-CTA `warp-128` + `b64-256` Brain Tiers & True `0 B` Local Spill Across ALL 17 Kernels (`src/genesis_brain.cuh`, `src/genesis_dna.cuh`, `src/genesis.cu`, `src/genesis.cpp`):** Fixed `CU_FUNC_ATTRIBUTE_LOCAL_SIZE_BYTES` audit query (`attr 3`, not `2`), eliminated `CreatureState`/`GenesisDNA` stack copies in `pop_init`/`check_extinct`, refactored `brain_step_warp` to 1-warp-per-CTA (`32` tpb, `3,024 B` shmem, `80 regs`, **hardware-max `occ = 24 CTAs/SM`**, widened `src <= 128` + `b64 <= 256` cutting dense layers by `90%+`!), moved `nword`/`epq`/`sens`/`pos`/`gacc` to shared memory with shift-register `hit_ext` and `t_state` in `WireSmem` (`dev_wire` dropped `106 → 80 regs, occ = 3, 0 B spill`) — hitting **TRUE `0 B` local memory spill on ALL 17 / 17 SM 12.0 kernels**, **`158.94 GSynOps/s` plastic roofline**, **`557.5 ticks/s` on `v64`**, **`523.6 ticks/s` on `v66`**, **`1,385.4 ticks/s` (`512`) & `694.9 ticks/s` (`1024`, `176 ns/layer` warp!) on `v67`**, and **`7,830.7 ticks/s` in `tests/genesis.py`**!
  - **Pure-Physics Shallow-Water SOFAR Benthic Friction (`src/genesis_world.cuh`):** Added depth-dependent ocean bottom friction (`sd = clamp((0.85 - w) * 0.22, 0, 0.14)` for `w < 0.85`, preserving unconditional CFL stability) so shallow sunlit shoals damp acoustic waves faster while deep water (`w >= 0.85`) preserves full Thorp/Stokes SOFAR propagation — driving spontaneous Era-1 ecological radiation into both visual specialists (`eye = 19.65`, `blind = -99.7%` on seed `6711`) and balanced multimodal audio-visual founders (`eye = 8.92, ear = 17.98, blind = -6.8%, deaf = -16.5%` on seed `6713`), plus `4σ` causal vision across all 3 `512×512` Era-2 A/B seeds (`blind = -3.7 ± 0.9%`)!
- **Native Blackwell SM 12.0 Hardware Roofline (TRUE `0 B` Local Spill Verified Across ALL 17 GPU Kernels):**
  - `snn_inference`: **210.69 GSynOps/s** (`13.168 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **158.94 GSynOps/s** (`9.933 Gneuron-ticks/s`, `64 regs`, `0 B` spill — **ALL-TIME RECORD!**)
  - `world_physics`: **`20.08 µs` (`3,264 Mcells/s`) @ `256×256`**, **`59.66 µs` (`4,394 Mcells/s`) @ `512×512`**, **`345.8 µs` (`2,965 Mcells/s`, `69,376 KiB`) @ `1024×1024`** (`62 regs`, `0 B` spill — **ALL-TIME RECORD!**)
  - `coupled_alife`: **`3,591–3,796 ticks/s`** default `256×256` (**`7,830.7 ticks/s`** in `tests/genesis.py` — **ALL-TIME RECORD!**), **`557.5 ticks/s` (`+15.0%`)** on `v64` @ `1024×1024`, **`523.6 ticks/s` (`+13.7%`)** on `v66` @ `1024×1024`, **`1,385.4 ticks/s`** (`512`, `3,165` layers) / **`694.9 ticks/s`** (`1024`, `6,001` layers, **`176 ns/layer` warp!**) on `v67`, and **`515.4 ticks/s` sustained over `470,000` ticks with live NVENC AV1 video recording!**
- **All-Time Pure-Emergence Deep-Time, Predation & Material-Culture Records (`Gen 1 → Gen 2,294`, `2,106,882` Cumulative Births, ZERO Rescues!):**
  - **Deep-Time E/I Balanced Speciation (`alive = 805/1,024`, `249` species, `100%` Champion Bilateral Symmetry):** DNA rulebook more than doubled via Ohno gene duplication (**`29.0 → 65.2` mean / `71` max rules**), **`6.87` mean / `10` final (`max 14L` mid-run) cortical layers**, **`83.7` avg neurons (`37.85 PYR / 12.78 PV / 1.41 SST / 31.67 MOD` — emergent 27% GABAergic Dale inhibition + large modulatory population!)**, `116.6` mean / `192` max fan-in, armored stereo-ear predators (`ear = 14.34, muscle = 16.35, struct = 5.99, gland = 4.85, grasp = 2.85, chem = 0.48`, with Species #4 retaining `5` eyes alongside `12` ears!), crowned by a **`100%`-bilateral `6`-layer, `62`-rule, `122`-active-neuron (`50 PYR / 46 PV / 26 MOD`), `6,447`-synapse (`4,815` exc / `1,632` inh, `4,343` WM, `mean_delay = 2.88`) champion (`169` cells, `12` ears, `15` muscles, `6` vocal folds, `6` armor)**!
  - **Shattered All-Time Ecological, Predation, Cooperative & Acoustic Records (`470,000`-tick E2 Crucible):** **`396,907` live fleeing prey hunted (`1.68×` v66 ALL-TIME RECORD!)**, **`22,016` giant cooperative pods cracked (`7.7×` v66 ALL-TIME RECORD!, `11,897` tool, `1,920` coop)**, **`21,110` apex sharks slain (`2.85×` v66 ALL-TIME RECORD!)**, **`127,665` stones quarried**, **`100,826` tempered tools (`1.57×` v66!)**, **`43,053` composite spears**, **`24,025` mechanical snare traps**, **`16,069` etched beacons**, **`14,044` polymer shelters (`2.54×` v66!)**, **`2,116` cached feasts (`191` granaries)**, **`60` thermal kilns**, **`8.07M` dug / `2.83M` walls built**, **`149.20M` sonar echoes (`3.91×` v66!)**, **`36.36M` vocals (`32.12M` replies, `7.75M` mimics, `705k` responses)**, **`67.05B` spikes**, **`457.8M` rewires**, and **`46.40 BILLION` live weight edits**!
- **Honest `1024×1024` Held-Out Physical Ablations (`1,200` ticks, Challenge 2 — Record Pure-Emergence Anonymous Internal Signaling Effect!):**
  - **`Intact` (`423,366.8 ATP`, `alive = 1,015`, `5,457` births, `1,501` prey, `1,077` bites, `38,133` synth, `51,485` vocal, `96.60M` edits)** vs:
    - **`Deaf` (Ears OFF):** **`8,437.9 ATP (-98.0% TOTAL COLLAPSE!)`**, **`alive 1,015 → 53 (-94.8%)`**, **`prey 1,501 → 28 (-98.1%)`**!
    - **`Zero-Delay` (3D Axon Delays Flat):** **`377,305.7 ATP (-10.9%)`**, **`prey 1,501 → 1,079 (-28.1%)`**, **`bites -25.8%`**!
    - **`No-Internal-Sig` (Anonymous `chem_sig[0..3]` OFF):** **`395,367.9 ATP (-6.6% — STRONGEST C2 ANONYMOUS NEUROMOD DEPENDENCY TO DATE!)`**, **`prey -10.6%`**, **`synth -28.7%`**, **`vocal -15.5%`**, while **`edits` jumped `2.26×` (`96.6M → 218.4M`)**, proving evolved `TK_NEU_MOD` homeostatic gating over plasticity!
    - **`Drift` (Unselected Genetic Drift):** **`0.0 ATP (-100.0% TOTAL COLLAPSE!)`**, `alive 1,015 → 2`, `2.33` layers vs `6.93` layers!
    - **Honest neutral arms in late Era-2:** `Frozen` (`+2.2%`), `No-Apical` (`+2.4%`), and `Blind` (`+2.0%`, as late Cryo-Eclipse winters again favored `eye = 0.22` over daytime vision despite Era-1 founder `6713` starting at `eye = 8.92, blind = -6.8%` and `512×512` A/B hitting `blind = -3.7 ± 0.9%` across all 3 seeds).
- **Cognitive Probe Highlights (`./axion genesis probe --load examples/genesis-v67.gen`):**
  - `working_memory` (`60t` pitch darkness): **`1,347.4×` sustained dark persistence** (`0.0 → 553.7 → 1,347.4 spk/t`, `+3.79` tiles East dark drift across `6.77` layers)!
  - `predictive_mmn`: **`+12.1%` omission mismatch response** (`7,848.3 → 6,895.8 spk`, `+0.6%` oddball MMN)!
  - `laminar_snr`: spontaneous mid-cortical **`L3_dk = 1.42×` / `L3_cue = 1.12×`** selectivity (`L1 0.70× → L3 1.12×/1.42×`) in a 100% uniform stack!
  - `compositional_generalization`: **`0.195 → 0.273` (`+40%` vocal hit, `joint_hit 0.000 → 0.094`)**; `grounded_3concept_naming`: **`0.109 → 0.132`** (`c0 0.29`); `referential_instruction_following`: **`0.109 → 0.141`**; `cultural_peer_teaching`: **`0.164 → 0.174`** (`4,956` replies, `1.59M` imprints); `episodic_distractor_reasoning`: **`0.273`** (`epA 0.55`); `relational_transitive_inference`: **`0.305`** (`ac 0.61`); `vocal_qa_grounding`: `19.4%` hit / `19.1%` rev hit; `agency_language` (`600t` held-out): **`188` prey, `11` pods, `15,230` echoes, `14,340` vocals, `12,881` replies, `2,855` mimics, `vocal_mi_bits = 0.0038`**!
  - **Honest open gaps for `v68`:** `reversal_learning` (`-2.3%` STDP / `-0.5%` BAC), `td_sep = 0.000`, `2syl/3syl` multi-syllable syntax (`0.000`), and `observational_motor_imitation` (`0.000` due to late Era-2 eye loss).

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000010-genesis/infographic.webp`)](journal/runs/00000010-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, `100%`-symmetric seed-to-creature growth, `6`-layer `122`-neuron `6,447`-synapse E/I-balanced 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v67.mp4`)](journal/genesis-v67.mp4) (`40.13s`, `1280×768`, `av1` `yuv420p`)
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

# Run 17-kernel Blackwell SM 12.0 hardware roofline benchmark (verified 0 B spill)
./axion genesis bench --pop 1024 --substeps 256 --repeats 7

# Audit the evolved pure-emergence v67 colony (Gen 2,294, 500k ticks, 2.1M births)
./axion genesis probe --load examples/genesis-v67.gen
./axion genesis inspect --load examples/genesis-v67.gen

# Evolve a fresh 1024x1024 500,000-tick (~2,300-generation) pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 30000 --seed 6713 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 470000 --seed 6720 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v67.gen` (plus `v58`–`v66`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
