# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v66 — 400k-Tick / Gen 1,917 Pure-Emergence World, 100%-Symmetric Growth & 8-Layer 141-Neuron 3D Spiking Brain](journal/runs/00000009-genesis/infographic.webp)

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

## Latest Official Published Milestone — **Axion Genesis v66 (Blackwell Warp-64 + LPT 3-Stream Brain Turbo, Gap-Free 4-Step Pelagic Optics, Basilar Mechano-Acoustics & 400,000-Tick / Gen 1,917 Pure-Emergence Civilization)** (`examples/genesis-v66.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **400,000 uninterrupted ticks** (`30,000` Era-1 Cambrian seed at `649.3 ticks/s` with zero rescues + `370,000` Era-2 deep-time Challenge-2 crucible in **`10.2 min` at `602.1 ticks/s` with live NVENC AV1 capture — `+56%` faster than `v64` and `+12.5%` faster than `v65`!** — **`1,663,825` total natural births** [`1,565,168` E2], **`ZERO` rescues across the final `333,000` continuous ticks [`1.50M` consecutive natural births!]**, reaching **`Gen 1,917`**!) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `16,384`-object, `128`-reef, `56`-vent)** world:

- **Blackwell SM 12.0 GPU Turbo Phase 2 & Pure-Physics Upgrades (`AGENTS.md` 100% Compliant, `0 B` Spill Across ALL 12 SM 12.0 Kernels):**
  - **Warp-64 Promotion, `ext_pre_qmask` Phase-2e Skip, LPT `dense → b64 → warp` Scheduling & Zero-Division Morphogenesis (`src/genesis_brain.cuh`, `src/genesis_dna.cuh`, `src/genesis.cpp`):** Widened `brain_step_warp` external source-ring cache to `64` cells (`12,096 B/CTA`, keeping full 32 concurrent layers/SM and promoting `80–89%` of all cortical layers onto the barrier-free warp tier!), added bit-exact `u64 ext_pre_qmask` quad-level Phase-2e skipping and parallel `popc64` slot assignment, switched 3-stream launch order to true Longest-Processing-Time (`dense → b64 → warp`), and replaced runtime `% 13` modulo divisions in morphogenesis with precomputed `rule_tk_mask` + stage/opcode separation (`OP_APOPTOSIS`/`OP_SIGNAL`/`+z`-budding) + `sz_tk_mask` cone pre-filtering — cutting **`brain_us` `1.41×` on `236`-neuron `v65` (`153 ns/layer`, `95 ns/layer` warp!)**, pushing **`v64` `1024×1024` to `541.0 ticks/s` (`1.42×`)**, **`v65` to `348.4 ticks/s` (`+19%`)**, and **default `256×256` to `3,440.2 ticks/s` (`6,916.5 ticks/s` in `tests/genesis.py`!)**.
  - **Gap-Free 4-Step Pelagic Optics, Basilar Mechano-Acoustics & Crisp Closed-Mass Reefs (`src/genesis_brain.cuh`, `src/genesis_world.cuh`):** Upgraded `TK_EYE` to a 4-step geometric lens cone (`2.5 / 6.5 / 14 / 28` tiles, eliminating close- and mid-range blind gaps while staying 100% blind in darkness and wall-occluded), added physical basilar-membrane broadband pressure coupling (`0.35×` `acoust_p`) alongside dominant 3-band spectral tuning (`v0/v1/v2`) on `TK_EAR`, sharpened closed-mass open-ocean plankton remineralization (`0.9956 / 0.9964` vs. `0.9988 / 0.9990` in built fish-weirs), and extended `OBJ_PREY` 360° vigilance (`d = 1..5`, `120 ATP` sunlit pelagic prey).
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Verified Across ALL 12 GPU Kernels):**
  - `snn_inference`: **210.63 GSynOps/s** (`13.164 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **153.68 GSynOps/s** (`9.605 Gneuron-ticks/s`, `64 regs`, `0 B` spill — all-time record!)
  - `world_physics`: **`21.94 µs` (`2,987 Mcells/s`) @ `256×256`**, **`66.82 µs` (`3,923 Mcells/s`) @ `512×512`**, **`444.58 µs` (`2,359 Mcells/s`, `93,952 KiB`) @ `1024×1024`** (`64 regs`, `0 B` spill)
  - `coupled_alife`: **`3,440.2 ticks/s`** default `256×256` (**`6,916.5 ticks/s`** in `tests/genesis.py` — all-time record!), **`541.0 ticks/s` (`1.42×`)** on `v64` @ `1024×1024`, **`348.4 ticks/s` (`+19%`, `153 ns/layer`)** on `236`-neuron `v65` @ `1024×1024`, **`982.3 ticks/s`** (`512`) / **`460.4 ticks/s`** (`1024`, `5,798` layers) on `v66`, and **`602.1 ticks/s` sustained over `370,000` ticks with live NVENC AV1 video recording!**
- **All-Time Pure-Emergence Generation, Genome, Symmetry & Material-Culture Records (`Gen 1 → Gen 1,917`, `1,663,825` Total Births):**
  - **100%-Symmetric Deep-Time Speciation & 90-Rule Genomes (`alive = 953/1,024`, `391` species [peaking at `477`!]):** **`mean_rules = 82.7` / `max 90 / 96` DNA rules (NEW ALL-TIME RECORD!)**, **`100%` population bilateral symmetry**, **`106.0` avg neurons (`78.1 PYR / 12.9 PV / 12.4 SST / 2.6 MOD` — balanced 24% Dale inhibition + MOD)**, `7.00` avg / `11` final (`max 16L` mid-run) layers, `125.0` mean / `192` max fan-in, massive `ear = 18.42` acoustic arrays (`eye = 0.20`, `3×` v65), crowned by a **`100%`-bilateral `8`-layer, `85`-rule, `141`-active-neuron (`102 PYR / 33 SST / 6 MOD`), `14,481`-synapse (`11,846` exc / `2,635` inh, `10,967` WM, `9,753` basal + `4,728` apical, `mean_delay = 3.01`) champion (`174` cells, `9` ears, `16` muscles, `4` claws, `2` vocal folds, `114,935` live edits)**!
  - **Shattered Nearly Every Material-Culture, Predation & Acoustic Record (`370,000`-tick E2 Crucible):** **`236,221` live fleeing prey hunted (ALL-TIME RECORD!)**, **`7,413` apex predators slain (ALL-TIME RECORD!)**, **`2,863` stag-hunt pods (`752` tool, `605` cooperative = `21.1%` coop share — up from `10.4%` in v64 and `13.7%` in v65!)**, **`120,968` stones quarried**, **`64,417` tempered tools**, **`66,946` composite spears (`2.1×` v65!)**, **`35,812` mechanical snare traps (ALL-TIME RECORD!)**, **`31,156` etched beacons (`7.7×` v65 ALL-TIME RECORD!)**, **`5,533` polymer shelters**, **`1,019` cached feasts (`92` granaries)**, **`86` thermal kilns**, **`5.27M` dug / `4.03M` polymer walls built**, **`7,053` kin shares**, **`38.14M` sonar echoes**, **`28.53M` vocals (`6.48M` responses, `25.22M` replies, `4.08M` mimics)**, **`37.15B` spikes**, and **`41.50 BILLION` live weight edits**!
- **Honest `1024×1024` Held-Out Physical Ablations (`1,200` ticks, Challenge 2 — Record `479,226.6 ATP` Intact Harvest, `5 / 7` Negative on Energy, ALL `7 / 7` Causally Impactful!):**
  - **`Intact` (`479,226.6 ATP`, `alive = 1,019`, `5,896` births, `1,911` prey, `3,805` bites, `9,090` dug, `6,847` built, `217.17M` edits)** vs:
    - **`Deaf` (Ears OFF):** **`8,598.1 ATP (-98.2% TOTAL COLLAPSE!)`**, **`alive 1,019 → 39 (-96.2%)`**, **`prey 1,911 → 8 (-99.6%)`**, **`built -98.0%`**!
    - **`Zero-Delay` (3D Axon Delays Flat):** **`433,914.2 ATP (-9.5%)`**, **`prey -14.7%`**, **`bites -17.2%`**, **`shared -50.0%`**!
    - **`Blind` (Eyes OFF):** **`477,507.7 ATP (-0.4%)`**, **`bites -10.2%`**, **`built -5.2%`**!
    - **`No-Apical` (Apical Dendrites OFF):** **`477,805.8 ATP (-0.3%)`**, **`edits -29.8%` (`217.17M → 152.48M`)**, **`built -16.1%`**, **`dug -14.6%`**!
    - **`Frozen` (Plasticity LUTs OFF):** `489,005.6 ATP (+2.0% E)`, while causally dropping **`built -23.6%`**, **`dug -19.9%`**, **`bites -10.4%`**, **`shared -25.0%`**, `0` edits!
    - **`No-Internal-Sig` (`chem_sig[0..3]` OFF):** `480,469.7 ATP (+0.3% E)`, while causally dropping **`pods -66.7%`**, **`built -18.3%`**, **`dug -17.7%`** (and both blank-slate Era-1 seed `661` [`blind -10.7%`, `deaf -59.2%`, `noNM -12.6%`, `frz -12.2%`, `MI 0.0472b`] and C2 seed `663` hit **ALL `7 / 7` ablations negative simultaneously**!).
    - **`Drift` (Unselected Genetic Drift):** **`0.0 ATP (-100.0% TOTAL COLLAPSE!)`**, `alive 1,019 → 2`, `1.67` layers vs `6.90` layers!
- **Cognitive Probe Highlights (`./axion genesis probe --load examples/genesis-v66.gen`):**
  - `working_memory` (`60t` pitch darkness): **`2,380.7×` sustained dark persistence — NEW ALL-TIME PURE-EMERGENCE RECORD (`1.81×` v64!)** (`0.0 → 994.8 → 2,380.7 spk/t`, `+3.97` tiles East dark drift across `7.35` layers)!
  - `reversal_learning`: **BOTH STDP (`+5.7%`) AND apical BAC (`+1.1%`) positive simultaneously** (`182,605.4` Intact vs `172,681.1` Frozen / `180,576.2` No-Apical)!
  - `grounded_3concept_naming`: **`0.131 → 0.226` (`+72.5%` gain, `c0_hit = 0.61` — ALL-TIME NAMING RECORD!)**; `compositional_generalization`: **`0.289 → 0.398` (`+38%`, `joint_hit 0.000 → 0.031`)**; `predictive_mmn`: **`+9.0%` omission MMN** (`+0.6%` oddball); `laminar_snr`: **deep `L5_cue = 1.81×`** (`L3 1.05× → L4 1.06× → L5 1.81×`); `vocal_qa_grounding`: `33.9%` hit / `35.2%` reversal hit; `cultural_peer_teaching`: **`6,815` peer replies, `2.07M` imprints** (`34.9%` student hit); `agency_language` (`600t` held-out): **`244` prey**, `46` tempered, `5,591` echoes, `17,386` calls, **`3,148` responses, `15,628` replies, `4,209` mimics**, `vocal_mi_bits = 0.0014`.

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000009-genesis/infographic.webp`)](journal/runs/00000009-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, `100%`-symmetric seed-to-creature growth, `8`-layer `141`-neuron `14,481`-synapse 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v66.mp4`)](journal/genesis-v66.mp4) (`40.13s`, `1280×768`, `av1` `yuv420p`)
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

# Audit the evolved pure-emergence v66 colony (Gen 1,917, 100% symmetric, 1.66M births)
./axion genesis probe --load examples/genesis-v66.gen
./axion genesis inspect --load examples/genesis-v66.gen

# Evolve a fresh 1024x1024 ~2,000-generation pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 30000 --seed 6612 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 370000 --seed 6620 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v66.gen` (plus `v58`–`v65`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
