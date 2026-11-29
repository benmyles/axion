# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v61 — Pure Emergence 1024x1024 World, Seed-to-Creature Growth & 3D Spiking Brain](journal/runs/00000004-genesis/infographic.webp)

---

## Core First-Principles Philosophy (`AGENTS.md`)

1. **Zero Layer-Index Specialization or Hardcoded Anatomy:** Every layer `0..63` in `brain_step_layer` (`src/genesis_brain.cuh`) runs the **exact same cellular equations**. `develop_organism_block` (`src/genesis_dna.cuh`) contains zero forced interneuron migration ratios, zero hardcoded cortical circuits, and zero pre-designed mammal seeds — founders start as a minimal 2–3 layer primitive seed (`~24` mutable rules, randomized plasticity LUTs & biophysical parameters) free to duplicate rules up to `96` and bud up to `64` layers (`16,384` neurons).
2. **Zero Hardcoded Neurotransmitters, Critics, Curiosity, or Mirror Neurons:** No hardcoded dopamine, acetylcholine, norepinephrine, TD value critics, curiosity bonuses, or vocal micro-controllers. Instead, organisms have minimal uniform building blocks:
   - **4 anonymous internal diffusible signaling channels** (`chem_sig[0..3]`) secreted strictly by evolved `TK_NEU_MOD` cells when they spike.
   - **Raw physical interoception & sensing** (`TK_EYE` physical lens-cone optics with zero dark vision, `TK_EAR` binaural 4-wavefield hearing, `TK_CHEM` external chemistry + raw ATP/dATP/dHP/body-temperature/touch interoception).
   - **Evolvable 16-entry × 2-bit local plasticity LUTs** (`dna.plast_lut[0..3]`) reading local spike coincidence, apical plateau state, activity rate, and anonymous internal chemical concentration `chem_sig[rule_id]`, plus DNA-evolved cell-intrinsic timescales (`slow_tau`) and short-term facilitation/depression (`fast_plast`).
3. **Zero Semantic or Organ-Count Cheats in the World:** Sound is purely 4 physical 2D damped acoustic wavefields (`acoust_p`, `v0`, `v1`, `v2`). There are zero vocal-band reward multipliers and zero organ-count foraging/evasion dice rolls. Vision, hearing, muscles, brains, and technology earn fitness strictly through **real physics & chemistry**:
   - **True Closed-Mass Planetary Cycle:** Dissolved inorganic mineral `chem_a` upwells onto sunlit reefs & shelves, photosynthesizes into `chem_b`, catalyzes at vents/kilns into `chem_c`, remineralizes 100% on decay, returns via organism respiration (`ATP burn → chem_a`), and recycles 100% on death (chemical plumes + physical edible `OBJ_FUEL` carcasses).
   - **Compositional Physics & Multi-Biome Geography:** Shallow-water hydrodynamics with quadratic drag and turbulent swimming wakes, tidal gyres, thermal conduction & polymer wall insulation, hydrodynamic fish-weirs, thermal kilns, permanent pitch-dark Midnight-Zone abyssal trenches, aperiodic 3-sun Trisolaran climate eras, barometric `acoust_p` storms, 360° 8-directional shy evasive `OBJ_PREY`, wall-blocked 360° `OBJ_APEX` predators, kinetic + sharp-tool inter-creature predation, and property-driven craftable objects (`hardness`, `thermal_cond`, `buoyancy`, `sharpness`, `bond_count`: `OBJ_STONE`, `OBJ_SHARD`, `OBJ_COMPOSITE`, `OBJ_TRAP`, `OBJ_BEACON`, `OBJ_CACHE`).
4. **Maximum Blackwell (`sm_120`) GPU Throughput:** Native Blackwell PTX/CUBIN kernels (`make NATIVE=1`) with **`0 B` local memory spill across all 5 GPU kernels**, `4 B/synapse`, `8 B/neuron`, coalesced `v4.u32` (128-bit) synaptic loads, and `5,192 B` shared-memory ring caching.

---

## Latest Official Published Milestone — **Axion Genesis v61 (360° Wildlife Perception, Quadratic Hydrodynamic Drag, Featherweight Epithelial Sensors & Midnight-Zone Abyssal Biome)** (`examples/genesis-v61.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **72,000 uninterrupted ticks** (`28,000` E1 Challenge 1 + `44,000` E2 Challenge 2 Trisolaran crucible — **ZERO extinction-guard interventions across all 72,000 ticks!**) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `128`-reef, `56`-vent)** world:

- **Major Pure-Physics World Upgrades in v61 (`AGENTS.md` 100% Compliant):**
  - **360° Omnidirectional Wildlife & 50% Deeper Apex Ecology:** Upgraded both `OBJ_PREY` evasion (`max 1.95`) and `OBJ_APEX` pursuit (`1.50` night / `1.05` day) from 4-axis cardinal scans to true **8-directional (360° cardinal + `0.707×` diagonal)** sensory tracking, eliminating diagonal blind-spot exploits, while expanding `OBJ_APEX` slot share by `+50%` (`s_apex` 3/32 vs. 2/32).
  - **Quadratic Hydrodynamic Drag & Speed-Scaled Turbulent Wakes:** Swimming drag now scales quadratically with fluid speed (`1 / (1 + 0.18 * v²)`), and full-throttle thrashing generates loud turbulent `acoust_p` wakes (`0.12 * thrust * v * mass_factor`) that alert 360° prey and predators — rewarding stealthy stalking and sensing over reckless blind sprinting.
  - **Permanent Pitch-Dark Midnight-Zone Abyssal Trenches & Featherweight Epithelial Sensors:** Deep ocean trenches (`ter < 0.85, water > 1.35`) attenuate ambient sunlight to `0.04` year-round and host `1/3` of all `340 ATP` calcified `OBJ_MEGAPOD` vaults (creating a permanent dark acoustic niche alongside sunlit pelagic reefs); sensory epithelia (`TK_EYE`, `TK_EAR`, `TK_CHEM`) weigh a realistic `0.08` mass units so multimodal organs never handicap swimming agility.
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Across ALL 5 GPU Kernels):**
  - `snn_inference`: **210.76 GSynOps/s** (`13.173 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **147.30 GSynOps/s** (`64 regs`, `0 B` spill)
  - `world_physics` (`256×256`): **30.23 µs/step (2,167.77 Mcells/s)** (`64 regs`, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **23.57 µs/organism** (`114 regs`, `0 B` spill)
  - `coupled_alife` (`1,024` minds): **692.3 ticks/s (`0.709 Mcreature-ticks/s`)** (`80 regs`, `5,192 B` shmem, `0 B` spill); `152.2 ticks/s` E1 / `81.5 ticks/s` E2 (with video recording) on `1024×1024`!
- **All-Time Pure-Emergence Ecology, Brain Depth & Toolcraft Records (`Gen 1 → Gen 360`, `255,681` Natural Births, `ZERO` Rescues):**
  - **Deep Layered Minds & Diverse Morphologies (`alive = 1,021/1,024`, `213` species, `337` lineages):** Evolved **`mean_areas = 5.68` layers (peaking at `10` layers!)**, **`37.7` mean CA rules (`max 42`)**, **`117.2` mean / `192` max fan-in**, `100%` bilateral champions, and top species reaching **`159` neurons (`5L`, `529 ATP`, `16` offspring)** with all four neural cell classes (`PYR 25.6 / PV 1.2 / SST 0.5 / MOD 9.7`).
  - **Record Hunting, Toolmaking, Trapping & Kiln Metallurgy (`44,000`-tick E2 Crucible):** **`15,800` live fleeing prey caught (`18,121` across E1+E2 — `+76%` vs. v60!)**, **`373` hard pods cracked (`57` tool-cracked `+128%`, `46` cooperative)**, **`7,707` tempered tools**, **`11,056` stones**, **`3,369` composite spears**, **`2,445` mechanical pressure traps (`6.7×` v60!)**, **`638` nocturnal shelters (`3.5×` v60!)**, **`37` polymer thermal kiln smelts (`6.2×` v60!)**, **`220` apex predators slain (`2.2×` v60!)**, **`1.12M` digs**, **`845k` builds**, **`1.56M` echo hits**, **`2.04B` spikes**, and **`3.99B` evolvable-LUT weight edits**.
- **Honest Physical Ablations & Multi-Seed `512×512` Multimodal Breakthrough:**
  - **`1024×1024` Official Crucible (`1,200` ticks, Challenge 2):** `Intact` (`485,622.3 ATP`, `1,041` prey, `26` pods) vs. **`Zero-Delay -13.1%` (`-42.3%` pods, `-65.0%` bites)**, **`No-Internal-Sig -3.8%` (`-6.9%` prey, `-26.9%` pods — `2.2×` stronger than v60!)**, **`Frozen -0.2%` (`-13.4%` dug, `-18.5%` built)**, **`Blind -4.8%` prey**, **`No-Apical -23.1%` pods**, **`Drift -81.0%` (`-92.8%` prey, survival `1,020 → 263`)**.
  - **Multi-Seed `512×512` A/B Breakthrough (`28k` ticks each, genuine carrying-capacity scarcity):**
    - **Seed 611 (`alive = 304/512`, `ZERO` rescues):** Brain size **doubled (`79.8` avg neurons, `5.76L` avg / `max 9L`)**, `ear = 9.10`, **`vocal_mi_bits = 0.1207` bits (`600×` v59!)**, and **`Deaf -96.0%`** (`alive 510 → 21`, `prey 659 → 14`) + `Zero-Delay -8.6%` + `Drift -87.4%`!
    - **Seed 612 (`100%` symmetry):** Co-evolved **`eye = 9.93` + `ear = 20.53`** (`vocal_mi_bits = 0.0560`) with **ALL 7/7 ablations deeply negative on BOTH energy AND survival**: **`Deaf -48.4%`**, **`Blind -24.6%`**, **`No-Apical -13.7%`**, **`Frozen -9.6%`**, **`Zero-Delay -6.6%`**, **`No-Internal-Sig -5.7%`**, **`Drift -100.0%`**!
- **Honest Cognitive Probe Highlights (`./axion genesis probe --load examples/genesis-v61.gen`):**
  - `reversal_learning`: **`+3.9%` live STDP gain** (`217,989.6` Intact vs. `209,903.0` Frozen — **`4.3×` v60!**)
  - `working_memory` (`60t` dark delay): **`1.772×` dark spike persistence** (`1,727.2 → 3,060.0 spk/t`, **`+6.57` tiles East dark drift** — new pure-emergence record!)
  - `agency_language` (`600t` held-out): **`357` live prey caught** (`6×` v59!), `73` tempered tools, `99` stones, `12` pods, `vocal_mi_bits = 0.0030`
  - `td_multistep_planning`: pure evolved anonymous `chem_sig[0..3]` separation **`+0.038` vs. `0.000`** nomod (**all-time pure-emergence record, `19×` v60!**)
  - `laminar_snr`: spontaneous deep-layer cue SNR emergence (`L3 1.40×` / `L4 1.30×` vs. `L1 0.41×` / `L2 0.47×`); `grounded_3concept_naming`: `0.175 → 0.198` (`c1 = 0.39`).

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000004-genesis/infographic.webp`)](journal/runs/00000004-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v61.mp4`)](journal/genesis-v61.mp4) (`40.56s`, `1280×768`, `av1` `yuv420p`)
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

# Run 5-kernel Blackwell SM 12.0 hardware roofline benchmark
./axion genesis bench --pop 1024 --substeps 256 --repeats 7

# Audit the evolved pure-emergence v61 colony
./axion genesis probe --load examples/genesis-v61.gen
./axion genesis inspect --load examples/genesis-v61.gen

# Evolve a fresh 1024x1024 pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --ticks 28000 --seed 6101 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --ticks 44000 --seed 6102 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v61.gen` (plus `v58`–`v60`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
