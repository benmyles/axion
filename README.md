# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v60 — Pure Emergence 1024x1024 World, Seed-to-Creature Growth & 3D Spiking Brain](journal/runs/00000003-genesis/infographic.webp)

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

## Latest Official Published Milestone — **Axion Genesis v60 (Patchy Ocean Desert, Diurnal-Stealth vs. Nocturnal-Sonar Duality & Costly Bioacoustics)** (`examples/genesis-v60.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **72,000 uninterrupted ticks** (`28,000` E1 Challenge 1 + `44,000` E2 Challenge 2 Trisolaran crucible — **ZERO extinction-guard interventions across all 72,000 ticks!**) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `128`-reef, `56`-vent)** world:

- **Major Pure-Physics World Upgrades in v60 (`AGENTS.md` 100% Compliant):**
  - **Patchy Ocean Productivity & Thermal Extremes:** Lean passive coastal shelves (`shelf_base = 0.0165` in Challenge 2, `pp_scale` floor `0.20`) paired with lush nomadic alternating Warm/Cool upwelling reefs (`pp_reef >= 0.62`, `reef_pk = 0.54`), harsher toxic decoy reefs (`cd += 0.30`), and wider Trisolaran Syzygy/Cryo-Eclipse thermal swings (`0.70` / `0.23`) insulated by built `MAT_POLYMER` shelters.
  - **Symmetric Diurnal-Visual vs. Nocturnal-Acoustic Duality:** Daytime `OBJ_APEX` becomes a stealth visual ambush predator (`acoust_p = 0.12`, visible 20 tiles to `TK_EYE`) while nocturnal `OBJ_APEX` hunts faster (`1.45`) and louder (`acoust_p = 1.05`) in pitch darkness; daytime `OBJ_PREY` glides silently (`0.05` wake) with stronger neurotoxin on toxic seasonal morphs (`55 HP`), while nocturnal `OBJ_PREY` thrashes loudly (`0.75` wake, `1.80×` `v1` sonar) and is always edible in darkness.
  - **K-Selected Longevity, Costly Bioacoustics & Rich Abyssal Megapods:** Raised reproductive maturity (`age >= 100`), added real vocal emission ATP cost (`0.032 ATP`, 4-tick cooldown) + stronger predator eavesdropping (`0.55×`) to prune meaningless vocal spam (`vocal_mi_bits` jumped **9×** on `1024×1024` and **28×** on `512×512`!), and enriched deep-abyssal `OBJ_MEGAPOD` vaults (`320 ATP` + `0.75` `chem_c` shatter burst).
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Across ALL 5 GPU Kernels):**
  - `snn_inference`: **210.87 GSynOps/s** (`13.18 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **147.76 GSynOps/s** (`64 regs`, `0 B` spill)
  - `world_physics` (`256×256`): **32.86 µs/step (1,994.19 Mcells/s)** (`64 regs`, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **23.56 µs/organism** (`114 regs`, `0 B` spill)
  - `coupled_alife` (`1,024` minds): **803.4 ticks/s (`0.823 Mcreature-ticks/s`)** (`80 regs`, `5,192 B` shmem, `0 B` spill); `95.7 ticks/s` full `1024×1024` evolution!
- **All-Time Pure-Emergence Hunting, Material Culture & Evolutionary Records (`Gen 1 → Gen 315`, `272,743` Natural Births, `ZERO` Rescues):**
  - **Thriving Active Swimmers (`alive = 1,021/1,024`, `253` species, `100%` bilateral champions):** Evolved streamlined muscular bodies (`muscle = 7.15`, `grasp = 2.78`, `gland = 3.16`, `chem = 1.71`, `struct = 0.42`), `34.0` CA rules (`max 38`), `93.8` mean / `192` max fan-in, `4.22L` mean (`max 8L`), `37.5` mean neurons (Species #2: `6L`, `73` neurons, `20` muscles!), and spontaneous **`76% PYR / 12% I / 12% MOD`** cortical balance.
  - **Record Hunting & Compositional Technology (`44,000`-tick E2 Crucible):** **`8,969` live fleeing prey caught** (**`13,131` across E1+E2 — `12×` v58!**), **`226` hard pods cracked (`25` tool-cracked, `75` cooperative — `5×`–`7×` v59!)**, **`6,297` tempered tools**, **`8,582` stones chipped**, **`3,891` bound composite spears**, **`364` mechanical pressure traps**, **`1,403` etched beacons**, **`182` nocturnal shelters**, **`31` cached feasts**, **`6` polymer thermal kiln smelts**, **`101` apex predators slain**, **`5.40M` echolocation hits**, **`1.58M` costly vocalizations (`73,877` replies, `vocal_mi_bits = 0.0018` — `9×` v59!)**, **`1.94B` spikes**, and **`3.47B` evolvable-LUT weight edits**.
- **Honest Physical Ablations (`1,200` ticks, `1024×1024`, Challenge 2 — 6/7 Negative on Energy Simultaneously!):**
  - **`Intact` (`488,366.4 ATP`, `802` prey, `2,052` bites, `77` kin shares, `8,532` built)** vs:
    - **`Zero-Delay` (3D Axon Delays Flat):** **`423,988.8 ATP (-13.2%)`**, prey `-7.1%` (`745`), bites **`-60.3%`**, built **`-32.9%`**, kin sharing **`-64.9%`**!
    - **`Deaf` (Ears OFF):** **`475,698.1 ATP (-2.6%)`**, prey **`-11.1%` (`713`)**!
    - **`No-Internal-Sig` (`chem_sig[0..3]` OFF):** **`479,979.7 ATP (-1.7%)`**, built **`-26.9%`**, kin sharing **`-35.1%`**!
    - **`Blind` (Eyes OFF):** **`481,006.8 ATP (-1.5%)`**, prey **`-6.9%` (`747`)**!
    - **`No-Apical` (Apical Dendrites OFF):** **`484,546.4 ATP (-0.8%)`**, prey `-3.7%` (`772`), bites `-16.3%`!
    - **`Frozen` (Plasticity LUTs OFF):** `+1.2%` E, **prey `-4.7%` (`764`), pods `-50.0%` (`4`), bites `-14.8%`, kin sharing `-26.0%`**!
    - **`Drift` (Unselected Genetic Drift):** **`71,320.4 ATP (-85.4%)`**, survival `1,019 → 250`, prey **`-98.0%` (`16`)**, built **`-90.9%`**!
  - **Multi-Seed `512×512` A/B Confirmation (28k ticks each):** Seed 601 achieved **ALL 7/7 ablations negative on BOTH total energy AND live prey** (`Zero-Delay -13.3%`, `Frozen -10.4%`, `Blind -5.0%`, `No-Internal-Sig -4.3%`, `Deaf -3.9%`, `No-Apical -2.1%`, `Drift -100.0%`; `vocal_mi_bits = 0.0057`, `10` kilns); Seed 602 achieved **7/7 negative on live prey** with **`No-Apical -58.4%` (`-76.5%` prey)**, **`Frozen -16.8%`**, **`Zero-Delay -14.7%`**, and **`Blind -1.4%`**!
- **Honest Cognitive Probe Highlights (`./axion genesis probe --load examples/genesis-v60.gen`):**
  - `reversal_learning`: **BOTH `+0.9%` STDP gain AND `+2.1%` apical BAC gain** (`244,148.1` Intact > `242,019.9` Frozen > `239,189.2` No-Apical, `alive = 509`)
  - `working_memory` (`60t` dark delay): **`1.622×` dark spike persistence** (`524.9 → 851.3 spk/t`, **`+4.63` tiles East dark drift**)
  - `agency_language` (`600t` held-out): **`286` live prey caught** (`4.8×` v59!), `93` tempered tools, `79` stones, `18` pods (`13` coop), `11` shelters, `39.8k` echo hits
  - `temporal_sequence_learning` (`01` vs `10`): **`0.128 → 0.571` (`4.5×` divergence)**, `predictive_mmn`: **`3.2%` vs `1.3%` no-BAC (`2.5×` apical BAC gain)**, `td_multistep_planning`: pure anonymous `chem_sig` sep **`+0.002` vs `0.000`** nomod.

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000003-genesis/infographic.webp`)](journal/runs/00000003-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v60.mp4`)](journal/genesis-v60.mp4) (`40.56s`, `1280×768`, `av1` `yuv420p`)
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

# Audit the evolved pure-emergence v60 colony
./axion genesis probe --load examples/genesis-v60.gen
./axion genesis inspect --load examples/genesis-v60.gen

# Evolve a fresh 1024x1024 pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --ticks 28000 --seed 6011 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --ticks 44000 --seed 6012 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v60.gen` (plus `v58`–`v59`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
