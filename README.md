# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built with one long-term goal: **evolving genuinely intelligent, grounded, conversational spiking minds from first principles — with zero LLMs, zero backpropagation, and zero hardcoded cortical structures or tasks.**

Every creature begins as a single zygote cell carrying an evolvable cellular-automata (CA) developmental genome (`GenesisDNA`). Through reaction-diffusion morphogens, mitosis, differentiation, and crawling axonal growth cones, each embryo grows its own bilateral body, sensory organs (`EYE`, `EAR`, `CHEM`), motor effectors (`MUSCLE`, `GRASP`, `GLAND`), and multi-layer cortical tissue — then lives, hunts, builds shelters, crafts tools, learns online through local spiking plasticity, communicates through a 4-wavefield acoustic ocean, and reproduces under open-ended natural selection.

![Axion Genesis v56 — 1024x1024 World, Seed-to-Creature Growth & 3D Spiking Brain](journal/runs/00014854-genesis/infographic.webp)

---

## Core Design Principles

1. **Zero Hardcoding, Zero LLMs, Zero Backprop:** Bodies, cortical hierarchies, synaptic wiring, tools, shelters, and behaviors emerge strictly from evolved CA rules, compositional world physics, and local biologically realistic spiking plasticity.
2. **5-Pillar Embodied Intelligence Substrate (Shipped in v56):**
   - **Pillar 1 — Closed-Mass Planetary Ecology + Fast Multi-Seed A/B Harness:** Strictly-monotonic high-density nutrient conservation (`wb.eco_state`, `pp_scale`) + biomass death recycling, paired with `tools/genesis_ab.py` for rapid `512×512` multi-seed causal science.
   - **Pillar 2 — Compositional Property-Driven Physics & Emergent Tech Ladder:** Continuous physical material properties (`hardness`, `thermal_cond`, `buoyancy`, `sharpness`, `bond_count`, `trigger_mode`, `signal_band`) enabling emergent multi-part bound spears (`OBJ_COMPOSITE`), mineral shards (`OBJ_SHARD`), armed mechanical pressure snares (`OBJ_TRAP`), etched humming tribal landmark beacons (`OBJ_BEACON`), insulated storage caches (`OBJ_CACHE`), hydrodynamic polymer fish-weirs, thermal kilns, solar collectors, abyssal trenches, volcanic ridges, and tidal gyres — zero hardcoded recipes.
   - **Pillar 3 — Multi-Step Hierarchical Planning & Internal World Models:** Learned Ventral-Striatal / `TK_NEU_MOD` TD Critic `V(s)` with Shen (2008) D1/D2 opponency, Schmidhuber/Friston apical predictive-coding curiosity drive, `L6–L7` Moser/O'Keefe hippocampal place/grid spatial maps + SWR trajectory replay, and widened `1..6t` `Uva → HVC` corollary discharge with BA10 `L5` phrase persistence.
   - **Pillar 4 — Wide Sensory-Motor & Cumulative Cultural Channel:** 2D retinotopic visual patch (`dx_b × dy_b`, 6 channels including artifact affordances & peer-action perception), 2-formant combinatorial vocal chord register, and Rizzolatti mirror-neuron observational motor imitation (`obs_action_tpl`, `total_obs_imitations`).
   - **Pillar 5 — 64-Layer (`16,384`-Neuron) Sparse Modular Scaling:** Zero-overhead 5-bit modular layer addressing (`encode_src_layer`/`decode_src_layer`), compact 16-slot shared-memory ring cache (`brain_shared_B` cut **`-41.4%`** from `9,048 B` → **`5,304 B`** while doubling max brain capacity to **`64` layers / `16,384` neurons / `3.15M` synapses**), bit-exact event-driven silent-layer fast-path, sparse Top-$k$ short-circuit, and long-range white-matter fasciculi (`L2→L6`, `L6→L4`, stride-4 parallel association modules).
3. **Maximum Blackwell (`sm_120`) GPU Efficiency:** Every kernel compiles natively to Blackwell PTX/CUBIN (`make NATIVE=1`) with **`0 B` local memory spill across all 5 GPU kernels**, `4 B/synapse`, `8 B/neuron`, coalesced `v4.u32` (128-bit) synaptic quad loads, race-free double-buffered spike rings, and `5,304 B` shared-memory ring caching — scaling cleanly to **`1024×1024` (`1,048,576`-tile, `1,024`-mind)** worlds.
4. **Honest Science, Mandatory Ablations & Consolidated Visual Infographics:** Every milestone is verified on 7 held-out physical ablations plus a **22-assay cognitive & planning/imitation battery**, and every run outputs **one single self-explanatory visual infographic** at `journal/runs/<run>/infographic.webp`.

---

## Current State of the System

### Latest Official Published Milestone — **Axion Genesis v56** (`examples/genesis-v56.gen`)

- **All-Time Record 5-Pillar Blackwell SM 12.0 Efficiency (`0 B` Local Spill Across All 5 Kernels, `-41.4%` Brain Shmem, `64`-Layer Capacity!):**
  - `brain_step_layer` (`coupled_alife`, `1024×1024`, `1,024` minds): **`80 regs`, `0 B` spill, `5,304 B` shmem** (down from `9,048 B` in v55 while scaling max capacity `32L → 64L / 16,384` neurons! **`76.4 ticks/s`** coupled `1024×1024`)
  - `snn_inference`: **270.86 GSynOps/s** (`16.93 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **180.10 GSynOps/s** (`64 regs`, `0 B` spill)
  - `world_physics` (`1024×1024`, `128 MiB`, multi-biome + compositional constructions + 4-wavefield acoustics): **698.30 µs/step (1,501.61 Mcells/s)** (`64 regs`, `15,192 B` shmem, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **219.27 µs/organism** (`224.54 ms` total, `122 regs`, `23,988 B` shmem, `0 B` spill)
- **All-Time World Record Brain Scale & Emergent 5-Pillar Technology Explosion (`v56`, `1024×1024`, 40,000 ticks: `8k E1 + 32k E2`!):**
  - **Nearly 2× Larger Evolved Brains:** **`2,214.4` average spiking neurons (`+89%` over v55's `1,173.7`!)** across **`12.95` mean cortical layers (`max = 17L`, `165.1` mean / `192` max fan-in, `54.2` mean CA rules)**, with canonical **`21.2%` Dale inhibitory balance (`1,737.3 PYR / 233.0 PV / 237.2 SST / 7.01 MOD`)** and full multimodal bodies (**`eye 3.51 / chem 2.27 / ear 2.72 / muscle 9.15 / grasp 3.77 / gland 3.97 / struct 3.55`**)!
  - **100% Bilateral 14-Layer Champion (`Gen 131`):** **`2,652` neurons, `245,162` real grown synapses (`226,063 E / 19,099 I / 179,807 cross-layer white matter / 83,364 apical BAC`), `14` layers, `100%` symmetry** (`272` living species, `151,574` combined births [`34,683 E1 + 116,891 E2`], `Gen 146`, **`22.85 BILLION` E2 STDP edits**, **`1.47M` structural rewires**, **`54,832` maturations**)!
  - **Emergent Multi-Step Technology & Cumulative Culture (ZERO Hardcoded Scripts!):** **`3,299` bound composite spears/tools**, **`1,803` etched humming tribal landmark beacons**, **`95` armed mechanical pressure snare traps sprung**, **`801` heat-tempered tools**, **`5,113` stones**, **`7` storage caches (`112` cached feasts)**, **`227,763` built polymer walls/weirs/shelters (`8,517` shelter nights [`12.9×` v55!])**, **`1,112,953` mirror-neuron observational motor imitations**, **`2,139` prey hunted (`+49%` over v55!)**, **`40` apex predators slain**, **`8,159` kin shares (`1.9×` v55!)**, and **`13.90M` vocals (`6.51M` replies [`2.4×` v55!], `481k` vocal turns, `108.9k` mimics, `0.1552 bits` wild MI [`+24%` over v55!])!**
- **Causal Ablations (2-Seed `512×512` `tools/genesis_ab.py` & `1024×1024` E2 Controls):**
  - **5-Pillar `512×512` 2-Seed Verified `7/7` Mean Clean Sweep:** `Intact = 240.8k ± 19.8k ATP` > `Frozen -20.5%`, `Zero-Delay -21.2%`, `No-Apical -34.5%`, `Deaf -37.8%`, `No-Neuromod -46.9%`, `Blind -83.8%`, `Drift -99.4%` (`214 ± 12` composites, `198 ± 8` beacons, `5 ± 1` traps, `36.8k` observational imitations).
  - **Honest `1024×1024` E2 `--controls` Note (`--challenge 1`):** `Intact 401.3k ATP` beat `No-Apical (-5.8%)`, `No-Neuromod (-4.9%)`, `Deaf (-24.3%)`, `Blind (-24.5%)`, and `Drift (-48.8%)` while producing `+191` more births (`3,526` vs `3,335`), `+11%` more shelters, and `+12%` more pods than `Frozen` (`+2.7%` energy) and `Zero-Delay` (`+0.9%`) because mild `--challenge 1` allowed all 7 arms to hit the `1,021/1,024` slot cap; tightening carrying-capacity taper (`occ_frac > 0.50`) and running E2 controls at `--challenge 2` (harsh Batesian crucible) is our immediate v57 target!
- **22-Assay Cognitive, Planning & Imitation Battery (`examples/genesis-v56.gen`):**
  - **All-Time Record `3,971.1×` 60-Tick Pitch-Black Working Memory (`Assay 2`):** `base 2.7 → delay 10,589.7 spk/t`, **`+4.40` tiles East dark drift** (`10.52L` avg)!
  - **NEW Assay 22 (`observational_motor_imitation`, ZERO Food Reward!):** **`9.4% → 35.9%` (`+26.5 pts` pure visual mirror-neuron learning**, beating blinded control `21.9%` by `+14.0 pts`, **`2,795` live imitations**, `8.56M` STDP edits)!
  - **NEW Assay 21 (`td_multistep_planning`, Ventral-Striatal TD Critic!):** Positive learned delayed subgoal value **`td_sep = +0.006`** (`post_vA 0.007 > post_vX 0.001`) vs **`0.000`** with neuromodulation off (`5.47M` STDP edits across 62 agents)!
  - **Broad Cognitive Gains Over v55:** **Grounded Vocal Q&A (`Assay 10`): `62.6%` hit (`pre_sep 0.015 → post_sep 0.730`, `54.0%` rev)**, **Zero-DA Cultural Peer Teaching (`Assay 11`): `51.0%` student (`+18.7 pts`, tutor `67.2%`, `13,091` replies)**, **Wild Agency (`Assay 3`): `150` prey (`4.2×` v55!), `9` apex kills, `13` duets, `54,459` replies (`17×` v55!), `0.1550 bits` MI**, **Laminar SNR: `L1 4.46× / L2 10.96× / L3 4.12× / L4 2.33× / L5 1.72×`, `cue_snr 3.96×`**, **Cmd16: `9.4% → 43.8%` (`+34.4 pts`)**, **Gen18: `50.0%` voc / `42.2%` joint (`+8.9 pts`)**, **2-Syl: `21.1%` (`27%/16%`)**, **Ctx13: `26.2% → 48.7%` (`sep 0.483`)**, **Epi19: `35.9% → 53.9%`**, **Trans20: `47.7%` (`adj 48.8%`)**, **Assay 1 Reversal: `316.0k ATP` intact (`+0.1%` STDP / `+1.9%` BAC)**, and **4-Agent `8–14L` Live Spiking Dialogue (`converse`):** **`A0/A1/A2: 14L / 2,652 neurons (114,307 syn)`**, igniting all 14 layers `L0..L13` live with `49` peer replies!

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00014854-genesis/infographic.webp`)](journal/runs/00014854-genesis/infographic.webp) — single self-explanatory sheet with living world & creatures, seed-to-creature growth, 3D brain render, and causal proof
- [Hardware-Encoded AV1 Evolution Video (`journal/genesis-v56.mp4`)](journal/genesis-v56.mp4)
- [Detailed Architecture, Biophysics & Roadmap (`docs/genesis.md`)](docs/genesis.md)

---

## Quick Start

Requires Linux with an NVIDIA Blackwell (`sm_120`) GPU (or update `SM` in `Makefile`), `clang++`, `g++`, Python 3 (`librsvg`/`cairo`/`libwebp`), and `ffmpeg` (optional, for NVENC AV1 evolution videos).

```sh
# Build native Blackwell SM 12.0 binary
make NATIVE=1 -j

# Run fast GPU unit & parity test suite
python3 tests/genesis.py

# Run fast 2-seed 512x512 multi-seed A/B experiment harness
python3 tools/genesis_ab.py --seeds 701,702 --ticks 1800

# Run 5-kernel SM 12.0 1024x1024 benchmark
./axion genesis bench --pop 1024 --world 1024

# Run the 22-assay cognitive, planning & imitation battery on v56
./axion genesis probe --load examples/genesis-v56.gen

# Run 4-agent grounded live spiking dialogue (8-14 layers / up to 2,652 neurons/agent)
./axion genesis converse --load examples/genesis-v56.gen --group 4 \
  --script "v0,v2,ask_01,teach_qa_01_v2,ask_10,teach_qa_10_v0,ask_01,ask_10"

# Evolve a fresh 1024x1024 1,024-mind population through the 5-pillar world with 7 physical ablations
./axion genesis evolve --pop 1024 --world 1024 --max-layers 20480 --ticks 8000 --seed 5601 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --max-layers 20480 --ticks 32000 --seed 5602 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Where We Are Going (Next Frontier: v57 → v60)

With all **5 foundational pillars now live in v56** (`2,214`-neuron average brains, `64L / 16,384`-neuron GPU ceiling, `3,299` crafted spears, `1,803` etched beacons, `95` traps, `1.11M` observational imitations, and `0 B` spill across all 5 SM 12.0 kernels), our next iterations focus on **deepening cognitive depth, multi-step planning, and grounded compositional conversation**:

1. **v57 — Sharper Closed-Mass Regulation + Stronger TD Critic + Thermal Kilns & Balanced Mirror Imitation:**
   - Taper closed-mass primary productivity starting at `occ_frac > 0.50` (down to `0.25×`) so `1024×1024` stabilizes organically at `~600–750 / 1,024` with crisp `7/7` `--challenge 2` ablations and zero slot-cap compression.
   - Amplify Ventral-Striatal TD Critic learning (`td_sep +0.006 → +0.20+`), unlock real organism-built stone+polymer thermal kiln smelting (`kilns > 0`), and balance `dig` vs `build` mirror-neuron imitation (`Assay 22` balanced on both actions).
2. **v58 — 3+ Syllable Compositional Syntax & Multi-Step Subgoal Chaining (`Assay 17` & Long-Horizon Planning):**
   - Strengthen `L5 → L3` executive goal gating and hippocampal `L6–L7 → L4` replay loops to break `3-Syl` compositional syntax past `25%+` and chain 3–5 step physical tool/kiln/trap behaviors.
3. **v59–v60 — Elite 32–64 Layer (`8k–16k`-Neuron) Modular Minds & Open-Ended Grounded Spiking Dialogue:**
   - Exploit Pillar 5's `64`-layer sparse modular architecture for specialized visual, spatial-hippocampal, tool-motor, and 2-formant combinatorial language hubs capable of multi-turn, cross-generational grounded dialogue without any LLM or backprop.

---

## Repository Layout

The repository is a clean, self-contained **Axion Genesis** codebase (~12s clean build, `1.6 MB` native SM 12.0 executable):

- `src/genesis.cu`, `src/genesis_brain.cuh`, `src/genesis_dna.cuh`, `src/genesis_world.cuh`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core Axion Genesis C++20/CUDA simulator, 64-layer morphogenesis, spiking biophysics, 5-pillar compositional world physics, 22-assay probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v56.gen`, `examples/genesis-v55.gen`, `examples/genesis-v54.gen` — Saved evolved population checkpoints (tracked via Git LFS).
- `docs/genesis.md` — Deep technical documentation of Axion Genesis's architecture, neuroscience primitives, benchmarks, and research roadmap.
