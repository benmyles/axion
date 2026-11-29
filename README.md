# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v62 — Pure Emergence 1024x1024 World, Seed-to-Creature Growth & 3D Spiking Brain](journal/runs/00000005-genesis/infographic.webp)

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
4. **Maximum Blackwell (`sm_120`) GPU Throughput:** Native Blackwell PTX/CUBIN kernels (`make NATIVE=1`) with **`0 B` local memory spill across all 5 GPU kernels**, `4 B/synapse`, `8 B/neuron`, coalesced `v4.u32` (128-bit) synaptic loads, and `5,192 B` shared-memory ring caching.

---

## Latest Official Published Milestone — **Axion Genesis v62 (Scale-Invariant Oligotrophic Ocean, SOFAR Aquatic Acoustics, Clean Chemo/Lateral-Line Physics & Diurnal/Nocturnal Niche Symmetry)** (`examples/genesis-v62.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **72,000 uninterrupted ticks** (`28,000` E1 Challenge 1 + `44,000` E2 Challenge 2 Trisolaran crucible — **ZERO extinction-guard interventions across all 72,000 ticks!**) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `16,384`-object, `128`-reef, `56`-vent)** world:

- **Major Pure-Physics World Upgrades in v62 (`AGENTS.md` 100% Compliant):**
  - **Exact Area-Proportional Wildlife Density & Oligotrophic Reef Oases:** Scaled `objects_for_world(1024)` to `16,384` (exact `1` physical world object per `64` tiles across `256/512/1024`), tightened `1024×1024` nomadic reef oases (`reef_d2 = 210`, `300`-tick migration) and oligotrophic shelves (`shelf_base = 0.0138` C2 / `0.0205` C1, smooth `pp_scale` floor `0.16`), ending the 2× passive food glut that previously let blind/deaf reef grazers saturate `1024×1024`.
  - **Eliminated Sensor Pacemaker Artifacts (Pure Physical Transduction):** Removed ubiquitous inert seawater mineral `chem_a` from `TK_CHEM ch0` (sensing only actual organic nutrients `chem_b`/`chem_c` above threshold) and removed self-motion (`cr.vx/vy`) feedback from `TK_EAR ch3` (sensing strictly external acoustic pressure + ocean fluid currents).
  - **Crisp Aquatic SOFAR-Channel Acoustics, Pelagic Clarity & Symmetric Day/Night Niches:** Lower-damping 2D underwater wave propagation (`p`, `v0`, `v1`, `v2`) carries calls, sonar echoes, and Newtonian shell-fracture (`1.80`) / apex-strike (`1.45`) shockwaves `1.5×` farther; sunlit pelagic optics reach `26` tiles (`0.0` in darkness); daytime `OBJ_APEX` stalks in complete laminar silence (`0.0` wake) alongside lethal daytime neurotoxic `OBJ_PREY` (`-85 HP` + toxin plume), balancing loud nocturnal sonar hunting & Midnight-Zone abyssal raids.
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Across ALL 5 GPU Kernels):**
  - `snn_inference`: **210.79 GSynOps/s** (`13.175 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **147.06 GSynOps/s** (`64 regs`, `0 B` spill)
  - `world_physics` (`256×256`): **30.18 µs/step (2,171.18 Mcells/s)** (`64 regs`, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **23.40 µs/organism** (`114 regs`, `0 B` spill)
  - `coupled_alife` (`1,024` minds): **819.8 ticks/s (`0.839 Mcreature-ticks/s` — `+18%` vs. v61!)** (`80 regs`, `5,192 B` shmem, `0 B` spill); `132.8 ticks/s` E1 / `108.6 ticks/s` E2 (with video recording) on `1024×1024`!
- **All-Time Pure-Emergence Ecology, Genome Complexity & Bioacoustic Records (`Gen 1 → Gen 331`, `279,236` Natural Births, `ZERO` Rescues):**
  - **All 7 Body Organ Types & All 4 Cortical Classes Co-Evolved (`alive = 1,022/1,024`, `278` species, `98–100%` bilateral champions):** E1 co-evolved `eye = 1.08 + ear = 2.76 + chem = 1.03 + muscle = 4.18 + grasp = 3.83 + gland = 4.62 + struct = 3.98` (`53.3` avg neurons); E2 reached **`ear = 3.76` (`376×` v61!)**, **`mean_rules = 43.5` (`max 51` — all-time genome record!)**, **`mean_areas = 4.76` (`max 9L`)**, **`43.9` avg neurons (`PYR 19.9 / PV 4.7 / SST 2.0 / MOD 17.3`)**, and a **`100%` bilateral `7`-layer, `78`-neuron, `5,122`-synapse champion** (`767 ATP`, `27` offspring)! (On `512×512` A/B Seed 625, pure-emergence brain size exploded nearly `5×` to **`194.2` avg neurons in E1 / `176.9` in E2 across `6.8` layers**!)
  - **Shattered Every Material Culture, Cooperation & Bioacoustic Record (`44,000`-tick E2 Crucible):** **`14,589` E2 live prey (`20,056` total across 72k ticks!)**, **`1,244` hard pods cracked (`1,642` total — `3.3×` v61!: `146` tool-cracked, `248` cooperative `5.4×`!)**, **`992` apex predators slain (`1,477` total — `4.5×` v61!)**, **`10,960` tempered tools**, **`14,771` stones**, **`9,994` bound composite spears (`3.0×` v61!)**, **`5,328` mechanical traps (`14.6×` v60!)**, **`5,366` etched tribal beacons (`17.3×` v61!)**, **`1,649` nocturnal shelters (`2.6×` v61!)**, **`984` cached granary feasts (`14.1×` v61!)**, **`27` kiln smelts (`47` total!)**, **`1,877` kin shares (`3.9×` v61!)**, **`40.42 MILLION` echolocation hits (`26×` v61!)**, **`6.52M` vocals (`409,345` behavioral responses `780×` v61, `4.71M` replies `435×`, `253,510` mimics `551×`)**, and **`2.31B` evolvable-LUT weight edits**.
- **Honest `1024×1024` Physical Ablations (`1,200` ticks, Challenge 2 — Record `-91.0%` Deaf Collapse!):**
  - **`Intact` (`395,241.0 ATP`, `alive = 1,020`, `877` prey, `11` pods, `5,994` built, `27` kin shares)** vs:
    - **`Deaf` (Ears OFF):** **`35,624.2 ATP (-91.0% ENERGY COLLAPSE!)`**, **`alive 1,020 → 200 (-80.4%)`**, **`prey 877 → 41 (-95.3%)`**, **`pods 11 → 0 (-100%)`**, **`built -86.9%`**, **`shared -100%`** — strongest `1024×1024` sensory ablation in Axion history! (And `-99.93%` / `alive 1,022 → 0` on validation Seed 626!)
    - **`Zero-Delay` (3D Axon Delays Flat):** **`353,727.9 ATP (-10.5%)`**, prey **`-23.3%` (`673`)**, pods **`-63.6%` (`4`)**, bites **`-37.3%`**, built **`-25.4%`**!
    - **`No-Apical` (Apical Dendrites OFF):** **`389,711.3 ATP (-1.4%)`**, prey **`-5.5%` (`829`)**, pods **`-72.7%` (`3`)**, built **`-24.8%`**!
    - **`Frozen` (Plasticity LUTs OFF):** pods **`-63.6%` (`4`)**, bites **`-25.6%`**!
    - **`No-Internal-Sig` (`chem_sig[0..3]` OFF):** pods **`-100.0%` (`0`)**!
    - **`Drift` (Unselected Genetic Drift):** **`0.0 ATP (-100.0% TOTAL EXTINCTION!)`**, `alive 1,020 → 5`!
- **Honest Cognitive Probe Breakthroughs (`./axion genesis probe --load examples/genesis-v62.gen` — All 64 Vocal/Cognitive Probes Awake!):**
  - `reversal_learning`: **BOTH `+0.7%` STDP AND `+6.5%` apical BAC gain** (`204,000.9` Intact > `202,527.6` Frozen > `191,626.8` No-Apical)
  - `working_memory` (`60t` dark delay): **`17.837×` sustained dark working-memory persistence** (`44.9 → 801.5 spk/t` — **`10×` v61!**) + `+3.21` tiles East dark drift
  - `laminar_snr`: spontaneous hierarchical laminar emergence (**`L1 1.38× → L2 1.71× → L3 3.36×` cue SNR — all-time record!**)
  - `predictive_mmn`: **`10.7%` mismatch negativity** (`9.7%` omission surprise)
  - `cultural_peer_teaching`: **`6×` student separation gain (`0.003 → 0.018`, `12,471` peer replies)**; `vocal_qa_grounding`: **`2.5×` separation gain (`0.008 → 0.020`, `rev_sep = 0.026`, `hit = 0.180`)**
  - `compositional_generalization`: **`voc_hit 0.273 → 0.359`, `mot_sep -0.148 → +0.003`, `joint_hit 0.000 → 0.125`**; `episodic_delayed_recall`: **`1.75×` cue SNR (`recall_hit = 0.188`)**; `relational_transitive_inference`: **`trans 0.266 → 0.289` (`ca_hit = 0.34`)**; `agency_language` (`600t`): `217` prey, `54,279` echo hits, `35,111` replies, `2,799` mimics!

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000005-genesis/infographic.webp`)](journal/runs/00000005-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, 7-layer 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v62.mp4`)](journal/genesis-v62.mp4) (`40.56s`, `1280×768`, `av1` `yuv420p`)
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

# Audit the evolved pure-emergence v62 colony
./axion genesis probe --load examples/genesis-v62.gen
./axion genesis inspect --load examples/genesis-v62.gen

# Evolve a fresh 1024x1024 pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --ticks 28000 --seed 6201 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --ticks 44000 --seed 6202 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v62.gen` (plus `v58`–`v61`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
