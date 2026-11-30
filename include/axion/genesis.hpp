#pragma once
#include "model.hpp"

namespace axion::genesis {

using u8 = unsigned char;
using i8 = signed char;
using u16 = unsigned short;
using i16 = short;
using u32 = unsigned int;
using i32 = int;
using u64 = unsigned long long;

// ---------------------------------------------------------------------------
// Axion Genesis v6: Unified Cellular-Automata Body+Brain DNA, Crawling Axon
// Growth Cones, Variable Fan-In Blocked Blackwell SNN & 256x256 GPU World
// ---------------------------------------------------------------------------
// ZERO hardcoded tasks, ZERO domain calculators, ZERO fixed body blueprints,
// ZERO fixed cortical stencils, ZERO pinned sensory/motor neuron indices,
// ZERO hardcoded learning rules.
// Every organism begins as ONE zygote stem cell in a unified 3D cellular
// tissue space (16x16 x L layers, growing unboundedly via asymmetric mitosis)
// governed by an expandable discrete CA-GRN rulebook (CARule[0..num_rules-1])
// that grows both body organs and spiking brain nuclei together, wires them
// via crawling axon growth cones into variable-fan-in 4 B/synapse Blackwell
// v4.u32 slabs, and continues post-natal juvenile->adult maturation driven by
// surplus ATP and spiking-activity neurotrophin feedback!

// Default world dimensions (runtime-scalable to 256x256, 512x512, or 1024x1024 via WorldBuffers & --world!)
inline constexpr u32 OCEAN_TILE_W = 64;
inline constexpr u32 OCEAN_TILE_H = 4;
inline constexpr u32 WORLD_W = 256;
inline constexpr u32 WORLD_H = 256;
inline constexpr u32 WORLD_MASK = 255;
inline constexpr u32 WORLD_CELLS = WORLD_W * WORLD_H;

// Unified anatomical tissue sheet: 16x16 = 256 cells per layer, growing across 1..64 layers (up to 16,384 neurons/org)!
inline constexpr u32 TISSUE_W = 16;
inline constexpr u32 TISSUE_H = 16;
inline constexpr u32 TISSUE_CELLS = TISSUE_W * TISSUE_H; // 256 unified somatic+neural cells / layer
inline constexpr i32 MIN_BIRTH_STEPS = 6;
inline constexpr i32 MAX_BIRTH_STEPS = 36;
// One full tissue sheet contains one dry-material unit; B stores 7.6 ATP per unit.
inline constexpr float CELL_MATERIAL = 1.0f / float(TISSUE_CELLS);
inline constexpr float CELL_ASSEMBLY_ATP = 8.0f * CELL_MATERIAL;
inline constexpr float FOOD_ATP_PER_UNIT = 7.6f;
inline constexpr u32 HARVEST_QUANTA_PER_ATP = 1u << 20;
inline constexpr u32 MAX_LAYERS_PER_CREATURE = 64;       // Up to 16,384 unified cells / neurons per organism!
inline constexpr u32 MAX_STRIPES_PER_LAYER = 12;         // Up to 12 x 16 = 192 variable fan-in synapses / neuron (3.15M syn/org)!
inline constexpr u32 SYN_PER_STRIPE = 16;
inline constexpr u32 QUADS_PER_STRIPE = SYN_PER_STRIPE / 4; // 4 x 128-bit v4.u32 coalesced loads (4 NMDA branch subunits/stripe!)
inline constexpr u32 LAYER_SYN_QUADS = TISSUE_CELLS * QUADS_PER_STRIPE; // 1,024 SynQuads per SynSlab (16 KiB)
inline constexpr u32 SUBSTEPS_PER_TICK = 4;

inline constexpr u32 MAX_DNA_RULES = 96; // Expandable discrete CA rulebook via Ohno gene duplication & divergence!
inline constexpr u32 MAX_POP = 2048;
inline constexpr u32 INVALID_SLAB = 0xffffffffu; // 32-bit slab IDs: unlocks 131k+ layer slabs & 262k+ SynSlabs!
inline constexpr u32 MAX_OBJECTS = 1024;
inline constexpr u16 INVALID_OBJ = 0xffffu;

// Persistent movable physical objects/artifacts & reactive prey/predators in the GPU world
enum ObjectKind : u16 {
    OBJ_NONE = 0,
    OBJ_POD = 1,       // Hard-shelled nutrient pod (42 ATP feast; cracks at kilns/vents or stone/composite anvils)
    OBJ_FUEL = 2,      // Cracked/cooked open multi-portion feast (immediately edible or cacheable)
    OBJ_STONE = 3,     // Heavy mineral hammer/weapon stone (chipped from coastal ore ridges, carryable tool!)
    OBJ_PREY = 4,      // Fast, shy bioluminescent glider (flees noisy approaches; seasonal Batesian morphs)
    OBJ_MEGAPOD = 5,   // Giant calcified cooperative/tool-required mega-pod (160 ATP communal vault!)
    OBJ_APEX = 6,      // Autonomous roaming apex predator (hunts lone swimmers; blocked by POLYMER walls)
    OBJ_SHARD = 7,     // Sharp mineral flake/blade chipped from ore (high sharpness, combinable!)
    OBJ_COMPOSITE = 8, // Multi-part bound composite spear/pick/tool (hardness+sharpness leverage up to 3.8x!)
    OBJ_BEACON = 9,    // Coated resonator driven by motion in the water
    OBJ_TRAP = 10,     // Armed mechanical pressure snare (immobilizes/wounds passing prey/apex + audible snap!)
    OBJ_CACHE = 11     // Insulated multi-portion storage cache (preserves up to 120 ATP for 3,200 ticks!)
};

struct alignas(16) WorldObject {
    float x, y;
    float vx, vy;
    float energy;
    float integrity;
    u16 kind;
    u16 carrier_id;   // 0xffff = free on ground, else creature slot carrying it (4B-aligned with kind for atomicCAS!)
    u16 age;
    u16 flags;        // bit 0: handled, bit 1: tempered/smelted, bit 2: cached/insulated,
                      // bit 3: warm/cool morph, bits 4..6: vault chord, bit 7: armed trap/active trigger
    // Compositional Physical Material Properties (0..255 continuous GPU physics — ZERO hardcoded scripts!)
    u8 hardness;      // Structural strength / cracking & mining leverage
    u8 thermal_cond;  // Heat conduction / kiln smelting retention
    u8 buoyancy;      // Hydrodynamic drift (20=anchored trap, 128=neutral, 220=floating beacon)
    u8 sharpness;     // Cutting/hunting/harvesting edge
    u8 bond_count;    // Bound composite components (0=raw, 1=hafted, 2+=multi-part mechanism)
    u8 trigger_mode;  // 0=passive, 1=coated resonator, 2=pressure snare trap, 3=insulated storage cache
    u8 signal_band;   // Acoustic resonance band (0..2)
    u8 _pad_obj;
    u32 creator_lin;  // Lineage ID of crafter (enables cross-generational artifact telemetry!)
    float solid_material; // Mineral and binder carried by this physical object
};
static_assert(sizeof(WorldObject) == 48);

// 128-bit coalesced synaptic stripe quad: 4 packed 32-bit plastic synapses loaded in 1 Blackwell v4.u32 instruction!
struct alignas(16) SynQuad {
    u32 x, y, z, w;
};
static_assert(sizeof(SynQuad) == 16);

// Unified Somatic + Neural Cellular Tissue Kinds (ALL coexist in the same 16x16 x L organism!)
enum TissueKind : u8 {
    TK_EMPTY = 0,     // Empty space outside the organism
    TK_STEM = 1,      // Undifferentiated dividing progenitor / radial glia stem cell
    TK_STRUCT = 2,    // Structural / calcified shell armor
    TK_MUSCLE = 3,    // Contractile effector: fires physical thrust & lever-arm torque from arriving spikes!
    TK_EYE = 4,       // Photoreceptor: casts directional optical rays & fires spikes down grown optic axons!
    TK_CHEM = 5,      // Chemoreceptor: senses local chem/temp gradients & fires spikes down olfactory axons!
    TK_EAR = 6,       // Mechano-acoustic hair cell: senses 3-band waves at its physical L/R body offset!
    TK_GRASP = 7,     // Manipulator / mandible / builder: spikes drive digging, pod pickup/cracking, building, eating!
    TK_GLAND = 8,     // Secretory effector for catalysis, light and three acoustic bands
    TK_NEU_EXC = 9,   // Excitatory spiking neuron (pyramidal/granule with evolved tau + active apical BAC plateau!)
    TK_NEU_PV = 10,   // Fast-spiking inhibitory cell
    TK_NEU_SST = 11,  // Inhibitory cell with an evolved projection compartment
    TK_NEU_MOD = 12,  // Spiking cell that releases an anonymous internal chemical signal
    TK_TYPES = 13
};

AX_FN bool tk_is_somatic(u8 tk) { return tk >= TK_STRUCT && tk <= TK_GLAND; }
AX_FN bool tk_is_sensor(u8 tk) { return tk == TK_EYE || tk == TK_CHEM || tk == TK_EAR; }
AX_FN bool tk_is_effector(u8 tk) { return tk == TK_MUSCLE || tk == TK_GRASP || tk == TK_GLAND; }
AX_FN bool tk_is_neuron(u8 tk) { return tk >= TK_NEU_EXC && tk <= TK_NEU_MOD; }
AX_FN bool tk_is_excitable(u8 tk) { return tk >= TK_MUSCLE && tk <= TK_NEU_MOD; }
AX_FN bool tk_is_inhibitory(u8 tk) { return tk == TK_NEU_PV || tk == TK_NEU_SST; }

// Discrete Developmental CA Rule Opcodes (Fundamental Biological Building Blocks!)
enum CAOpcode : u8 {
    OP_MITOSIS = 0,     // Asymmetric cell division into (Daughter A state, Daughter B state) along dir_mask (+x/-x/+y/-y/+z/-z)
    OP_SIGNAL = 1,      // Local morphogen emission/absorption & chemoaffinity surface tag writing
    OP_DIFF = 2,        // Specialize into ANY somatic organ or spiking neuron class + cell-intrinsic NMDA tau/dendrite gene
    OP_GROWTH_CONE = 3, // Sprout discrete crawling axon growth cone steered by chemical gradients & boundary tags!
    OP_APOPTOSIS = 4    // Programmed cell death / anatomical sculpting
};

// Geological terrain material classes
enum TerrainMat : u8 {
    MAT_LOAM = 0,
    MAT_ORE = 1,
    MAT_VENT = 2,
    MAT_POLYMER = 3,
    MAT_CATALYST = 4
};

// ---------------------------------------------------------------------------
// 16-Byte Discrete Developmental CA-GRN Rule (Condition -> Local Bio Action)
// ---------------------------------------------------------------------------
struct alignas(16) CARule {
    u8 match_state; // Required cell gene_state (0..15, or >=16 wildcard matching state & 15 / any!)
    u8 match_tk;    // 0 any living, 1 stem, 2 sensors, 3 neurons, 4 inhibitory, 5+ exact (code - 5) % TK_TYPES
    i8 chem_min[2]; // Wolpert morphogen lower concentration window on channels (c0, c1)
    i8 chem_max[2]; // Wolpert morphogen upper concentration window on channels (c0, c1)
    u8 opcode;      // CAOpcode (0..4)
    u8 dir_mask;    // Bits: 0:+x, 1:-x, 2:+y, 3:-y, 4:+z (bud deeper neural layer!), 5:-z, 6:bilateral mirror, 7:grad-steer
    u8 arg_a;       // OP_MITOSIS: daughter A state | OP_SIGNAL: chem ch | OP_DIFF: TissueKind | OP_CONE: target tk class
    u8 arg_b;       // OP_MITOSIS: daughter B state | OP_DIFF: tau+dendrite | OP_CONE: steer chem+sign+turn
    i8 param0;      // Emission delta / initial synaptic weight / division budget / cone step limit
    i8 param1;      // Morphogen polarity shift / apical comp pref / cone branch & layer-cross cue
    u8 chem_sel;    // low nibble: c0 (0..3), high nibble: c1 (0..3)
    u8 stage_pri;   // low 4b: priority, bits 4..5: stage (0=any, 1=embryo, 2=juvenile maturation), bits 6..7: rule_id
    u16 tag_bits;   // Surface chemoaffinity tag written by cell OR matched by crawling axon growth cones!
};
static_assert(sizeof(CARule) == 16);

// ---------------------------------------------------------------------------
// Expandable Unified Body+Brain CA-GRN DNA (1568 B max, Starts at ~32 Rules!)
// ---------------------------------------------------------------------------
struct alignas(16) GenesisDNA {
    CARule rules[MAX_DNA_RULES]; // 1536 B: expandable discrete rulebook (grows/shrinks via Ohno duplication!)
    u32 plast_lut[4];            //   16 B: 4 evolvable 16x2-bit 3-factor STDP dendritic plasticity LUTs
    // [0]=soma_leak, [1]=apical_leak, [2]=soma_thresh, [3]=apical_thresh,
    // [4]=bac_gain, [5]=adapt_inc, [6]=target_rate, [7]=symmetry_gene,
    // [8]=gland_mode, [9]=sens_gain, [10]=repro_bias, [11]=growth_atp_bias
    i8 bio_params[12];           //   12 B
    u8 num_rules;                //    1 B: active CA rules (6..MAX_DNA_RULES; duplicates & diverges freely!)
    u8 max_layers_gene;          //    1 B: evolved tissue depth ceiling (1..MAX_LAYERS_PER_CREATURE)
    u8 birth_steps;              //    1 B: embryonic CA steps at hatching (6..36 expressed)
    u8 adult_steps;              //    1 B: post-natal growth steps per maturation (1..6 expressed)
};
static_assert(sizeof(GenesisDNA) == 1568);

// ---------------------------------------------------------------------------
// Grown Unified Multicellular Body+Brain Phenotype (Output of Running CARules)
// ---------------------------------------------------------------------------
struct alignas(16) BodyPhenotype {
    u8 surface[TISSUE_CELLS]; // 256 B: Layer-0 16x16 anatomical body+head tissue map (for fast sensing & visualization!)
    u16 counts[TK_TYPES];     //  26 B: exact cell count of every somatic & neural TissueKind across ALL layers!
    u16 surface_counts[TK_TYPES]; // Tissue in contact with the external world
    u16 surface_cells;
    u16 total_cells;          //   2 B: total living cells across all layers
    u16 active_neurons;       //   2 B: total living spiking neurons across all layers
    u16 max_fanin;            //   2 B: peak variable fan-in of any single hub neuron in this organism!
    u8 grown_layers;          //   1 B: actual unified tissue layers grown (1..MAX_LAYERS_PER_CREATURE)
    u8 symmetry_pct;          //   1 B: bilateral anatomical symmetry % (0..100)
    u32 total_synapses;       //   4 B: total real synapses landed by crawling axon growth cones (supports 1M+!)

    float mass;
    float inv_mass;
    float inertia;
    float basal_cost;
    float com_x;              // Anatomical center of mass on 16x16 grid (for real lever-arm torque & optics!)
    float com_y;
    float thrust_cap;
    float torque_cap;
    float grasp_power;
    float gland_power;
    float armor_factor;
    u32 body_hash;
    u32 brain_hash;
    u32 cones_landed;         // Number of crawling axon growth-cone synapses formed!
    u32 _pad1[3];
};
static_assert(sizeof(BodyPhenotype) % 16 == 0);

// ---------------------------------------------------------------------------
// Embodied Creature Runtime State in the Living GPU World (Pure Emergence!)
// ---------------------------------------------------------------------------
// ZERO hardcoded neurotransmitters (no DA/ACh/NE/TD/curiosity/mirror hacks).
// Organisms carry 4 anonymous internal diffusible chemical channels `chem_sig[0..3]`
// secreted strictly by evolved TK_NEU_MOD cells, plus raw physical interoception
// (ATP, dATP, HP, dHP, body_temp) so any internal signaling system can evolve freely.
struct alignas(16) CreatureState {
    float x, y;
    float vx, vy;
    float theta, omega;
    float atp;
    float hp;
    float body_temp;
    float carry_soil;
    float carry_a;
    float carry_b;
    float carry_c;
    float prev_atp;
    float prev_hp;
    float last_d_atp;    // Raw physical metabolic energy flux (interoception)
    float last_d_hp;     // Raw physical tissue damage flux (interoception)
    float chem_sig[4];   // 4 anonymous internal diffusible signaling channels secreted by evolved TK_NEU_MOD cells

    // Emergent effector commands integrated directly from spikes landing on MUSCLE / GRASP / GLAND cells!
    float mot_thrust;
    float mot_turn;
    float mot_dig;
    float mot_build;
    float mot_eat;
    float mot_catalyze;
    float mot_vocal0;
    float mot_vocal1;
    float mot_vocal2;
    float mot_secrete;

    u32 alive;          // 0=dead/empty, 1=living, 2=gestating/dying
    u32 age;
    u32 generation;
    u32 lineage_id;
    u32 offspring;
    u32 tiles_dug;
    u32 tiles_built;
    u32 chem_synth;
    u32 vocal_pulses;
    u32 food_events;
    u32 bites_landed;
    u32 energy_shared;
    u32 plast_edits;
    u32 syn_rewires;
    u64 spikes_total;
    float energy_gained;
    float last_heard_theta; // Passive telemetry ONLY: heading when conspecific call arrived (never read by brain!)
    u32 last_heard_tick;    // Passive telemetry ONLY: tick when acoustic wave arrived
    u32 resp_heard_tick;    // Passive telemetry ONLY: listener-response meter
    u32 last_vocal_tick;    // Tick of this organism's last acoustic emission (pneumatic breath physics)
    u8 last_vocal_band;     // Passive telemetry: dominant vocal band (0|1|2)
    u8 last_heard_band;     // Passive telemetry: dominant heard band (0|1|2)
    u8 prev_vocal_band;     // Passive telemetry: previous vocal band (0|1|2, 3=none)
    u8 prev_vocal_age;      // Passive telemetry: ticks between emissions

    // Unified 3D Cellular Tissue Layer Slabs & Post-Natal Maturation Stage!
    u16 num_layers;
    u16 carried_obj; // INVALID_OBJ or index into WorldObjects
    u8 growth_stage; // 0=hatchling, 1=juvenile, 2=adult (grows live during life!)
    u8 last_action_code; // Passive telemetry only
    u8 _pad_cs[2];
    u32 layer_slabs[MAX_LAYERS_PER_CREATURE]; // GPU TissueSlab indices (up to 64 layers = 16,384 cells/neurons!)
};

// ---------------------------------------------------------------------------
// Unified GPU Tissue & Variable-Fan-In Synapse Slab Pool (Blackwell GDDR7!)
// ---------------------------------------------------------------------------
struct TissuePool {
    float *release; // Per creature, four secreted signals and one neural energy debit
    u32 max_layers;       // Total allocated 256-cell unified tissue slabs
    u32 max_syn_slabs;    // Total allocated 4,096-synapse coalesced v4.u32 SynSlabs
    u32 *layer_bitmap;    // Lock-free atomic allocation bitmap for tissue layers
    u32 *syn_bitmap;      // Lock-free atomic allocation bitmap for variable-fan-in SynSlabs

    // Per-Layer Unified Cellular Tissue & Spiking State [max_layers * 256]
    u64 *tissue;          // Persistent discrete CA state: kind, gene_state, budget/tau, surface_tag, 4x i8 morphogens
    u64 *neurons;         // Packed 8-byte multi-compartment spiking state (vs, va, ua, ring, ema, meta)
    u8 *spike_ring;       // 256 B/layer read-only previous-tick 8-substep spike history (100% race-free cross-layer reads!)
    u8 *spike_ring_next;  // 256 B/layer write-only current-tick spike history (swapped with spike_ring after step_brains!)

    // Variable Fan-In Blocked Coalesced v4.u32 Synapse Table!
    // Each layer slab owns up to MAX_STRIPES_PER_LAYER (12) SynSlabs -> up to 192 plastic synapses per hub neuron!
    // Stored 32-cell warp-tiled (syn_quad_idx(c, g)): 100% unit-stride coalesced 512 B warp loads & <=2 KiB sparse footprint!
    u32 *layer_syn_slabs;    // [max_layers * MAX_STRIPES_PER_LAYER] INVALID_SLAB if unallocated
    SynQuad *syn_slabs;      // [max_syn_slabs * 1024] 16-byte coalesced v4.u32 stripes (EXACT 4 B/synapse!)
    SynQuad *cell_stripe_meta; // [max_layers * 256] 16 B/cell: bytes 0..11 = stripe[0..11] (src_l|F_ELIG|F_DEP), w = cell_stripes!

    // Compact active-cell maps and silent-layer flags for the four execution widths
    u16 *layer_n_act;       // [max_layers] active excitable cell count (0..256)
    u8 *layer_act_pos;      // [max_layers * 256] compact cell c -> 2D tissue pos (uy*16+ux)
    u8 *layer_pos_to_c;     // [max_layers * 256] 2D tissue pos -> compact cell c (valid when tk_is_excitable)
    u8 *layer_active;       // [max_layers] 1 if any cell in slab had ring!=0 last tick, else 0 (skips silent src loads!)
    u8 *layer_active_next;  // [max_layers] current-tick active flag (swapped with layer_active after step_brains!)

    // Compact GPU Active Layer Worklists (1-Warp <=32, 2-Warp 33..64, 4-Warp 65..128, Full CTA 129..256!)
    u32 *work_list;       // [max_layers] dense layers (n_act > 128 -> 256-thread CTA)
    u32 *work_count;      // [2] exact live dense layers + dynamic cursor
    u32 *work_list_128;   // [max_layers] large-cortex layers (65 <= n_act <= 128 -> 128-thread CTA, 5/SM!)
    u32 *work_count_128;  // [2] exact live 128-cell layers + dynamic cursor
    u32 *work_list_64;    // [max_layers] medium layers (33 <= n_act <= 64 -> 64-thread CTA, 10/SM!)
    u32 *work_count_64;   // [2] exact live medium layers + dynamic cursor
    u32 *work_list_warp;  // [max_layers] sparse layers (n_act <= 32 && src <= 128 -> 1 warp/CTA, 24/SM!)
    u32 *work_count_warp; // [2] exact live sparse layers + dynamic cursor
};

// ---------------------------------------------------------------------------
// True Physical / Biological Interventions (ZERO fake score guards!)
// ---------------------------------------------------------------------------
struct AblationFlags {
    u32 freeze_plasticity = 0; // Disables STDP, homeostatic scaling & structural rewiring
    u32 silence_apical = 0;    // Sets apical dendritic current i_apical = 0 in membrane dynamics
    u32 zero_delays = 0;       // Flattens heterogeneous axon-length delays to uniform mean latency (3 substeps — honest polychrony test!)
    u32 silence_neuromod = 0;  // Disables the four anonymous internal signaling channels
    u32 blind_eyes = 0;        // Silences photoreceptor (TK_EYE) optical transduction
    u32 deaf_ears = 0;         // Silences mechano-acoustic hair-cell (TK_EAR) transduction
    u32 drift_mode = 0;        // Unselected neutral genetic drift (random parent replacement)
    u32 shift_chemistry = 0;   // Held-out environment perturbation (inverted seasonal reefs + shifted vents/storms)
    u32 challenge_tier = 1;    // 0=baseline, 1=trophic+day/night+storms, 2=harsh shifting crucible
};

// ---------------------------------------------------------------------------
// Runtime-Scalable World Device Buffer Views (Full Blackwell fp16 Packed
// World Fields: Chemistry, Water/Temp, Flow, Acoustics & Light for 2x L2/GDDR7!)
// ---------------------------------------------------------------------------
struct WorldSources {
    u32 reefs[128], storms[24];
    float sunlight, tidal_scale, precursor;
    u32 winter, heat, cold;
};

struct WorldBuffers {
    WorldSources *sources;
    u32 *source_masks;     // Four reef bitmasks and one storm bitmask per 16x16 tile
    float *terrain;
    u8 *material;
    u32 *wt;               // Packed 2x fp16 hydrodynamics & temp: [water, temp] (lanes 0..1)
    u32 *wt_next;          // Packed 2x fp16 next tick [water, temp]
    u32 *flow_next;
    u32 *flow;             // Packed 2x fp16 fluid velocity: [vx, vy] (bits 0..15, 16..31)
    u64 *chem;             // Packed 4x fp16 closed-mass chemistry: [chem_a, chem_b, chem_c, chem_d]
    u64 *chem_next;        // Packed 4x fp16 next tick chemistry
    u64 *acoust;           // Packed 4x fp16 2D wavefields: [p, v0, v1, v2] (lanes 0..3)
    u64 *acoust_prev;      // Read the previous center sample, then overwrite it with the next wave
    u16 *light;            // fp16 optical irradiance field
    u32 *cell_occ;
    u32 *cell_occ_next;
    u16 *tile_occ_id_next;
    u16 *tile_obj_id_next;
    u16 *tile_occ_id;      // Creature ID + 1 (0 = empty, supports up to 65,534 creatures)
    u16 *tile_obj_id;      // WorldObject ID + 1 (0 = empty, supports up to 65,534 objects)
    WorldObject *objects;
    float *object_impulse, *object_impulse_next; // Trap damage applied by the target on its next step
    u32 max_objects;
    u32 w;          // Runtime world width (256, 512, or 1024 — power of two!)
    u32 h;          // Runtime world height (256, 512, or 1024 — power of two!)
    u32 mask_x;     // w - 1
    u32 mask_y;     // h - 1
    u32 shift_y;    // log2(w): 8 for 256, 9 for 512, 10 for 1024
    u32 num_reefs;  // Scaled nomadic reefs (16 @ 256, 48 @ 512+)
    u32 num_vents;  // Scaled geothermal vents (10 @ 256, 28 @ 512+)
    u32 num_storms; // Scaled barometric storms (3 @ 256, 8 @ 512+)
    u32 challenge_tier;
    u32 bloom_season;  // Current ocean season, including the held-out chemistry reversal
    float *vapor;          // Atmospheric water exchanged with the surface
    double *sediment;       // Finite undissolved mineral stock per tile
    u32 *occupied_tiles;   // One entry per creature slot, owned by the first body to reach each tile
    u32 *occupied_tiles_next; // Tile index + 1, or zero for a slot with no tile to clear
};

AX_FN u32 bloom_phase_at(const WorldBuffers &world, u32 x, u32 y) {
    u32 sector = world.challenge_tier >= 2u ? ((x ^ y) >> (world.shift_y - 1u)) : 0u;
    return (world.bloom_season ^ sector) & 1u;
}

struct SimCounters {
    u32 births;
    u32 deaths;
    u32 rescues; // New individuals introduced by the population floor
    u32 total_dug;
    u32 total_built;
    u32 total_synth;
    u32 total_vocal;
    u32 total_bites;
    u32 total_shared;
    u32 total_pods_cracked;   // Strictly pods handled & cracked/cooked by creatures!
    u32 total_stones_made;    // Carryable mineral hammer/anvil stones chipped from coastal ore
    u32 total_tool_cracks;    // Multi-step tool use: pods/megapods cracked using a carried or placed OBJ_STONE!
    u32 total_coop_cracks;    // Cooperative social cracking: 2+ creatures converging on an OBJ_MEGAPOD / OBJ_POD!
    u32 total_shelter_nights; // Nocturnal shelter navigation: resting inside built MAT_POLYMER walls in dark cold night!
    u32 total_prey_caught;    // Shy evasive OBJ_PREY captured
    u32 total_apex_kills;     // Autonomous OBJ_APEX predators slain by STONE weapons or 3+ mobbing allies!
    u32 total_apex_deaths;    // Organisms killed by OBJ_APEX predators (verifies genuine predator selection!)
    u32 total_vocal_resp;     // Passive telemetry: listeners turning >0.22 rad within 12 ticks of hearing v0/v1/v2!
    u32 total_vocal_replies;  // Passive telemetry: listeners answering with their own vocalization within 12 ticks!
    u32 total_vocal_mimics;   // Cultural vocal imitation: listener matching heard formant band (v0/v1/v2) within 12 ticks!
    u32 total_imprint_edits;  // Juvenile critical-period (age < 120) synaptic edits!
    u32 total_echo_hits;      // Real physical v1 echolocation reflections off objects/walls!
    u32 total_duet_coops;     // Reciprocal vocal-duet coordinated mega-pod / apex pack actions!
    u32 total_tempered_tools; // Stage-2 heat/catalyst-tempered composite stone tools forged!
    u32 total_cached_feasts;  // Insulated food preserved & consumed beside built MAT_POLYMER shelters!
    u32 total_composites;     // Multi-part bound composite spears/picks crafted via compositional binding!
    u32 total_traps_sprung;   // Armed mechanical pressure snares sprung on passing prey/apex!
    u32 total_beacons;        // Persistent etched acoustic/optical tribal landmarks placed!
    u32 total_caches;         // Insulated portable/stationary storage caches sealed!
    u32 total_kiln_smelts;    // Tools/pods smelted/cooked inside organism-built thermal kilns!
    u32 total_rewires;
    u32 total_maturations;    // Post-natal juvenile->adult live CA growth events!
    u32 active_count;
    u32 vocal_ctx[3][4];      // Passive 3-Band Shannon MI table: [band 0|1|2][0:food/pod/prey, 1:apex/combat, 2:storm/toxin, 3:open]
    u64 total_spikes;
    u64 total_edits;
    u64 harvested_quanta;   // Gross substrate ATP, accumulated once per feeding organism per tick.
};

// Unified 16x16 Body+Brain Developmental Snapshots (Zygote -> Embryo -> Juvenile -> Adult!)
struct DevSnapshots {
    u8 step0[TISSUE_CELLS]; // Single fertilized zygote stem cell
    u8 step3[TISSUE_CELLS]; // Early gastrulation / morphogen symmetry breaking
    u8 step6[TISSUE_CELLS]; // Organogenesis + neurogenesis
    u8 step9[TISSUE_CELLS]; // Mature unified body+nervous system (Layer 0 surface!)
};

// Packed Cellular Tissue State Accessors (8 Bytes / Unified Cell!)
AX_FN u64 pack_tissue(u8 kind, u8 gstate, u8 budget_tau, u16 tag, i8 m0, i8 m1, i8 m2, i8 m3) {
    u32 lo = u32(kind & 0xfu) | (u32(gstate & 0xfu) << 4) | (u32(budget_tau) << 8) | (u32(tag) << 16);
    u32 hi = (u32(u8(m0))) | (u32(u8(m1)) << 8) | (u32(u8(m2)) << 16) | (u32(u8(m3)) << 24);
    return u64(lo) | (u64(hi) << 32);
}
AX_FN u8 tis_kind(u64 t) { return u8(t & 0xfu); }
AX_FN u8 tis_state(u64 t) { return u8((t >> 4) & 0xfu); }
AX_FN u8 tis_budget(u64 t) { return u8((t >> 8) & 0xffu); }
AX_FN u16 tis_tag(u64 t) { return u16((t >> 16) & 0xffffu); }
AX_FN i32 tis_m(u64 t, u32 c) { return i32(i8((t >> (32u + c * 8u)) & 0xffu)); }

// Six source bits address all 64 tissue layers. The other two bits summarize
// short-term plasticity and eligibility for this stripe of synapses.
inline constexpr u32 STRIPE_SOURCE_MASK = 0x3fu;
static_assert(MAX_LAYERS_PER_CREATURE == STRIPE_SOURCE_MASK + 1u);
AX_FN u32 stripe_source(u32 metadata) { return metadata & STRIPE_SOURCE_MASK; }

// Packed layer_n_act u16: bits 0..9 = active excitable count (0..256),
// bits 14..15 = exact min brain tier (0: <=32 warp, 1: <=64, 2: <=128, 3: dense)
AX_FN u32 layer_nact_cnt(u16 v) { return u32(v & 0x3ffu); }
AX_FN u32 layer_nact_tier(u16 v) { return u32(v >> 14); }
AX_FN u16 pack_layer_nact(u32 n_act, u32 tier) { return u16((n_act & 0x3ffu) | ((tier & 3u) << 14)); }

// 32-Cell Warp-Tiled SynQuad index inside a 16 KiB SynSlab (1024 SynQuads):
// - Every warp's 32 cells load quad g from ONE 100% coalesced 512 B block (4 contiguous 128 B cache lines!)
// - Sparse layers (n_act <= 32) touch ONLY the first 512 B..2 KiB of the slab -> stays L2-resident!
AX_FN u32 syn_quad_idx(u32 cell_c, u32 g) {
    return ((cell_c & ~31u) << 2) | (g << 5) | (cell_c & 31u);
}
AX_FN u32 meta_get_st(u32 m0, u32 m1, u32 m2, u32 st) {
    u32 w = (st < 4u) ? m0 : (st < 8u ? m1 : m2);
    return (w >> ((st & 3u) << 3)) & 0xffu;
}
AX_FN void meta_set_st(u32 &m0, u32 &m1, u32 &m2, u32 st, u32 val) {
    u32 sh = (st & 3u) << 3;
    u32 mask = ~(0xffu << sh);
    u32 ins = (val & 0xffu) << sh;
    if (st < 4u) m0 = (m0 & mask) | ins;
    else if (st < 8u) m1 = (m1 & mask) | ins;
    else m2 = (m2 & mask) | ins;
}

// Packed Synapse Bitfield Accessors (4 Bytes / Multi-Compartment Delayed Plastic Synapse!)
AX_FN u32 pack_synapse(u32 pre, i32 weight, i32 elig, u32 delay, u32 comp, u32 rule_id, u32 stp) {
    i32 w = bound(weight, -127, 127);
    u32 wu = u32(i8(w)) & 0xffu;
    u32 eu = u32(bound(elig, -63, 63) + 64) & 0x7fu;
    return (pre & 0xffu) | (wu << 8) | (eu << 16) | ((delay & 7u) << 23) | ((comp & 1u) << 26) |
           ((rule_id & 3u) << 27) | ((stp & 7u) << 29);
}
AX_FN u32 syn_pre(u32 s) { return s & 0xffu; }
AX_FN i32 syn_weight(u32 s) { return i32(i8((s >> 8) & 0xffu)); }
AX_FN i32 syn_elig(u32 s) { return i32((s >> 16) & 0x7fu) - 64; }
AX_FN u32 syn_delay(u32 s) { return (s >> 23) & 7u; }
AX_FN u32 syn_comp(u32 s) { return (s >> 26) & 1u; }
AX_FN u32 syn_rule(u32 s) { return (s >> 27) & 3u; }
AX_FN u32 syn_stp(u32 s) { return (s >> 29) & 7u; }

// Packed Multi-Compartment Neuron State (8 Bytes / Excitable Cell — ZERO Overhead Multi-Nucleus Specialization!)
// ua byte: bits 0..6 = spike-frequency adaptation (0..127), bit 7 = fast_plast (Hippocampal 2x one-shot STDP nucleus!)
// meta byte: bits 0..3 = TissueKind (0..12), bits 4..5 = refrac (0..3), bit 6 = apical plateau, bit 7 = slow NMDA tau (Prefrontal WM!)
AX_FN u64 pack_neuron(i32 vs, i32 va, u32 ua, u32 ring, u32 ema, u32 tk, u32 refrac, u32 plat,
                      u32 slow_tau = 0u, u32 fast_plast = 0u) {
    u64 lo = u64(u16(i16(bound(vs, -32000, 32000)))) |
             (u64(u16(i16(bound(va, -32000, 32000)))) << 16);
    u32 ua_pk = (ua > 127u ? 127u : ua) | ((fast_plast & 1u) << 7);
    u32 meta = (tk & 0xfu) | ((refrac & 3u) << 4) | ((plat & 1u) << 6) | ((slow_tau & 1u) << 7);
    u64 hi = u64(ua_pk & 0xffu) | (u64(ring & 0xffu) << 8) | (u64(ema & 0xffu) << 16) | (u64(meta & 0xffu) << 24);
    return lo | (hi << 32);
}
AX_FN i32 neu_vs(u64 n) { return i32(i16(n & 0xffffu)); }
AX_FN i32 neu_va(u64 n) { return i32(i16((n >> 16) & 0xffffu)); }
AX_FN u32 neu_ua(u64 n) { return u32((n >> 32) & 0x7fu); }
AX_FN u32 neu_fastp(u64 n) { return u32((n >> 39) & 1u); }
AX_FN u32 neu_ring(u64 n) { return u32((n >> 40) & 0xffu); }
AX_FN u32 neu_ema(u64 n) { return u32((n >> 48) & 0xffu); }
AX_FN u32 neu_tk(u64 n) { return u32((n >> 56) & 0xfu); }
AX_FN u32 neu_refrac(u64 n) { return u32((n >> 60) & 3u); }
AX_FN u32 neu_plat(u64 n) { return u32((n >> 62) & 1u); }
AX_FN u32 neu_slow(u64 n) { return u32((n >> 63) & 1u); }

#if !defined(__CUDA__)
int command(int argc, char **argv);
#endif

} // namespace axion::genesis
