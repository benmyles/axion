# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Axion Genesis v59 — Pure Emergence 1024x1024 World, Seed-to-Creature Growth & 3D Spiking Brain](journal/runs/00000002-genesis/infographic.webp)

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

## Latest Official Published Milestone — **Axion Genesis v59 (Strict First-Law Thermodynamics, Pitch-Black Acoustic Ecology & Mohs Compositional Physics)** (`examples/genesis-v59.gen`)

Evolved strictly from our **minimal blank-slate 2–3 layer seed** across **60,000 uninterrupted ticks** (`24,000` E1 Challenge 1 + `36,000` E2 Challenge 2 Trisolaran crucible — **ZERO extinction-guard interventions across all 60,000 ticks!**) on a scale-invariant **`1024×1024` (`1,048,576`-tile, `1,024`-organism, `128`-reef, `56`-vent)** world:

- **Major Pure-Physics World Upgrades in v59 (`AGENTS.md` 100% Compliant):**
  - **Strict First-Law Thermodynamics:** Sealed both hidden free-energy loopholes — anabolic catalysis (`synth_atp: 8.0 → 0.8`) now earns its keep via digestion, polymer walls, composite bonding, and caches rather than infinite microbe ATP, and death biomass recycling + adult-only (`age >= 120`) carcasses are strictly bounded below birth investment (eliminating immobile cannibal-pileup perpetual motion; `bites` fell **14×** from v58's `1.62M` → `115.8k`!).
  - **Pitch-Black ~35% Night & Wavelength-Dependent Acoustics:** Real dark nights & Cryo-Eclipses (`light = 0.02`, zero `TK_EYE` photons), silent laminar daytime prey (`wake = 0.08`, color-coded edible vs. toxic morphs for vision) vs. loud nocturnal thrashing prey (`wake = 0.68`, `1.60×` `v1` sonar reflection) & faster nocturnal apexes (`acoust_p = 0.90`), plus wavelength-dependent wall reflections (`v1` & `v2`) and far-reaching barometric storm precursors (`d2 <= 180`).
  - **Mohs Structural Hardness & 2.5-Tile Sharp Spear Reach:** Calcified `OBJ_MEGAPOD` vaults (`210–260 ATP`) physically resist solo bare-handed taps (`0.02` dmg), cracking only via crafted hard/sharp tools (`OBJ_STONE`/`OBJ_SHARD`/`OBJ_COMPOSITE`), `>= 2` cooperating allies, or geothermal/polymer Thermal Kiln heat (`temp > 0.70`); sharp tools extend physical reach to `2.5` tiles, and weathered cobbles naturally form on rocky ore coasts & reefs.
  - **Scale-Invariant `1024×1024` Ecology, Lineage-Preserving Rescue & Co-Evolvable Allometry:** Exact `11.0%` reef & `1.2%` vent area coverage across `256/512/1024`, smooth closed-mass `pp_scale` damping, multi-tier lineage-preserving extinction guard, co-evolvable `birth_steps` (`6..48`), and realistic interior neural mass (`0.0005`).
- **Native Blackwell SM 12.0 Hardware Roofline (`0 B` Local Spill Across ALL 5 GPU Kernels):**
  - `snn_inference`: **210.86 GSynOps/s** (`13.18 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **147.22 GSynOps/s** (`64 regs`, `0 B` spill)
  - `world_physics` (`256×256`): **32.79 µs/step (1,998.69 Mcells/s)** (`64 regs`, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **23.34 µs/organism** (`114 regs`, `0 B` spill)
  - `coupled_alife` (`1,024` minds): **858.1 ticks/s (`0.879 Mcreature-ticks/s`)** (`80 regs`, `5,192 B` shmem, `0 B` spill); `150.2 ticks/s` full `1024×1024` evolution!
- **100% Organic Morphological, Multimodal & Ecological Evolution (`Gen 1 → Gen 284`, `197,850` Natural Births, `ZERO` Rescues):**
  - **Thriving Multimodal Active Swimmers (`alive = 980/1,024`, `188` species):** All 7 organ types evolved simultaneously (`ear = 1.54`, `eye = 0.24`, `chem = 0.48`, `muscle = 3.19`, `grasp = 2.50`, `gland = 5.14`, `struct = 0.15`), with brain depth up to **`max 12` layers**, **`41` CA rules**, **`192` max fan-in**, and spontaneous **`75% E / 23% I / 2% MOD` balance (`21.5 PYR / 2.3 PV / 4.2 SST / 0.64 MOD`)**.
  - **Breakthrough Real-World Hunting, Acoustic Culture & Material Tech (`36,000`-tick E2 Crucible):** **`5,006` live fleeing prey hunted** (**`6.6×` v58!**; `6,483` across E1+E2), **`5,113` tempered tools** (**`6.8×` v58!**), **`3,110` stones chipped**, **`1,575` bound composite spears**, **`160` pressure traps**, **`964` etched beacons**, **`77` hard pods (`5` tool-cracked, `11` coop)**, **`55` apex predators slain**, **`2` thermal kiln smelts**, **`28` shelter nights**, **`3,618` kin energy shares**, **`6.94M` echolocation hits**, **`9.58M` vocalizations (`1,147,955` replies, `150,503` turns, `152,230` mimics)**, **`711.6M` spikes**, and **`1.44B` evolvable-LUT weight edits**.
- **Honest Physical Ablations (`1,200` ticks, `1024×1024`, Challenge 2 — ZERO Organ-Count or Neurotransmitter Cheats):**
  - **`Intact` (`269,892.4 ATP`, `4,759` births, `170` prey, `115` kin shares, `4,793` built)** vs:
    - **`Deaf` (Ears OFF):** **`238,990.5 ATP (-11.5%)`**, births `-7.1%`, vocals `-24.9%` (flipped from v58's `+0.7%` -> **`-11.5%`**; reached **`-99.6%`** on acoustic-specialist `512×512` A/B seed 596!)
    - **`Frozen` (Evolvable Plasticity LUTs OFF):** **`246,513.7 ATP (-8.7%)`**, prey `-15.3%` (`144`), built `-42.2%`, dug `-35.3%`, kin sharing `-53.9%`!
    - **`No-Apical` (Apical Dendrites OFF):** **`260,032.7 ATP (-3.7%)`**, prey `-9.4%` (`154`), kin sharing `-33.0%` (flipped from v58's `+1.5%` -> **`-3.7%`**!)
    - **`Zero-Delay` (3D Axon Delays Flat):** `+0.6%` E, **`-24.1%` prey (`129`)**, `-40.7%` bites, `-56.5%` kin sharing!
    - **`No-Internal-Sig` / `Blind`:** `+4.6%` / `+0.7%` E (honest reflection of nocturnal ear-specialist dominance with `eye=0.24, mod=0.64`; `-44.3%` kin sharing on `No-Internal-Sig`, while visual-specialist `512×512` seed 592 showed **`Blind -33.3%`, `No-Apical -36.8%`, `Zero-Delay -18.2%`, `No-Internal-Sig -11.3%`**!).
    - **`Drift` (Unselected Genetic Drift):** **`53,235.3 ATP (-80.3%)`**, survival `1,022 → 335`, prey **`-95.3%` (`8`)**, built `-96.9%`!
- **Honest Cognitive Probe Highlights (`./axion genesis probe --load examples/genesis-v59.gen`):**
  - `reversal_learning`: **`+1.6%` STDP reversal gain** (`146,823.5` intact vs `144,540.8` frozen, `alive=511`)
  - `working_memory` (`60t` dark delay): **`1.434×` spike persistence** (`227.1 → 325.7 spk/t`, **`+4.46` tiles East dark drift**)
  - `agency_language` (`600t` held-out): **`60` prey, `41` pods (`8` tool-cracked, `25` coop), `48` tempered tools, `41.7k` echo hits, `32.9k` vocal replies, `1,947` mimics**
  - `temporal_sequence_learning` (`01` vs `10`): **`0.020 → 0.255` (`12.8×` sequence divergence** via evolved LUTs)
  - `compositional_3band_binding` (`012` vs `210`): **`0.354 → 0.889`**, `zeroshot_compositional_transfer`: **`0.033 → 0.351` (`10.6×`)**, `predictive_mmn`: **`12.2%` mismatch / `11.6%` omission**, `episodic_delayed_recall`: **`3.29×` cue SNR**, `grounded_3concept_naming`: **`9.3% → 14.8%`**, `compositional_generalization`: **`0.0% → 7.8%`**.

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00000002-genesis/infographic.webp`)](journal/runs/00000002-genesis/infographic.webp) — single self-explanatory sheet with living `1024×1024` world, seed-to-creature growth, 3D brain render, and honest feature-off ablations
- [Hardware-Encoded NVENC AV1 Evolution Video (`journal/genesis-v59.mp4`)](journal/genesis-v59.mp4) (`40.25s`, `1280×768`, `av1` `yuv420p`)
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

# Audit the evolved pure-emergence v59 colony
./axion genesis probe --load examples/genesis-v59.gen
./axion genesis inspect --load examples/genesis-v59.gen

# Evolve a fresh 1024x1024 pure-emergence population from 1 minimal seed cell
./axion genesis evolve --pop 1024 --world 1024 --ticks 24000 --seed 5931 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --ticks 36000 --seed 5932 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v59.gen` (and `examples/genesis-v58.gen`) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
