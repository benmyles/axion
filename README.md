# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built around one non-negotiable engineering principle (enshrined in [`AGENTS.md`](AGENTS.md)):

> **Build the Universe, Never Play Intelligent Designer.**  
> Evolve genuinely intelligent, adaptive, communicative multicellular minds from a single minimal seed cell — **with zero LLMs, zero backpropagation, zero hand-designed brain layers, zero hardcoded neurotransmitters, and zero semantic cheats in the world.**

Every organism begins as ONE undifferentiated stem cell carrying a compact, expandable cellular-automata genome (`GenesisDNA`). Through uniform local morphogen diffusion, asymmetric mitosis, cell differentiation, and 3D crawling axon growth cones, each embryo grows its own body, sensory organs (`EYE`, `EAR`, `CHEM`), effectors (`MUSCLE`, `GRASP`, `GLAND`), and 1–64 layered spiking neural tissue — then lives, hunts, avoids predators, builds polymer shelters, crafts tools, learns online through evolvable local synaptic plasticity LUTs, emits physical acoustic waves, and reproduces under open-ended natural selection.

![Genesis v70.4 ocean, tissue development and held-out assays](journal/runs/00000017-genesis/infographic.webp)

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
4. **GPU execution.** Active tissue layers run on four CUDA execution widths (32, 64, 128 and 256 threads). Synapses occupy four bytes and neuron state eight bytes. The physics regression enumerates the loaded kernels and checks their local memory on the actual GPU.

---

## Current release, v70.4

The live 1024×1024 benchmark runs **5.0–6.5% faster** than v70.3 across three archived populations. The GPU also draws the video map from packed ocean fields. The old and new renderers agreed on 5.31 million tested pixels. A matched 2,048-tick run recording 172 AV1 frames fell from **6.20 to 2.75 seconds**.

A recorded 100,000-tick run from the archived founders finished with 1,021 survivors, 315,748 births and zero rescues. It reached generation 307 with +0.083 ppm dry-material drift. Freezing weights reduced held-out harvested ATP by 8.4%. None of the 1,021 screened hatchlings had both hearing and vocal tissue. Two of three separate populations established from fresh founders survived 8,000 ticks.

[Performance and scientific audit](docs/genesis-audit.md) · [Measurements](journal/runs/00000017-genesis/measurements.json) · [Checkpoint](examples/genesis-v70.4.gen) · [Observations](journal/runs/00000017-genesis/observations.json.gz) · [AV1 video](journal/genesis-v70.4.mp4)

A second 1024×1024 run continued the first surviving fresh scout into a new ocean. It completed **1,000,000 ticks in 12 minutes 13 seconds** with 911 survivors, 3,101,700 natural births, a maximum generation of 3,503 and zero rescues. Mean brain size fell from 109.3 to 19.5 neurons. Dry material drifted −51.940 ppm. The endpoint produced 886 auditory hatchlings and zero vocal hatchlings. [Million-tick infographic](journal/runs/00000018-genesis/infographic.webp) · [Measurements](journal/runs/00000018-genesis/measurements.json) · [Checkpoint](examples/genesis-v70.4-million.gen) · [AV1 video](journal/genesis-v70.4-million.mp4)

## v70.3 run

Every new cell draws mineral and ATP, including the first seed cell. Death returns its dry material to the ocean. Objects retain edible remnants and binding material until another organism consumes them or they decay. Use `./axion genesis evolve --material-budget` to measure the terrain, sediment, dissolved chemicals, living tissue, carried stocks and objects before hatching, after hatching and at the endpoint.

In a recorded 1024×1024 run, the final dry-material inventory differed from its starting value by **+0.060 parts per million after 100,000 ticks**. The run had 318,092 births, 1,019 survivors and zero rescues. Mean brain size fell from 83.4 to 26.3 neurons. An independent repeat from the same founders finished with 979 survivors, 0.1 mean neurons and +0.097 ppm material drift. One of the recorded cohort’s 1,019 screened hatchlings had both hearing and vocal tissue. These runs leave learned communication unestablished.

[Audit and GPU timings](docs/genesis-audit.md) · [Measurements](journal/runs/00000016-genesis/measurements.json) · [Endpoint checkpoint](examples/genesis-v70.3.gen) · [Observations](journal/runs/00000016-genesis/observations.json.gz) · [AV1 video](journal/genesis-v70.3.mp4)

## v70.2 run

On the RTX PRO 2000 Blackwell, the complete 1024×1024 benchmark ran **10.7–18.9% faster than v70.1** across three archived populations. The v68 founders improved from 2,035 to 2,420 ticks/s. The ocean fields occupy 79 MiB at this size. All 720 byte-level field fingerprints matched v70.1. The A/B harness can finish a scout when a census confirms extinction and records the number of ticks it executed.

A 100,000-tick repeat from the archived v70 founders finished with **1,022 survivors, 264,460 births and zero rescues** at 665.7 ticks/s with video. Mean brain size fell from 113.7 to 4.8 neurons, and freezing synapses increased held-out harvested energy by 1.2%. The communication screen checked all 1,022 surviving genomes. Two hatchlings had both hearing and vocal tissue. This cohort provides insufficient evidence of learned conversation.

[Performance and scientific audit](docs/genesis-audit.md) · [Measurements](journal/runs/00000015-genesis/measurements.json) · [Endpoint checkpoint](examples/genesis-v70.2.gen) · [Run evidence](journal/runs/00000015-genesis/observations.json.gz) · [AV1 video](journal/genesis-v70.2.mp4)

## v70.1 run

The same 512 archived founders completed 100,000 ticks in a 1024×1024 ocean with **1,021 survivors, 268,744 natural births and zero rescues**. The population reached generation 290 and represented 176 body morphologies. Mean brain size fell from 113.7 to 66.4 neurons. With video capture running, the selected arm averaged 559 ticks/s.

Freezing synapses reduced harvested energy by 4.8% across two held-out worlds. Silencing apical input reduced it by 31.6%. The vocal question-and-answer assay had zero eligible vocalists, and the observational motor probe showed no improvement after demonstrations.

[Audit and GPU timings](docs/genesis-audit.md) · [Founder genomes](examples/genesis-v70-founder.gen) · [Endpoint checkpoint](examples/genesis-v70.1.gen) · [Run evidence](journal/runs/00000014-genesis/observations.json.gz) · [AV1 video](journal/genesis-v70.1.mp4)

## Audited v70 run

The selected population finished 100,000 ticks on a 1024×1024 ocean with **1,023 survivors and 344,852 natural births**, without population rescue. It began with 512 organisms from the first surviving checkpoint in a repeat of three 512×512 scouts. The deepest surviving lineage reached generation 332. Brain size fell from 113.7 to 41.8 neurons on average.

In two held-out worlds, disabling vision reduced harvested energy by 20.8%, silencing apical input by 6.9% and freezing weights by 2.8%. The random-reproduction population went extinct before the assay. The vocal question-and-answer probe found zero eligible vocalists in its cohort. The run demonstrates sustained reproduction in this environment. Conversational intelligence remains an open goal.

[Audit and performance measurements](docs/genesis-audit.md) · [Founder genomes](examples/genesis-v70-founder.gen) · [Endpoint checkpoint](examples/genesis-v70.gen) · [Run evidence](journal/runs/00000013-genesis/observations.json.gz) · [AV1 video](journal/genesis-v70.mp4)

## Same-founder milestone, v68 and v69

Two 1024×1024 runs started from the same archived genomes, world seed 6820 and 512 hatchlings in 1,024 slots. The founder genomes came from a 30,000-tick first era. Each second era ran for 220,000 ticks in a new ocean. Checkpoints preserve genomes and organism records. A loaded population develops again from seed cells.

| Challenge 2 endpoint | v68 | v69 |
| --- | ---: | ---: |
| Living organisms | 53 | 62 |
| Natural births | 76,299 | 7,374 |
| Rescue additions | 19,742 inferred | 36,951 counted |
| Mean neurons at tick 1 | 48.3 | 3.1 |
| Mean neurons at the endpoint | 34.8 | 0.0 |

Earlier development changed interior organ fates into neurons by depth. In v69 the DNA differentiation rule selects the tissue throughout the body. Removing that substitution changed how the same genomes developed immediately. The v69 repeat also used one seasonal clock for prey and reefs, the prey object's stored energy at capture, and the same reserve and reproduction rules at every challenge level. This comparison measures the combined changes.

All eight v69 held-out arms harvested zero ATP. The zero-neuron endpoint and dependence on rescue additions provide no evidence of learned communication. In v68 the intact arm harvested 97,708 ATP. Freezing weights reduced that by 2.9%, removing apical input by 16.0%, and flattening delays increased it by 4.9%. The v68 drift arm started from fresh founders. The v69 drift arm used the same founders as the selected arm.

[Founder checkpoint](examples/genesis-v68-founder.gen) · [v68 observations](journal/runs/00000011-genesis/observations.json.gz) · [v68 video](journal/genesis-v68.mp4) · [v69 observations](journal/runs/00000012-genesis/observations.json.gz) · [v69 video](journal/genesis-v69.mp4)

## Quick Start

Requires Linux with an NVIDIA Blackwell (`sm_120`) GPU (or update `SM` in `Makefile`), `clang++`, `g++`, Python 3 (`librsvg`/`cairo`/`libwebp`), and `ffmpeg` (optional, for NVENC AV1 evolution videos).

```sh
# Build native Blackwell SM 12.0 binary
make NATIVE=1 -j

# Run fast GPU unit, 0B-spill & pure-emergence regression suite
make test

# Run fast 512x512 multi-seed A/B science harness from a fresh minimal seed
python3 tools/genesis_ab.py --load fresh --seeds 901,902 --ticks 8000 --challenge 1

# Run Blackwell SM 12.0 hardware roofline benchmark (verified 0 B spill)
./axion genesis bench --pop 1024 --substeps 256 --repeats 7

# Inspect the v70.4 endpoint and run its held-out probes
./axion genesis probe --load examples/genesis-v70.4.gen
./axion genesis inspect --load examples/genesis-v70.4.gen

# Repeat the second era from the archived v70 founders
./axion genesis evolve --pop 1024 --world 1024 --max-areas 32768 --max-syn-slabs 262144 --ticks 100000 --seed 704 --challenge 1 --load examples/genesis-v70-founder.gen --controls --save evolved.gen
```

---

## Repository Layout

- `AGENTS.md` — Non-negotiable first-principles engineering constitution ("Build the Universe, Never Play Intelligent Designer").
- `src/genesis_dna.cuh`, `src/genesis_brain.cuh`, `src/genesis_world.cuh`, `src/genesis.cu`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core C++20 / Blackwell SM 12.0 pure-emergence simulator, uniform 64-layer morphogenesis & spiking substrate, closed-mass compositional world physics, probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v70.4.gen` (plus the archived founders and v58–v70.3 checkpoints) — Official pure-emergence checkpoints (`AXGEN016`, tracked via Git LFS).
- `docs/genesis.md` — Detailed technical architecture, biophysics, world laws, and future environmental research roadmap.
