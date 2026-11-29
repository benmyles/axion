# AGENTS.md — Axion Genesis First-Principles Engineering Constitution

This document defines the non-negotiable philosophy, architectural boundaries, and development rules for **Axion Genesis** (`./axion genesis`). Read and obey this before changing a single line of code.

---

## 1. Core Philosophy: Build the Universe, Never Play Intelligent Designer

Our goal is to evolve genuinely intelligent, adaptive, communicative multicellular minds from a single seed cell — **with zero LLMs, zero backpropagation, and zero intelligent design of the creatures or their brains.**

Nature did not hand-code "Layer 3 = Broca's area", "Layer 5 = frontopolar executive cortex", "Layer 6 = hippocampal grid cells", or "dopamine = `r + 0.96*V(s') - V(s)`". Nature provided:
1. **Universal physical & chemical laws** (conservation of mass/energy, hydrodynamics, thermodynamics, optics, acoustics, reaction-diffusion chemistry, rigid-body & material mechanics), and
2. **Minimal, uniform, evolvable cellular building blocks** (a DNA rulebook, dividing/differentiating cells, diffusing morphogens, crawling connections, excitable membranes, anonymous internal chemical messengers, and evolvable local synaptic plasticity rules).

Everything else — bodies, organs, brain depth, cortical specialization, neuromodulator circuits, working memory, planning, curiosity, toolmaking, niche construction, predation, cooperation, and language — **must be able to emerge from the seed through natural selection, never engineered into the organism by hand.**

---

## 2. Hard Rules (NEVER Violate or Regress)

### A. Never Design Brain Layers, Circuits, or Cognitive Modules
- **NO layer-index specialization:** `brain_step_layer` (`src/genesis_brain.cuh`) MUST run the **exact same biophysical equations on every layer `0..63`**. Never write `if (layer_idx == 3)` ("HVC"), `if (layer_idx == 4)` ("PBWM"), `if (layer_idx == 5)` ("BA10"), or `if (layer_idx == 6 || layer_idx == 7)` ("hippocampus").
- **NO hardcoded brain anatomy in embryogenesis:** `develop_organism_block` (`src/genesis_dna.cuh`) MUST NOT hardcode coordinates (e.g. `vta_site`), forced interneuron migration ratios (`ei_mod` overwrites), Sperry column assignments (`s_col`), or special cortical wiring loops (`is_hvc_extra`, `no_direct_voc`, `is_desc_mix`, `is_asc_skip`). Every cell's tissue type, intrinsic parameters, and 3D axon growth cones must come strictly from the organism's evolved DNA rules (`GenesisDNA`).
- **NO pre-designed primordial mammal seed:** `make_primordial_dna` must stay minimal and primitive (a simple viable multicellular seed that can divide, sense, move, eat, and mutate freely), NOT a 46-rule pre-wired 12-layer mammal with hand-tuned eye placodes and syrinx niches.

### B. Never Hardcode Neurotransmitters, Critics, Curiosity, or Imitation
- **NO named/hardcoded neurotransmitters:** Do NOT hardcode `dopamine`, `acetylcholine`, `norepinephrine`, `serotonin`, Schultz TD reward-prediction errors (`rpe = net_r - da_baseline`), ventral-striatal value critics (`v_est`, `td_boot`), Schmidhuber curiosity (`pe_drop`), or Rizzolatti mirror-neuron comparators (`obs_im_da`, `peer_tpl_band`).
- **Use anonymous, evolvable internal building blocks instead:**
  - Organisms have **anonymous internal diffusible chemical channels** (`sig[0..3]`) secreted strictly by evolved secretory cells (`TK_NEU_MOD`) when they spike, decaying exponentially via simple diffusion/clearance.
  - Organisms have **raw physical interoception** (cells can sense raw ATP level, metabolic energy flux, tissue damage, and body temperature, just like real visceral/nociceptive receptors).
  - Synapses adapt strictly via **evolvable local plasticity rules** (`dna.plast_lut[0..3]`) reading local spike timing / eligibility and their receptor's anonymous internal signal `sig[rid]`. Whether evolution discovers 2-factor Hebbian STDP, anti-Hebbian balance, 3-factor reward-gated learning, attention gating, or something entirely alien is up to evolution — NEVER hardcoded by us.
- **NO hardcoded motor/vocal micro-controllers:** Do NOT hardcode songbird `Area-X` zero-sum vocal STDP, `LMAN` error-fold switching, `Uva → HVC` corollary discharge, glottic WTA locks, Bernoulli `air_sac` shunting, or hardcoded reciprocal claw inhibition. Effectors simply transduce arriving spikes into raw physical forces, actions, and wave emissions.

### C. Never Put Semantic or Organ-Count Cheats in the World
- **NO magic vocal semantics:** Never reward specific vocal bands in world physics (no `"v0 gives 2.15× reef food"`, `"v1 scares apex 0.25×"`, `"v2 shields acid/cold"`, or `"v0→v2 cracks megapods"`). Sound is purely a physical 2D wavefield (`acoust_p`, `v0`, `v1`, `v2`). If communication evolves, it must earn its value strictly through real physical consequences (e.g., alerting kin to real hazards/prey/food, echolocation reflections, coordinating physical force).
- **NO organ-count dice rolls or handouts:** Never multiply food gain or prey evasion by hardcoded `counts[TK_EYE]` / `counts[TK_EAR]` / `counts[TK_CHEM]` / `counts[TK_MUSCLE]` lookup tables. Eyes must help because visual rays let the brain steer toward food and away from danger; ears must help because acoustic waves warn of storms, prey, and predators in darkness; muscles must help because they produce physical thrust and torque.

### D. Tune the Environment, Physics & Chemistry — NOT the Creatures
When evolution stalls, plateaus, or fails to produce complex cognition, ask:
> *"What is missing from the **world's physics, chemistry, conservation laws, energy gradients, or physical affordances** — or is our simulation simply not running enough generations?"*

Allowed and encouraged engineering investments:
1. **Rich Physical & Chemical Laws (`src/genesis_world.cuh` + world interactions):**
   - Strict mass & energy conservation (finite mineral/carbon cycling, sunlight/geothermal energy input, death biomass recycling — zero infinite free food).
   - Multi-biome geography, fluid currents, thermodynamics (heat conduction, insulation, cooking/smelting), optics, acoustics, and compositional physical materials/objects (`hardness`, `sharpness`, `thermal_cond`, `buoyancy`, `bonds`, movable/stackable/combinable parts).
   - Real physical interactions: inter-creature kinetic predation/combat, shy physics-driven prey, autonomous physical hazards/predators blocked by walls, physical traps, thermal kilns, hydrodynamic nutrient traps (weirs), and cooperative multi-agent physical force tasks.
   - Environmental curriculum / richness (seasonal cycles, migrating resources, storms with real physical acoustic precursors, dark trenches, scarce passive calories vs. high-payoff active/crafted resources).
2. **GPU Throughput & Scale (`src/genesis.cu`, Blackwell SM 12.0):**
   - Keep **`0 B` local memory spill** across all 5 GPU kernels, `4 B/synapse`, `8 B/neuron`, `64`-layer (`16,384`-neuron) capacity, and push ticks/second as high as possible so evolution can run **100k–1M+ ticks and thousands of generations**.
   - Keep a fast multi-seed `512×512` A/B harness (`tools/genesis_ab.py`) to test **environmental** hypotheses scientifically before long `1024×1024` runs.
3. **Honest Measurement & Visual Clarity:**
   - Every official milestone includes honest physical ablations (`Intact` vs `Frozen`, `No-Apical`, `Zero-Delay`, `No-Internal-Sig`, `Blind`, `Deaf`, `Drift`), hardware NVENC AV1 video (`<= 60s`, `yuv420p`, verified with `ffprobe`, `ffmpeg -v error -f null -`, `gst-launch-1.0 decodebin`), and **strictly ONE consolidated, self-explanatory visual infographic** per run at `journal/runs/<run>/infographic.webp` (NEVER top-level `journal/*.webp`).
   - Always inspect rendered infographics and extracted video frames visually with `read_file` before publishing.

---

## 3. Quick Pre-Commit Self-Check

Before committing ANY change to `src/genesis_brain.cuh` or `src/genesis_dna.cuh`, verify:
1. Does this change introduce any `layer_idx == N` or `z == N` special cognitive role? → **REJECT.**
2. Does this change hardcode a named neurotransmitter, reward formula, critic, curiosity bonus, or imitation bonus? → **REJECT.**
3. Does this change hardcode a semantic meaning onto a vocal band or give an organ-count multiplier instead of real physics? → **REJECT.**
4. Does this change add a clean, uniform physical/chemical law to the world, OR a minimal, layer-agnostic evolvable cellular building block, OR a pure GPU optimization with `0 B` spill? → **PROCEED.**
