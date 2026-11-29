# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v58 — Pure Emergence 1024x1024 World, Seed-to-Creature Growth & 3D Spiking Brain](journal/runs/00000001-genesis/infographic.webp)

---

## Core First-Principles Philosophy (`AGENTS.md`)

1. **Zero Layer-Index Specialization or Hardcoded Anatomy:** Every layer `0..63` in `brain_step_layer` (`src/genesis_brain.cuh`) runs the **exact same cellular equations**. `develop_organism_block` (`src/genesis_dna.cuh`) contains zero forced interneuron migration ratios, zero hardcoded cortical circuits, and zero pre-designed mammal seeds — founders start as a minimal 2–3 layer primitive seed (`~24` mutable rules, randomized plasticity LUTs & biophysical parameters) free to duplicate rules up to `96` and bud up to `64` layers (`16,384` neurons).
2. **Zero Hardcoded Neurotransmitters, Critics, Curiosity, or Mirror Neurons:** No hardcoded dopamine, acetylcholine, norepinephrine, TD value critics, curiosity bonuses, or vocal micro-controllers. Instead, organisms have minimal uniform building blocks:
   - **4 anonymous internal diffusible signaling channels** (`chem_sig[0..3]`) secreted strictly by evolved `TK_NEU_MOD` cells when they spike.
   - **Raw physical interoception & sensing** (`TK_EYE` physical lens-cone optics with zero dark vision, `TK_EAR` binaural 4-wavefield hearing, `TK_CHEM` external chemistry + raw ATP/dATP/dHP/body-temperature/touch interoception).
   - **Evolvable 16-entry × 2-bit local plasticity LUTs** (`dna.plast_lut[0..3]`) reading local spike coincidence, apical plateau state, activity rate, and anonymous internal chemical concentration `chem_sig[rule_id]`, plus DNA-evolved cell-intrinsic timescales (`slow_tau`) and short-term facilitation/depression (`fast_plast`).
3. **Zero Semantic or Organ-Count Cheats in the World:** Sound is purely 4 physical 2D damped acoustic wavefields (`acoust_p`, `v0`, `v1`, `v2`). There are zero vocal-band reward multipliers and zero organ-count foraging/evasion dice rolls. Vision, hearing, muscles, brains, and technology earn fitness strictly through **real physics & chemistry**:
   - **True Closed-Mass Planetary Cycle:** Dissolved inorganic mineral `chem_a` upwells onto sunlit reefs & shelves, photosynthesizes into `chem_b`, catalyzes at vents/kilns into `chem_c`, remineralizes 100% on decay, returns via organism respiration (`ATP burn → chem_a`), and recycles 100% on death (chemical plumes + physical edible `OBJ_FUEL` carcasses).
   - **Compositional Physics & Multi-Biome Geography:** Shallow-water hydrodynamics, tidal gyres, thermal conduction & polymer wall insulation, hydrodynamic fish-weirs, thermal kilns, aperiodic 3-sun Trisolaran climate eras, barometric `acoust_p` storms, shy evasive `OBJ_PREY`, wall-blocked `OBJ_APEX` predators, kinetic + sharp-tool inter-creature predation, and property-driven craftable objects (`hardness`, `thermal_cond`, `buoyancy`, `sharpness`, `bond_count`: `OBJ_STONE`, `OBJ_SHARD`, `OBJ_COMPOSITE`, `OBJ_TRAP`, `OBJ_BEACON`, `OBJ_CACHE`).
4. **Maximum Blackwell (`sm_120`) GPU Throughput:** Native Blackwell PTX/CUBIN kernels (`make NATIVE=1`) with **`0 B` local memory spill across all 5 GPU kernels**, `4 B/synapse`, `8 B/neuron`, coalesced `v4.u32` (128-bit) synaptic loads, and `5,192 B` shared-memory ring caching.

---

## Latest Official Published Milestone — **Axion Genesis v58 (Pure Emergence)** (`examples/genesis-v58.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **60,000 ticks** (`24,000` E1 Challenge 1 + `36,000` E2 Challenge 2 Trisolaran crucible) on a **`1024×1024` (`1,048,576`-tile, `1,024`-organism)** world:

- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Across ALL 5 GPU Kernels):**
  - `snn_inference`: **270.73 GSynOps/s** (`16.92 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **189.61 GSynOps/s** (**4× faster** plastic SNN after removing intelligent-design branching; `64 regs`, `0 B` spill)
  - `world_physics` (`256×256`): **24.75 µs/step (2,648.24 Mcells/s)** (`64 regs`, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **18.29 µs/organism** (`114 regs`, `0 B` spill)
  - `coupled_alife` (`1,024` minds): **1,147.6 ticks/s (`1.175 Mcreature-ticks/s`)** (`80 regs`, `5,192 B` shmem, `0 B` spill); `86.4 ticks/s` full `1024×1024` evolution with 8–10L brains!
- **100% Organic Morphological, Cortical & E/I Evolution (`Gen 1 → Gen 299`, `312,398` Natural Births):**
  - **Spontaneous Encephalization:** Brain depth grew organically from **`2.45` → `8.37` average layers (`max 10L`)**, genome rulebook duplicated via Ohno divergence from **`24.0` → `35.9` CA rules (`max 41`)**, and hub connectivity grew to **`154.2` mean / `192` max fan-in** (`149.4` average neurons, `206.7` cells, `98%` bilateral symmetry; 8-layer Champion: `144` neurons, `10,081` synapses, `211` cells, `100%` bilateral!).
  - **Spontaneous Excitation/Inhibition Balance (Zero Forced Migration):** Natural selection alone evolved **`67.61` excitatory PYR, `14.75` PV+, `17.39` SST+, and `49.60` anonymous `MOD` secretory cells** (~`68% E / 32% I` balance!), paired with compound eyes (`eye = 28.71`), muscles (`12.13`), manipulators (`6.34`), glands (`4.61`), armor (`3.75`), and ears (`1.03`).
  - **Emergent Ecology & Compositional Technology (`36,000`-tick E2 Crucible):** **`6.87 BILLION` GPU spikes**, **`21.61 BILLION` evolvable-LUT synaptic edits**, **`10.00M` structural rewires**, **`424` apex predators slain** (vs `5,059` predator deaths), **`762` evasive prey hunted**, **`677` pods cracked** (`86` cooperative), **`1,442` nocturnal shelters**, **`6,067` stones chipped**, **`4,935` bound composite spears**, **`4,588` etched beacons**, **`756` tempered tools**, **`403` pressure traps sprung**, **`1,830` cached feasts**, **`19` thermal kiln smelts**, **`1,615,854` kinetic inter-creature bites**, **`7,813` kin transfers**, **`2.72M` tiles dug / `1.96M` walls built**, and **`10.78M` acoustic waves (`3.08M` replies, `85.2k` mimics)**.
- **Honest Physical Ablations (`1,200` ticks, `1024×1024`, Challenge 2 — ZERO Organ-Count or Neurotransmitter Cheats):**
  - **`Intact` (`229,324.3 ATP`, `100` prey, `2,788` bites, `35,113` built)** vs:
    - **`Blind` (Eyes OFF):** **`111,830.7 ATP (-51.2%)`**, survival `1,021 → 788`, prey `-72%` (`28`), built `-69%`!
    - **`No-Internal-Sig` (Anonymous `chem_sig[0..3]` OFF):** **`193,147.0 ATP (-15.8%)`**, prey `-49%` (`51`), bites `-54%`, built `-69%`!
    - **`Zero-Delay` (3D Axon Delays Flat):** **`213,380.5 ATP (-7.0%)`**, prey `-48%` (`52`), bites `-62%`!
    - **`Frozen` (Evolvable Plasticity LUTs OFF):** **`214,069.5 ATP (-6.7%)`**, prey `-43%` (`57`), bites `-49%`, built `-47%`!
    - **`Deaf` (Ears OFF):** `230,958.9 ATP (+0.7%)`, prey **`-26%` (`74`)**, bites `-9%` (honest reflection of low `ear=1.03` in this visually dominant lineage!).
    - **`No-Apical` (Apical Dendrites OFF):** `232,839.0 ATP (+1.5%)`, prey **`-5%` (`95`)**, bites `-5%`.
    - **`Drift` (Unselected Genetic Drift):** **`0.0 ATP (-100.0%)`**, `0` prey, `0` bites, `0` built!
  - **Every single ablation (7/7) reduced live prey hunting (`100` Intact > `95` No-Apical > `74` Deaf > `57` Frozen > `52` Zero-Delay > `51` No-Internal-Sig > `28` Blind > `0` Drift)!**
- **Honest Cognitive Probe Baseline (`./axion genesis probe --load examples/genesis-v58.gen`):**
  - `reversal_learning`: **`+4.7%` STDP gain & `+2.1%` apical BAC gain** (`95,476.5` Intact > `93,517.8` No-Apical > `91,226.0` Frozen)
  - `working_memory` (`60t` dark delay): **`+6.44` tiles East sustained directional drift** (`7.44L` avg)
  - `td_multistep_planning` (pure anonymous `chem_sig[0]`): **`+0.034` separation** (`0.131` rewarded chain vs `0.097` aversive, vs `0.000` when `chem_sig` silenced!)
  - `observational_motor_imitation` (zero hardcoded mirror comparator): **`44.8%` sighted vs `1.7%` blind** (`26×` visual behavioral coupling!)
  - Vocal Q&A / multi-syllable syntax probes remain near baseline (`~7–26%`) as expected after purging artificial vocal-band reward cheats — giving an honest, cheat-free scientific baseline for driving emergent communication & multi-step planning strictly through environmental physics and scale.

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000001-genesis/infographic.webp`)](journal/runs/00000001-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, 3D 8-layer brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v58.mp4`)](journal/genesis-v58.mp4) (`40.25s`, `1280×768`, `av1` `yuv420p`)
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

# Audit the evolved pure-emergence v58 colony
./axion genesis probe --load examples/genesis-v58.gen
./axion genesis inspect --load examples/genesis-v58.gen

# Evolve a fresh 1024x1024 pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --ticks 24000 --seed 5801 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --ticks 36000 --seed 5802 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v58.gen` — Official v58 pure-emergence checkpoint (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
