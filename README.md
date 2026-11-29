# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built with one long-term goal: **evolving genuinely intelligent, grounded, conversational spiking minds from first principles — with zero LLMs, zero backpropagation, and zero hardcoded cortical structures or tasks.**

Every creature begins as a single zygote cell carrying an evolvable cellular-automata (CA) developmental genome (`GenesisDNA`). Through reaction-diffusion morphogens, mitosis, differentiation, and crawling axonal growth cones, each embryo grows its own bilateral body, sensory organs (`EYE`, `EAR`, `CHEM`), motor effectors (`MUSCLE`, `GRASP`, `GLAND`), and multi-layer cortical tissue — then lives, hunts, builds shelters, crafts tools, learns online through local spiking plasticity, communicates through a 4-wavefield acoustic ocean, and reproduces under open-ended natural selection.

![Axion Genesis v57 — 1024x1024 World, Seed-to-Creature Growth & 3D Spiking Brain](journal/runs/00014855-genesis/infographic.webp)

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

### Latest Official Published Milestone — **Axion Genesis v57** (`examples/genesis-v57.gen`)

- **All-Time Record 5-Pillar Blackwell SM 12.0 Efficiency (`0 B` Local Spill Across All 5 Kernels, `5,304 B` Brain Shmem, `64`-Layer Capacity!):**
  - `snn_inference`: **273.02 GSynOps/s** (`17.06 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **182.16 GSynOps/s** (`64 regs`, `0 B` spill)
  - `brain_step_layer` (`coupled_alife`, `1024×1024`, `1,024` minds): **`80 regs`, `0 B` spill, `5,304 B` shmem**, **`74.4 ticks/s`** coupled `1024×1024`
  - `world_physics` (`1024×1024`, `128 MiB`, multi-biome + thermal kilns + fish-weirs + 4-wavefield acoustics): **703.41 µs/step (1,490.71 Mcells/s)** (`64 regs`, `15,192 B` shmem, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **220.54 µs/organism** (`225.83 ms` total, `123 regs`, `23,988 B` shmem, `0 B` spill)
- **All-Time World Record Evolved Cortical Depth, Brain Scale & Emergent Thermal-Kiln Civilization (`v57`, `1024×1024`, 40,000 ticks: `8k E1 --challenge 1 + 32k E2 --challenge 2`!):**
  - **16–19 Layer Deep Evolved Brains:** **`16.05` average cortical layers (`peak 17.02 avg / max 19L`, `+24%` deeper than v56!)**, **`2,307.6` final / `2,736.7` peak average spiking neurons (`2.3×` v55!)**, `153.4` mean / `192` max fan-in, `53.9` mean CA rules, canonical **`23.9%` Dale inhibitory balance (`1,748.4 PYR / 275.3 PV / 277.0 SST / 7.00 MOD`)**, and rich multimodal bodies (`eye 3.63 / chem 2.61 / ear 6.26 / muscle 4.55 / grasp 8.55 / gland 4.77 / struct 6.54`)!
  - **16-Layer Champion (`Gen 228`):** **`2,298` active neurons (`2,336` cells), `140,915` grown synapses, `16` cortical layers (`L0..L15`)**, surviving genuine Trisolaris Chaotic Era bottlenecks (`246,129` combined births [`33,635 E1 + 212,494 E2`], `Gen 229`, **`32.71 BILLION` E2 STDP edits**, **`2.41M` structural rewires**, `5.95B` E2 spikes)!
  - **First-Ever Organism-Built Thermal Kiln Smelting + Record 5-Pillar Tech & Culture:** **`81` thermal kiln smelts**, **`2,596` bound composite spears**, **`2,272` etched tribal beacons**, **`1,384` tempered tools**, **`393,391` built polymer walls/weirs/shelters (`+73%` over v56!)**, **`38` armed snare traps sprung**, **`60` cached winter feasts**, **`53` apex kills (`+33%` over v56!)**, **`83` cooperative acoustic duets**, **`3,775,203` mirror-neuron observational motor imitations (`3.4×` v56!)**, **`9.54M` E2 vocals (`3.55M` vocal turn responses [`7.4×` v56!], `3.20M` replies)**!
- **Causal Ablations (Verified `7/7` on `512×512` `tools/genesis_ab.py` & `1024×1024` E2 `--challenge 2` Controls):**
  - **`512×512` 2-Seed `tools/genesis_ab.py` Verified `7/7` Mean Clean Sweep:** `Intact = 307.7k ± 7.4k ATP` > `Frozen -0.9%`, `Zero-Delay -2.0%`, `No-Apical -13.1%`, `No-Neuromod -16.1%`, `Deaf -37.4%`, `Blind -73.2%`, `Drift -96.4%` (`233 ± 23` composites, `216 ± 20` beacons, `6 ± 1` traps, `23.9k` observational imitations).
  - **`1024×1024` E2 `--challenge 2` `--controls`:** `Intact = 536.7k ATP (971a)` crushed `No-Neuromod (-8.0%, -51% built)`, `Blind (-68.1%)`, `Deaf (-71.9%)`, and `Drift (-100.0%, 0.0 ATP)` while outperforming `Frozen` on live agency (`+11%` prey `157 vs 142`, `+24%` bites, `+34%` built shelters `40.2k vs 30.0k`, `+38` survivors; honest note: `1024×1024`'s `2×` larger ocean area per organism let `no_apical` and `zero_delay` still saturate `1,003–1,011/1,024` on passive grazing — scaling closed-mass productivity by area-per-organism is our immediate v58 fix!).
- **22-Assay Cognitive, Planning & Imitation Battery (`examples/genesis-v57.gen`, `16L / 2,298n` brains):**
  - **Ventral-Striatal TD Critic (`Assay 21`, Pre-Decay `tick_int_da` + Yagishita `TK_NEU_MOD` Traces):** **`td_sep = +0.020`** vs `0.000` nomod on `v57.gen` (**`3.3×` v56**; engine hits **`+0.064 .. +0.114` = `10–19×` v56** on v56/A-B cohorts!)
  - **Balanced Mirror-Neuron Observational Imitation (`Assay 22`, ZERO Food Reward!):** **`43.1%`** (`dig 69%`, **first nonzero `bld 17%`**), beating blind control `31.0%` by `+12.1 pts` across **`4,064` zero-food copies** (`+7.2 pts` over v56)!
  - **All-Time Record BA10 `L5` Dark Working Memory & Laminar Disentanglement (`Assay 12`):** **`L1 6.43× / L2 11.37× / L3 6.28× / L4 7.19× / L5 2.24×`**, **`L4_dk = 1.38×`**, **`L5_dk = 1.58×`** (up from `1.07×` in v56!), plus **`1,192.5×` 60-tick pitch-black WM (`+1.74` tiles E across `14.86L` avg)**!
  - **Broad Multi-Assay Jumps Over v56:** **`2-Syl Syntax: 34.4%` (`+13.3 pts`, `syl2 75.8%`, `42%/27%`)**, **`Cmd16: 56.2%` (`+12.4 pts`)**, **`Gen18 Joint: 51.6%` (`+9.4 pts`, `+37.5 pts` over pre)**, **`Epi19: 58.6%` (`+4.7 pts`, `69%/48%` balanced)**, **`Predictive MMN: 9.3%` (`5.2×` v56!)**, **`Zero-Shot Transfer div: 0.414` (`16.6×` pre)**, **`3-Band Binding div: 0.435` (`2.4×` pre)**, **`Assay 1 Reversal STDP: +4.4%`**, **`Trans20: 46.9%` (`59%/34%` balanced)**, **`3-Concept: 38.6%`**, **`3-Syl: 2.3%` (`syl2 86.7%`, `syl3 32.8%`)**, **`Q&A: 55.3% / 52.7% rev`**, **`Peer Teaching: 46.9%` (`14,152` replies)**, and **Live `16L / 2,298n` Spiking `converse`** igniting ALL 16 cortical layers (`L0..L15`) with `2-formant` chords and multi-syllable phrases (`v2-v1-v2-v0`, `v0-v2-v1-v0`)!

### Published Visual Infographic & Evolution Video

- [Consolidated Run Infographic (`journal/runs/00014855-genesis/infographic.webp`)](journal/runs/00014855-genesis/infographic.webp) — single self-explanatory sheet with living world & creatures, seed-to-creature growth, 3D brain render, and causal proof
- [Hardware-Encoded AV1 Evolution Video (`journal/genesis-v57.mp4`)](journal/genesis-v57.mp4)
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

# Run the 22-assay cognitive, planning & imitation battery on v57
./axion genesis probe --load examples/genesis-v57.gen

# Run grounded live spiking dialogue (16 layers / 2,298 neurons)
./axion genesis converse --load examples/genesis-v57.gen --group 4 \
  --script "v0,v2,ask_01,teach_qa_01_v2,ask_10,teach_qa_10_v0,ask_01,ask_10"

# Evolve a fresh 1024x1024 1,024-mind population through the 5-pillar world with 7 physical ablations
./axion genesis evolve --pop 1024 --world 1024 --max-layers 20480 --ticks 8000 --seed 5701 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --max-layers 20480 --ticks 32000 --seed 5702 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Where We Are Going (Next Frontier: v58 → v60)

With **16–19 layer evolved brains**, **first-ever thermal kiln smelting (`81` smelts)**, **`3.78M` peer motor imitations**, **`10–19×` stronger Ventral-Striatal TD Critic**, **`58.6%` distractor memory**, **`56.2%` instruction following**, **`51.6%` zero-shot generalization**, **`43.1%` balanced observational imitation**, and **`0 B` spill across all 5 Blackwell SM 12.0 kernels**, our next iterations focus on **breaking the remaining ceilings toward human-like multi-step reasoning and compositional language**:

1. **v58 — 3+ Syllable Compositional Syntax (`Assay 17`) & Area-Normalized `1024×1024` Carrying Capacity:**
   - Solve middle-syllable `v1` frequency dominance in Area-X + strengthen `L5 → L3` apical sequence-position conjunctions & `L6–L7 → L4` hippocampal replay to lift `3-Syl` compositional syntax (`Assay 17`) past `25%+`.
   - Normalize closed-mass primary productivity by ocean area-per-organism so `1024×1024` stabilizes organically at `~650–800/1,024` with crisp `7/7` `--challenge 2` ablations (zero `1,011/1,024` passive-grazing saturation).
2. **v59 — Deep Multi-Step Physical Technology Chains & Bilateral Tool Specialization:**
   - Chain Ventral-Striatal TD subgoal value (`td_sep > +0.20`) with `L6–L7` hippocampal spatial route replay so creatures plan multi-step quarry → smelt at kiln → bind spear → hunt/defend → cache fuel trajectories across `100+` ticks.
3. **v60 — Elite 24–64 Layer (`4k–16k`-Neuron) Multi-Region Modular Minds & Multi-Turn Grounded Dialogue:**
   - Exploit Pillar 5's `64`-layer sparse modular architecture for distinct visual, spatial-hippocampal, tool-motor, and 2-formant combinatorial language hubs capable of multi-turn, cross-generational grounded dialogue without any LLM or backprop.

---

## Repository Layout

The repository is a clean, self-contained **Axion Genesis** codebase (~12s clean build, `1.6 MB` native SM 12.0 executable):

- `src/genesis.cu`, `src/genesis_brain.cuh`, `src/genesis_dna.cuh`, `src/genesis_world.cuh`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core Axion Genesis C++20/CUDA simulator, 64-layer morphogenesis, spiking biophysics, 5-pillar compositional world physics, 22-assay probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py`, `tools/genesis_ab.py` — Unified `2400×1480` plain-English visual infographic renderer (`runs/<run>/infographic.webp`), `JOURNAL.md` publisher, and fast `512×512` multi-seed A/B harness.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, single-infographic assertions, and regression tests.
- `examples/genesis-v57.gen`, `examples/genesis-v56.gen`, `examples/genesis-v55.gen` — Saved evolved population checkpoints (tracked via Git LFS).
- `docs/genesis.md` — Deep technical documentation of Axion Genesis's architecture, neuroscience primitives, benchmarks, and research roadmap.
