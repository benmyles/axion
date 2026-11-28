# Axion Genesis

**Axion Genesis** (`./axion genesis`) is a from-scratch C++20 / native Blackwell CUDA (`SM 12.0`) embodied Artificial Life and spiking-neuroscience simulator built with one long-term goal: **evolving genuinely intelligent, grounded, conversational spiking minds from first principles — with zero LLMs, zero backpropagation, and zero hardcoded cortical structures or tasks.**

Every creature begins as a single zygote cell carrying an evolvable cellular-automata (CA) developmental genome (`GenesisDNA`). Through reaction-diffusion morphogens, mitosis, differentiation, and crawling axonal growth cones, each embryo grows its own bilateral body, sensory organs (`EYE`, `EAR`, `CHEM`), motor effectors (`MUSCLE`, `GRASP`, `GLAND`), and multi-layer cortical tissue — then lives, hunts, builds shelters, crafts tools, learns online through local spiking plasticity, communicates through a 4-wavefield acoustic ocean, and reproduces under open-ended natural selection.

![Axion Genesis v55 — 1024x1024 Evolution Observatory](journal/genesis-evolve.webp)

---

## Core Design Principles

1. **Zero Hardcoding, Zero LLMs, Zero Backprop:** Bodies, cortical hierarchies, synaptic wiring, and behaviors emerge strictly from evolved CA rules, physical sensory-motor interaction, and local biologically realistic plasticity.
2. **True Biophysical Substrate Fidelity:** Rather than toy point-neuron perceptrons, Axion provides the key neuronal and synaptic primitives required for higher-order cognition to eventually emerge — two-compartment Larkum BAC apical/basal coincidence detection with selective `L3` associative gain (`a_g = 6.5/5.5/4.5`, `1.25×` BAC) and physiologically bounded dendritic & somatic thresholds/gains (`soma_thresh 560..880`, `apic_thresh 220..420`, `bac_gain 180..560`), **Thomson-Bannister intra-column proximal basal STF** (`p_col == s_col && stp <= 2 -> comp = 0`) with **Perin-Markram (2011) spatially clustered prefrontal micro-assemblies**, **3-tier Rigotti 4-column prefrontal executive feedback (`L5 → L4`, `L5 → L3`, `L4 → L3`, `n_br = 6`)**, **Murray (2014) 3-tier cortical working-memory timescale hierarchy** with **scale-invariant Weber-Fechner Hasselmo (2006) active cholinergic new-episode retirement & fresh `L3` distractor shielding**, **Turrigiano (2008) bidirectional motor-endplate homeostasis** on `TK_MUSCLE`/`TK_GRASP` preventing permanent `-DA` paralysis across seasonal flips, **Kuffler (1953) center-surround retinal background adaptation & symmetric Warm-ON / Cool-ON opponent ganglion channels** with collision-free rank-ordered sensory mosaics, **Rose (1967) phase-locked 2-ear opponent coding**, **Kurahashi & Menini (1997) olfactory CNG adaptation + seawater floor subtraction**, **pure `L3 → TK_GLAND` HVC/Broca corticobulbar funnel + frontopolar `L3 → L5` skip tract**, **zero-DA cultural peer teaching** via pure read-only LSO binaural spatial excess on the 2D GPU acoustic wavefield + juvenile Gadagkar (2016) efference-copy mirror comparator + non-vetoing Olveczky LMAN exploratory babbling, **Sperry-orthogonal `Uva→HVC` vocal efference copy** on `L3`, Barth-Poulet sparse higher-association global workspace coding on `L6..L_top`, **Ohno-duplicated `4→6` (`L0→L1`) & `6→7` (`L1→L2`) developmental paralog protection** alongside `NOTCH2NL` oSVZ radial-glia neurogenesis, immobility-gated Jadhav/Buzsáki awake hippocampal sharp-wave ripples, active 4-synapse NMDA dendritic subunits, PING gamma-cycle PV+/SST+/VIP+ three-interneuron microcircuits, sparse-preserving Vogels-Sprekeler iSTDP, isolated **Fee & Goldberg (2011) Songbird VTA → Area-X vocal performance evaluation RPE** (`voc_da_q`) with whole-fold multi-unit credit assignment & per-fold catalysis normalization, **Brower (1958) emetic Batesian neurotoxin** enabling real live 3-factor STDP reversal learning, **strict physical-shelter torpor & honest cortical excitotoxicity (`layer_idx > 0`)**, evolvable Southwell MGE/CGE postnatal E/I homeostasis (`18.2%–25.0%` GABAergic), signed Schultz TD + Habenula/VTA relief dopamine, sign-faithful per-neuron Vector-FA Burstprop, and honest energy-conserving tissue repair.
3. **Maximum Blackwell (`sm_120`) GPU Efficiency:** Every kernel compiles natively to Blackwell PTX/CUBIN (`make NATIVE=1`) with **`0 B` local memory spill across all 5 GPU kernels**, `4 B/synapse`, `8 B/neuron`, coalesced `v4.u32` (128-bit) synaptic quad loads, race-free double-buffered spike rings, and shared-memory ring caches — scaling cleanly to **`1024×1024` (`1,048,576`-tile, `1,024`-mind)** physical worlds at **`93.5 ticks/s`**.
4. **Honest Science & Mandatory Ablations:** Every major milestone is evaluated against **7 held-out physical ablations** (frozen plasticity with 100% identical short-term STD/STF parity, silenced apical tufts, uniform-mean axonal delays, silenced neuromodulation, blind, deaf, unselected drift) plus a **20-assay cognitive battery** spanning laminar `L1..L5` SNR, working memory, predictive mismatch negativity (MMN), grounded vocal Q&A, zero-DA cultural peer teaching, XOR context dialogue, 2- and 3-syllable syntax, zero-shot compositional generalization, episodic distractor reasoning, and transitive inference.

---

## Current State of the System

### Latest Official Published Milestone — **Axion Genesis v55** (`examples/genesis-v55.gen`)

- **All-Time Record `1024×1024` (`1,024`-Mind) Coupled Blackwell SM 12.0 Throughput (`93.5 ticks/s`, `0 B` Local Spill Across All 5 Kernels!):**
  - `brain_step_layer` (`coupled_alife`): **`80 regs`, `0 B` spill, `9,044 B` shmem** (**`93.5 ticks/s` — all-time `1024×1024` throughput peak!** up from `87.1` in v54!)
  - `snn_inference`: **272.93 GSynOps/s** (`17.06 Gneuron-ticks/s`, `60 regs`, `0 B` spill, `4 B/synapse`)
  - `snn_plastic`: **182.37 GSynOps/s** (`64 regs`, `0 B` spill)
  - `world_physics` (`1024×1024`, `128 MiB`, `s_reef[128]`, `s_storm[24]`, 4-wavefield acoustics): **668.63 µs/step (1,568.25 Mcells/s)** (`64 regs`, `15,188 B` shmem, `0 B` spill)
  - `ca_morphogenesis` (`1,024` zygotes): **213.05 µs/organism** (`218.16 ms` total, `121 regs`, `23,796 B` shmem, `0 B` spill)
- **Historic `1024×1024` CRUSHING `7/7` Honest Physical Ablation Clean Sweep (ZERO Saturation, ZERO Fake Guards, 100% STD/STF Parity!):**
  - **`Evolved Intact`: `210,560.4 ATP`** (`695 alive`, `3,935 births`, `21.08 mean ATP`, `10.46` mean layers, `64` prey, `185` pods, `25,269` built, `96,241` synth, `390.0M` STDP edits, `25,627` rewires)
  - `Plasticity Frozen (100% STD/STF parity)`: `166,464.4 ATP` (**`-20.9%` PASS!**, `537 alive`, `2,706 births`)
  - `Acoustic Hair Cells Silenced (Deaf)`: `129,131.1 ATP` (**`-38.7%` PASS!**, `381 alive`, `2,193 births`)
  - `Neuromodulation Silenced (DA=ACh=0)`: `113,106.3 ATP` (**`-46.3%` PASS!**, `340 alive`, `2,035 births`)
  - `Apical Dendrites Silenced (No BAC)`: `96,308.3 ATP` (**`-54.3%` PASS!**, `142 alive`, `1,422 births`)
  - `Axonal Delays Flattened (Uniform 3t)`: `85,601.8 ATP` (**`-59.3%` PASS!**, `93 alive`, `1,267 births`)
  - `Photoreceptors Blinded (Eyes Off)`: `38,358.6 ATP` (**`-81.8%` PASS!**, `178 alive`, `522 births`)
  - `Unselected Drift Control`: **`0.0 ATP` (`-100.0%` PASS!, `1 alive / 0 births`!)**
- **Thriving `1024×1024` Trisolaris-17 Ecology & `348`-Morph Deep `16L` Cortical Radiation (`v55`, 40,000 ticks: `8k E1 + 32k E2`!):**
  - **All-Time Record Species Diversity & Deep Encephalization:** **`alive = 1,015`** at tick 32,000, **`348` evolved morphs (`1.61×` v54! / `358` lineages)**, **`122,424` E2 natural births (`Gen 209`)**, **`9.83` mean cortical layers (`+1.40L` over v54!, `max = 16L`, `56.4` mean CA rules, `138.6` mean / `192` max fan-in)**, **`1,173.7` mean neurons (`21.8%` canonical Dale I: `911.5 PYR / 127.6 PV / 128.0 SST / 6.65 MOD`)**, **`98%` pop bilateral symmetry (`100%` bilateral champion `#0: 11L / 1,251n / 55,626 E / 3,464 I / 25,644 Apical BAC / 3.41t delay`)**, **`3.10B` spikes**, **`11.51B` live STDP edits**, **`939,097` rewires**, and **`33,518` post-natal maturations**!
  - **Rich Active Ecology & Apex Pack Hunting:** **`36` apex predators slain (`4.5×` v54!)**, **`621` pods (`2.0×` v54!, `173` cooperative cracks [`4.1×` v54!], `95` vocal duets [`3.4×` v54!], `11` tool cracks)**, **`1,434` evasive prey**, **`969` stones / `687` tempered tools**, **`660` shelters (`32` cached feasts)**, **`4,323` kin shares**, and **`7,967,061` vocals (`2,695,468` replies, `164,509` vocal turns, `37,813` mimics, `0.1250 bits` MI)**!
- **20-Assay Cognitive Battery & Multi-Agent Live Spiking Dialogue (`examples/genesis-v55.gen`):**
  - **Strong `Assay 1` `1024×1024` Seasonal Reversal (`1,200t`):** **`109,220.3 ATP` intact** vs `101,336.4` frozen (**`+7.8%` STDP**) vs `83,851.6` no-apical (**`+30.3%` BAC**, `alive = 253`!)
  - **2,483× Pitch-Black Working Memory (`Assay 2`, `60t`):** **`2,483.1×` persistence** with **zero dark baseline leak (`base 0.0 spk/t`, `8.36L` avg)**!
  - **`44×` Denser Dark BA10 `L5` Executive Assemblies (`Assay 12`):** `L3_dk 1.19× (n=10.7)`, `L4_dk 1.17× (n=10.7)`, **`L5_dk 1.20× (n=13.3` vs `0.3` in v54!)**
  - **Core Cognitive Probes:** **Context-Dependent XOR (`Ctx13`): `49.9%` (`+6.3 pts` over v54!, `sep 0.479`)**, **Grounded Vocal Q&A (`Assay 10`): `57.4%` hit / `59.2%` reversal (`64/64` vocalists)**, **Zero-DA Cultural Peer Teaching (`Assay 11`): tutor `67.7%`, student `15.4% -> 38.5%` (`+23.1 pts`, `9,199` replies)**, **Episodic Distractor Reasoning (`Epi19`): `55.6%` (`cos 0.291`)**, **Zero-Shot Compositional Generalization (`Gen18`): `50.0%` voc / `33.3%` joint**, **Relational Transitive Inference (`Trans20`): `44.4%` (`AC 60% / CA 29%`)**, **3-Concept Naming: `37.9%` (`34.5%` xmodal, `44/35/35%` balanced)**, **Cmd16: `0.0% -> 30.4%`**, **Delayed Recall: `20.5%` (`cue_snr 3.28×`)**, **2-Syl: `18.0%`**, **MMN: `+1.1%`**.
  - **4-Agent `7–10L` Multi-Agent Spiking Dialogue (`converse`):** **`A0: 10L/1,182n`, `A1: 8L/1,027n`, `A2: 8L/1,107n`, `A3: 7L/752n`** across 12 live turns (**`88` peer replies**, **`72,273` live STDP edits**, rich `L0..L9` laminar heatmaps) — zero LLMs!
- **Key Biophysical & Ecological Breakthroughs Shipped in v55:**
  - **Turrigiano (2008) Bidirectional Motor-Endplate Homeostasis (`src/genesis_brain.cuh`):** Bounded D2 motor brake (`inh_floor = -28`), recoverable `exc_floor = 6`, and upward recovery at `ema == 0` permanently prevent `-DA` shock paralysis on `TK_MUSCLE`/`TK_GRASP` across seasonal flips (`Cmd16` up to `85.5%` on balanced cohorts, `Assay 1` STDP `+7.8%`).
  - **Pure `L3 → TK_GLAND` HVC/Broca Funnel + Frontopolar `L3 → L5` Skip Tract (`src/genesis_dna.cuh`):** Eliminates `L2/L4` linear vocal interference while feeding premotor `L3` directly into BA10 `L5` (`n = 13.3` dark executive neurons!).
  - **Authentic Brower (1958) Emetic Batesian Neurotoxin & Per-Fold Catalysis Normalization (`src/genesis_brain.cuh`):** Creatures survive Bite #1 (`-15 ATP, -48 HP`) to learn via live `-1.00` VTA RPE STDP while non-learning controls die on Bite #2; normalizing `mot_catalyze` per active vocal fold removes Area-X penalty on catalysis.
  - **Honest Cortical Excitotoxicity (`layer_idx > 0 && > 2.5×`) & Strict Physical-Shelter Torpor (`near_wall`) (`src/genesis_brain.cuh`):** Eliminates the `700×` tax on healthy `L0` spikes / Larkum 2-spike BAC bursts and closes the open-ocean comatose drifter loophole, unlocking the crushing `7/7` ablation sweep (`-20.9%` frozen to `-81.8%` blind!).
  - **Sensory & Timing Fidelity (`src/genesis_brain.cuh`):** Rose (1967) phase-locked 2-ear opponent coding, Kurahashi & Menini (1997) olfactory CNG adaptation + seawater floor subtraction, scale-invariant Weber-Fechner `ext_ach_q`, unbiased 4-band `Uva → HVC`, and `0.36f` diurnal/nocturnal crossover above nocturnal catalyst glow.

### Published Plates & Evolution Video

- [Benchmark Observatory](journal/genesis-bench.webp) · [1024×1024 Evolution Observatory](journal/genesis-evolve.webp) · [20-Assay Cognitive Probe](journal/genesis-probe.webp) · [4-Agent Conversational Dialogue](journal/genesis-converse.webp)
- [Hardware-Encoded AV1 Evolution Video (`genesis-v55.mp4`)](journal/genesis-v55.mp4)
- [Detailed Architecture, Biophysics & Roadmap (`docs/genesis.md`)](docs/genesis.md)

---

## Quick Start

Requires Linux with an NVIDIA Blackwell (`sm_120`) GPU (or update `SM` in `Makefile`), `clang++`, `g++`, Python 3 (`Pillow`), and `ffmpeg` (optional, for NVENC AV1 evolution videos).

```sh
# Build native Blackwell SM 12.0 binary
make NATIVE=1 -j

# Run fast GPU unit & parity test suite
python3 tests/genesis.py

# Run 5-kernel SM 12.0 1024x1024 benchmark observatory
./axion genesis bench --pop 1024 --world 1024

# Run the 20-assay cognitive & neuroscience probe battery on the v55 population
./axion genesis probe --load examples/genesis-v55.gen

# Run 4-agent grounded live spiking dialogue (7-10 layers / 752-1,182 neurons/agent)
./axion genesis converse --load examples/genesis-v55.gen --group 4 \
  --script "v0,v1,teach_qa_01_v2,teach_qa_10_v0,ask_01,ask_10,ctx_food,wait_dark,ask_ctx,teach_p3_x,ask_p3_x,cmd_go"

# Evolve a fresh 1024x1024 1,024-mind population through Trisolaris-17 with 7 physical ablations
./axion genesis evolve --pop 1024 --world 1024 --ticks 8000 --seed 555 --challenge 1 --save e1.gen
./axion genesis evolve --pop 1024 --world 1024 --ticks 32000 --seed 555 --challenge 2 --load e1.gen --controls --save evolved.gen
```

---

## Where We Are Going (5-Pillar Roadmap to Human-Level Emergent Intelligence)

With v55 delivering a **crushing `7/7` honest ablation clean sweep (`-20.9%` frozen, `-38.7%` deaf, `-46.3%` no-neuromod, `-54.3%` no-apical, `-59.3%` zero-delay, `-81.8%` blind, `-100%` drift)**, **`93.5 ticks/s` coupled `1024×1024` Blackwell throughput (`0 B` spill)**, and **`348` evolved morphs at `9.83L` mean depth**, we are executing a **5-pillar architectural leap (`v56 → v60`)** to break through the causal-depth, planning-horizon, sensory-motor, cultural, and brain-scale ceilings:

1. **Pillar 1 — Closed-Mass Planetary Ecology & Fast Multi-Seed A/B Harness (`v56`):**
   - Replace manual scalar tuning with exact **global planetary energy/nutrient mass conservation** (fixed solar + geothermal primary productivity budget recycled strictly on death/decay -> smooth logistic carrying capacity across any brain/metabolism upgrade) plus a fast 60–90s `512×512` multi-seed A/B science harness.
2. **Pillar 2 — Compositional Physics & Emergent Multi-Step Technology Ladder (`v56–v57`):**
   - Property-driven physical materials & combinable objects (`hardness`, `thermal_cond`, `buoyancy`, `sharpness`, `bond_state`, `trigger_mode`), multi-tile functional constructions (hydrodynamic fish-weirs/catch basins, thermal kilns, insulated habitats, composite bound spears/beacons/traps/caches), and multi-biome planetary progression (abyssal trenches, thermal ridges, barren desert crossings, tidal currents).
3. **Pillar 3 — Multi-Step Hierarchical Planning & Internal World Models (`v56–v58`):**
   - **Learned Ventral-Striatal / `TK_NEU_MOD` TD Critic `V(s)`** (`δ = r + γV(s') - V(s)`) chaining 50–200 step subgoals via pure local 3-factor STDP (zero backprop!), **Intrinsic Curiosity / Predictive-Coding Exploration**, **`L6+` Hippocampal Place/Grid Spatial Maps + SWR Trajectory Replay**, and closing the **`L5 → L3` executive loop + wider `Uva → HVC` window** to crack **3+ syllable compositional syntax (`Assay 17`)**.
4. **Pillar 4 — Wide Sensory-Motor & Cumulative Cultural Channel (`v57–v59`):**
   - **2D Retinotopic Visual Patch** (`TK_EYE` seeing local layout, object properties, and peer actions/tools), expanded **compositional `TK_GRASP`** (combine/attach/aimed placement/activate), **richer 2-formant phoneme space** (16–36 discrete symbols), and **mirror-neuron observational action imitation** so inventions spread culturally and survive across generations.
5. **Pillar 5 — 10× Brain Scaling & Sparse Event-Driven Execution (`v58–v60`):**
   - **Event-driven sparse active-neuron execution** exploiting ~10% cortical sparsity (`3–8×` speedup), **multi-region modular cortical slabs** (V1, A1, Hippocampus, PFC, Motor, Language wired by sparse long-range white-matter tracts), and scaling elite minds from `~2k → 20k–100k` neurons on 8 GiB VRAM for true grounded open-ended spiking conversation.

---

## Repository Layout

The repository is a clean, self-contained **Axion Genesis** codebase (~12s clean build, `1.6 MB` native SM 12.0 executable):

- `src/genesis.cu`, `src/genesis_brain.cuh`, `src/genesis_dna.cuh`, `src/genesis_world.cuh`, `src/genesis.cpp`, `include/axion/genesis.hpp`, `include/axion/genesis_video.hpp` — Core Axion Genesis C++20/CUDA simulator, morphogenesis, spiking biophysics, Trisolaris world physics, 20-assay probe suite, and NVENC AV1 recorder.
- `src/main.cpp`, `src/journal.cpp`, `src/cuda_driver.hpp`, `src/life_runtime.hpp`, `tools/assemble.cpp` — Minimal CLI, zero-dependency CUDA driver loader, native cubin assembler, and embedded journal launcher.
- `tools/genesis_journal.py`, `tools/journal.py` — Dark-observatory `2200×1320` WebP plate renderer and `JOURNAL.md` publisher.
- `tests/genesis.py` — Automated GPU verification, `0 B` spill checks, and regression tests.
- `examples/genesis-v55.gen`, `examples/genesis-v54.gen`, `examples/genesis-v53.gen` — Saved evolved population checkpoints (tracked via Git LFS).
- `docs/genesis.md` — Deep technical documentation of Axion Genesis's architecture, neuroscience primitives, benchmarks, and research roadmap.
