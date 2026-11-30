#include "axion/genesis_view.hpp"
#include "life_runtime.hpp"

#include <algorithm>
#include <array>
#include <bit>
#include <charconv>
#include <string_view>
#include <cmath>
#include <iostream>
#include <memory>
#include <stdexcept>
#include <vector>

using namespace axion::genesis;
using namespace axion::life::runtime;

namespace {

void require(bool condition, const char *failure) {
    if (!condition) throw std::runtime_error(failure);
}

double half_value(u16 h) {
    unsigned exponent = (h >> 10) & 31u;
    require(!(h & 0x8000u) && exponent != 31u, "negative or nonfinite chemical stock");
    return std::ldexp(double((h & 1023u) + (exponent ? 1024 : 0)), exponent ? int(exponent) - 25 : -24);
}

void check_allocation_fallback(Session &s) {
    size_t bytes = s.d.compression_granularity ? s.d.compression_granularity : 4096u;
    auto access = s.d.set_access;
    s.d.set_access = [](DevicePtr, size_t, const MemoryAccess *, size_t) -> Result { return 801; };
    Temporary buffer(s.d, bytes, true);
    s.d.set_access = access;
    require(buffer.mapped_bytes == 0u, "driver declined access but the buffer retained its virtual mapping");
    u32 expected = 0x5a127ecbu, actual = 0u;
    s.d.check(s.d.upload(buffer.ptr, &expected, sizeof(expected)), "write fallback allocation");
    s.d.check(s.d.download(&actual, buffer.ptr, sizeof(actual)), "read fallback allocation");
    require(expected == actual, "fallback buffer lost its contents");
}

template<class Step>
void fingerprint(Session &s, WorldBuffers &w, u32 seed, Step step) {
    size_t cells = size_t(w.w) * w.h;
    std::vector<u64> wave(cells);
    std::vector<u8> material(cells);
    s.d.check(s.d.download(material.data(), DevicePtr(w.material), cells), "initial materials");
    u32 rng = seed + 1;
    for (size_t i = 0; i < cells; ++i) {
        rng = rng * 1664525u + 1013904223u;
        if ((rng >> 28) == 0u) wave[i] = 0xb3802c003180b000ull ^ (u64(rng & 0x1ffu) << 32);
        if ((rng >> 27) == 1u) material[i] = MAT_POLYMER;
    }
    s.d.check(s.d.upload(DevicePtr(w.material), material.data(), cells), "weathering fixture");
    s.d.check(s.d.upload(DevicePtr(w.acoust), wave.data(), cells * sizeof(u64)), "initial spectrum");
    std::rotate(wave.begin(), wave.begin() + w.w + 1u, wave.end());
    s.d.check(s.d.upload(DevicePtr(w.acoust_prev), wave.data(), cells * sizeof(u64)), "preceding spectrum");
    auto hash = [&](const auto *field) {
        std::vector<u8> bytes(cells * sizeof(*field));
        s.d.check(s.d.download(bytes.data(), DevicePtr(field), bytes.size()), "read fingerprint");
        u64 value = 14695981039346656037ull;
        for (u8 byte : bytes) value = (value ^ byte) * 1099511628211ull;
        return value;
    };
    u32 tick = 0;
    for (u32 end : {1u, 17u, 72u, 192u}) {
        while (tick < end) step(tick++);
        std::cout << "state " << end << std::hex;
        for (u64 value : {hash(w.wt), hash(w.flow), hash(w.chem), hash(w.acoust), hash(w.acoust_prev),
                          hash(w.light), hash(w.terrain), hash(w.material), hash(w.sediment), hash(w.vapor)})
            std::cout << ' ' << value;
        std::cout << std::dec << '\n';
    }
}

void check(Session &s, u32 side, u32 tier, u32 seed, bool print_hashes) {
    u32 n = side * side;
    if (!print_hashes) check_allocation_fallback(s);
    Function init{}, sources{}, fields{}, objects{}, stimulus{};
    s.bind(init, "genesis_world_init");
    s.bind(sources, "genesis_world_sources");
    s.bind(fields, "genesis_world_step");
    s.bind(objects, "genesis_objects_step");
    s.bind(stimulus, "genesis_write_lane");

    Result (*count_functions)(unsigned *, Module);
    Result (*enumerate_functions)(Function *, unsigned, Module);
    s.d.load(count_functions, "cuModuleGetFunctionCount");
    s.d.load(enumerate_functions, "cuModuleEnumerateFunctions");
    unsigned count = 0;
    auto module = s.modules[int(Image::genesis)];
    s.d.check(count_functions(&count, module), "count kernels");
    std::vector<Function> kernels(count);
    s.d.check(enumerate_functions(kernels.data(), count, module), "enumerate kernels");
    for (auto kernel : kernels) {
        int local_bytes = -1;
        s.d.check(s.d.func_attr(&local_bytes, 3, kernel), "kernel local memory");
        if (local_bytes != 0) {
            Result (*function_name)(const char **, Function);
            s.d.load(function_name, "cuFuncGetName");
            const char *name = nullptr;
            s.d.check(function_name(&name, kernel), "kernel name");
            throw std::runtime_error(std::string(name) + " uses " + std::to_string(local_bytes) + " B of local memory");
        }
    }
    for (u32 layer = 0; layer < MAX_LAYERS_PER_CREATURE; ++layer)
        for (u32 flags : {0u, 0x40u, 0x80u, 0xc0u})
            require(stripe_source(layer | flags) == layer, "stripe metadata changes its source layer");

    WorldBuffers w{};
    w.w = w.h = side;
    w.mask_x = w.mask_y = side - 1u;
    w.shift_y = std::countr_zero(side);
    w.num_reefs = side == 1024u ? 128u : side == 512u ? 64u : 16u;
    w.num_vents = side == 1024u ? 56u : side == 512u ? 28u : 10u;
    w.num_storms = side == 1024u ? 20u : side == 512u ? 8u : 3u;
    w.max_objects = 1;
    std::vector<std::unique_ptr<Temporary>> storage;
    auto allocate = [&]<typename T>(T *&field, size_t elements = 0) {
        if (!elements) elements = n;
        auto buffer = std::make_unique<Temporary>(s.d, elements * sizeof(T));
        field = reinterpret_cast<T *>(buffer->ptr);
        storage.push_back(std::move(buffer));
    };
    allocate(w.source_masks, (n / 256u) * 5u); allocate(w.sources, 1); allocate(w.objects, 2); allocate(w.object_impulse, 2); allocate(w.object_impulse_next, 2);
    s.d.check(s.d.zero(DevicePtr(w.object_impulse), 0, 2 * sizeof(float)), "clear impact");
    allocate(w.terrain); allocate(w.material); allocate(w.wt); allocate(w.wt_next);
    allocate(w.flow); allocate(w.flow_next); allocate(w.chem); allocate(w.chem_next);
    allocate(w.acoust_prev); allocate(w.acoust); allocate(w.light);
    allocate(w.occupied_tiles, 2); allocate(w.occupied_tiles_next, 2);
    s.d.check(s.d.zero(DevicePtr(w.occupied_tiles), 0, 2 * sizeof(u32)), "clear occupied tile list");
    s.d.check(s.d.zero(DevicePtr(w.occupied_tiles_next), 0, 2 * sizeof(u32)), "clear next occupied tile list");
    allocate(w.cell_occ); allocate(w.tile_occ_id); allocate(w.tile_obj_id);
    allocate(w.cell_occ_next); allocate(w.tile_occ_id_next); allocate(w.tile_obj_id_next); allocate(w.sediment); allocate(w.vapor);
    u32 shift = seed & 1u;
    void *init_args[]{&w, &seed, &shift};
    s.d.check(s.d.launch(init, side / 16, side / 16, 1, 16, 16, 1, 0, nullptr, init_args, nullptr), "world init");
    w.challenge_tier = tier;
    auto step_fields = [&](u32 tick) {
        w.bloom_season = ((tick / (tier >= 2u ? 85u : 160u)) ^ shift) & 1u;
        void *source_args[]{&w, &tick, &shift, &seed};
        s.d.check(s.d.launch(sources, (n / 256u + 127u) / 128u, 1, 1, 128, 1, 1, 0, nullptr, source_args, nullptr), "weather");
        void *field_args[]{&w, &tick};
        s.d.check(s.d.launch(fields, side / OCEAN_TILE_W, side / OCEAN_TILE_H, 1, OCEAN_TILE_W, OCEAN_TILE_H, 1, 0, nullptr, field_args, nullptr), "ocean step");
        std::swap(w.chem, w.chem_next); std::swap(w.wt, w.wt_next); std::swap(w.flow, w.flow_next);
        std::swap(w.acoust_prev, w.acoust);
    };
    if (print_hashes) { fingerprint(s, w, seed, step_fields); return; }
    std::vector<u64> chem(n);
    std::vector<double> bed(n);
    std::vector<float> vapor(n);
    auto mineral_mass = [&]() {
        s.d.check(s.d.download(chem.data(), DevicePtr(w.chem), n * sizeof(u64)), "chemical stocks");
        s.d.check(s.d.download(bed.data(), DevicePtr(w.sediment), n * sizeof(double)), "sediment stocks");
        double total = 0;
        for (size_t i = 0; i < n; ++i) {
            require(std::isfinite(bed[i]) && bed[i] >= 0.0f, "invalid mineral bed");
            total += bed[i];
            for (u32 lane = 0; lane < 4; ++lane) total += half_value(u16(chem[i] >> (16u * lane)));
        }
        return total;
    };
    auto water_mass = [&]() {
        std::vector<u32> water(n);
        s.d.check(s.d.download(water.data(), DevicePtr(w.wt), n * sizeof(u32)), "water");
        s.d.check(s.d.download(vapor.data(), DevicePtr(w.vapor), n * sizeof(float)), "vapor");
        double total = 0;
        for (size_t i = 0; i < n; ++i) {
            require(std::isfinite(vapor[i]) && vapor[i] >= 0.0f, "invalid vapor stock");
            total += half_value(u16(water[i])) + vapor[i];
        }
        return total;
    };
    double initial_water = water_mass();
    double start = mineral_mass();
    u32 occupants = 3u;
    s.d.check(s.d.upload(DevicePtr(w.cell_occ + 17), &occupants, sizeof(occupants)), "seed occupied tile");
    for (u32 tick = 0; tick < 192u; ++tick) step_fields(tick);
    double water_drift = (water_mass() - initial_water) / initial_water;
    require(std::abs(water_drift) < 2e-6, "liquid plus atmospheric water changed");
    double end = mineral_mass();
    require(std::abs(end - start) < 2e-8 * start, "ocean chemistry changed total mineral mass");
    s.d.check(s.d.download(&occupants, DevicePtr(w.cell_occ + 17), sizeof(occupants)), "published occupancy");
    require(occupants == 3u, "ocean erased occupancy before wildlife could sense it");
    s.d.check(s.d.download(&occupants, DevicePtr(w.cell_occ_next + 17), sizeof(occupants)), "next occupancy");
    require(occupants == 0u, "previous occupants persisted in the write buffer");

    WorldObject fuel{};
    fuel.kind = OBJ_FUEL; fuel.carrier_id = INVALID_OBJ; fuel.x = fuel.y = 10.5f;
    fuel.age = 2001; fuel.energy = FOOD_ATP_PER_UNIT; fuel.solid_material = 0.375f;
    s.d.check(s.d.upload(DevicePtr(w.objects), &fuel, sizeof(fuel)), "seed food");
    DevicePtr none = 0;
    u32 population = 0, tick = 193;
    void *object_args[]{&w, &none, &none, &population, &tick, &seed, &shift};
    s.d.check(s.d.launch(objects, 1, 1, 1, 128, 1, 1, 0, nullptr, object_args, nullptr), "food decay");
    s.d.check(s.d.download(&fuel, DevicePtr(w.objects), sizeof(fuel)), "read food");
    require(fuel.kind == OBJ_NONE && fuel.solid_material == 0.0f && std::abs(mineral_mass() - end - 1.375) < 2e-6,
            "decay lost organic or bound mineral stock");

    const u32 tile = 10u * side + 10u;
    auto read_wave = [&]() {
        u64 wave{};
        s.d.check(s.d.download(&wave, DevicePtr(w.acoust + tile), sizeof(wave)), "read spectrum");
        return wave;
    };
    s.d.check(s.d.zero(DevicePtr(w.flow), 0, n * sizeof(u32)), "still water");
    s.d.check(s.d.zero(DevicePtr(w.acoust), 0, n * sizeof(u64)), "still wavefield");
    WorldObject resonator{};
    resonator.kind = OBJ_BEACON; resonator.carrier_id = INVALID_OBJ;
    resonator.x = resonator.y = 10.5f;
    resonator.trigger_mode = 1u; resonator.signal_band = 2u; resonator.integrity = 1.0f;
    tick = 200u;
    s.d.check(s.d.upload(DevicePtr(w.objects), &resonator, sizeof(resonator)), "stationary resonator");
    s.d.check(s.d.launch(objects, 1, 1, 1, 128, 1, 1, 0, nullptr, object_args, nullptr), "resting resonance");
    require(read_wave() == 0u, "a stationary resonator emitted sound in still water");
    resonator.vx = 0.5f;
    s.d.check(s.d.upload(DevicePtr(w.objects), &resonator, sizeof(resonator)), "moving resonator");
    s.d.check(s.d.launch(objects, 1, 1, 1, 128, 1, 1, 0, nullptr, object_args, nullptr), "driven resonance");
    u64 response = read_wave();
    require((response >> 48) != 0u && (response & 0x0000ffffffffffffull) == 0u, "incorrect resonator spectrum");

    Function body{};
    s.bind(body, "genesis_body_ecology");
    Temporary genome(s.d, 2 * sizeof(GenesisDNA)), phenotype(s.d, 2 * sizeof(BodyPhenotype)), animal(s.d, 2 * sizeof(CreatureState));
    s.d.check(s.d.zero(genome.ptr, 0, 2 * sizeof(GenesisDNA)), "test genome");
    TissuePool pool{};
    allocate(pool.release, 10);
    s.d.check(s.d.zero(DevicePtr(pool.release), 0, 10 * sizeof(float)), "reset neural release");
    BodyPhenotype glands{};
    glands.gland_power = 1.0f;
    glands.total_cells = 1u;
    s.d.check(s.d.upload(phenotype.ptr, &glands, sizeof(glands)), "enable acoustic effectors");
    CreatureState singer{};
    singer.alive = 1; singer.hp = 100.0f; singer.atp = 20.0f; singer.body_temp = 0.5f;
    singer.carried_obj = INVALID_OBJ; singer.x = singer.y = 10.5f;
    singer.mot_vocal0 = 0.25f; singer.mot_vocal1 = 0.50f; singer.mot_vocal2 = 0.75f;
    singer.last_vocal_tick = tick - 1u;
    population = 1; w.max_objects = 0;
    AblationFlags abl{};
    Temporary harvest_counter(s.d, sizeof(SimCounters));
    s.d.check(s.d.zero(harvest_counter.ptr, 0, sizeof(SimCounters)), "reset gross ATP");
    auto run_body = [&](const CreatureState &initial) {
        s.d.check(s.d.zero(DevicePtr(w.acoust), 0, n * sizeof(u64)), "clear vocal spectrum");
        s.d.check(s.d.upload(animal.ptr, &initial, sizeof(initial)), "seed acoustic effector drive");
        void *args[]{&genome.ptr, &phenotype.ptr, &animal.ptr, &none, &w, &pool, &harvest_counter.ptr, &population, &tick, &seed, &abl};
        s.d.check(s.d.launch(body, 1, 1, 1, 32, 1, 1, 0, nullptr, args, nullptr), "body emission");
        CreatureState after{};
        s.d.check(s.d.download(&after, animal.ptr, sizeof(after)), "emission cost");
        return after.atp;
    };
    float sounding = run_body(singer);
    u64 spectrum = read_wave();
    double low = half_value(u16(spectrum >> 16)), mid = half_value(u16(spectrum >> 32)), high = half_value(u16(spectrum >> 48));
    require(low > 0.0 && std::abs(mid - 2.0 * low) < 0.002 && std::abs(high - 3.0 * low) < 0.002,
            "simultaneous band drives failed after an emission on the preceding tick");
    singer.mot_vocal0 = singer.mot_vocal1 = singer.mot_vocal2 = 0.0f;
    float silent = run_body(singer);
    require(read_wave() == 0u && std::abs(silent - sounding - 0.048f * 1.5f) < 0.001f, "incorrect vocal energy cost");

    CreatureState grazer = singer;
    grazer.carry_b = 0.006f;
    run_body(grazer);
    SimCounters counted{};
    s.d.check(s.d.download(&counted, harvest_counter.ptr, sizeof(counted)), "fractional harvest");
    double micro_gain = 0.08 * grazer.carry_b * FOOD_ATP_PER_UNIT;
    require(std::abs(double(counted.harvested_quanta) / HARVEST_QUANTA_PER_ATP - micro_gain) <= 0.51 / HARVEST_QUANTA_PER_ATP,
            "sub-cent ATP harvest was rounded away");

    // A carried meal has slightly more than one bite. A later ground feeder gets its remainder.
    w.max_objects = 1u;
    fuel = {};
    fuel.kind = OBJ_FUEL; fuel.carrier_id = 0u;
    fuel.x = fuel.y = 10.5f; fuel.energy = 10.25f; fuel.solid_material = 0.125f;
    s.d.check(s.d.upload(DevicePtr(w.objects), &fuel, sizeof(fuel)), "carried meal");
    s.d.check(s.d.zero(DevicePtr(w.chem + tile), 0, sizeof(u64)), "isolate object food");
    double before_meal = mineral_mass();
    CreatureState feeder = singer;
    feeder.carried_obj = 0u; feeder.mot_eat = 1.0f;
    run_body(feeder);
    s.d.check(s.d.download(&fuel, DevicePtr(w.objects), sizeof(fuel)), "uneaten fraction");
    require(fuel.kind == OBJ_FUEL && fuel.carrier_id != 0u && fuel.carrier_id != INVALID_OBJ && fuel.energy == 0.25f && fuel.solid_material == 0.125f,
            "a partial carried meal discarded food or binder");
    u16 stale = 1u;
    s.d.check(s.d.upload(DevicePtr(w.tile_obj_id + tile), &stale, sizeof(stale)), "stale object reference");
    feeder.carried_obj = INVALID_OBJ;
    run_body(feeder);
    s.d.check(s.d.download(&fuel, DevicePtr(w.objects), sizeof(fuel)), "deferred meal");
    require(fuel.energy == 0.25f, "a stale tile served a meal before its new position was published");
    s.d.check(s.d.zero(DevicePtr(w.tile_obj_id_next + tile), 0, sizeof(u16)), "clear retired tile");
    s.d.check(s.d.launch(objects, 1, 1, 1, 128, 1, 1, 0, nullptr, object_args, nullptr), "publish dropped meal");
    u16 food_id{};
    s.d.check(s.d.download(&food_id, DevicePtr(w.tile_obj_id_next + tile), sizeof(food_id)), "dropped object map");
    require(food_id == 1u, "dropped meal was not published in the next object phase");
    std::swap(w.tile_obj_id, w.tile_obj_id_next);
    run_body(feeder);
    s.d.check(s.d.download(&fuel, DevicePtr(w.objects), sizeof(fuel)), "exhausted meal");
    require(fuel.kind == OBJ_NONE && fuel.solid_material == 0.0f && fuel.energy == 0.0f &&
            std::abs(mineral_mass() - before_meal - 10.25 / FOOD_ATP_PER_UNIT - 0.125) < 2e-6,
            "finishing a meal lost dry material");
    w.max_objects = 0u;
    double before_death = mineral_mass();
    CreatureState dying = singer;
    dying.hp = 0.0f; dying.carry_a = 0.125f; dying.carry_b = 0.25f; dying.carry_c = 0.0625f;
    run_body(dying);
    CreatureState dead{};
    s.d.check(s.d.download(&dead, animal.ptr, sizeof(dead)), "dead organism");
    require(dead.alive == 0u && std::abs(mineral_mass() - before_death - (0.4375 + CELL_MATERIAL)) < 2e-6,
            "death failed to recycle funded tissue and carried stocks");

    u32 stride = 4, plane_cells = n;
    auto lane_address = DevicePtr(w.chem) + sizeof(u16);
    float value = 1.0f;
    auto before = chem;
    void *lane_args[]{&lane_address, &stride, &plane_cells, &none, &value};
    s.d.check(s.d.launch(stimulus, n / 256, 1, 1, 256, 1, 1, 0, nullptr, lane_args, nullptr), "stimulus");
    s.d.check(s.d.download(chem.data(), DevicePtr(w.chem), n * sizeof(u64)), "read stimulus");
    for (size_t i = 0; i < n; ++i)
        require(chem[i] == ((before[i] & ~0xffff0000ull) | 0x3c000000ull), "stimulus damaged another lane");
    // Two bodies share one tile. Only its publisher records cleanup work.
    Function contacts{};
    s.bind(contacts, "genesis_contacts");
    population = 2;
    void *contact_args[]{&phenotype.ptr, &animal.ptr, &w, &none, &population};
    void *body_args[]{&genome.ptr, &phenotype.ptr, &animal.ptr, &none, &w, &pool, &none, &population, &tick, &seed, &abl};
    auto contact_phase = [&] {
        s.d.check(s.d.launch(contacts, 1, 1, 1, 32, 1, 1, 0, nullptr, contact_args, nullptr), "clear and settle occupied tiles");
    };
    s.d.check(s.d.zero(animal.ptr, 0, 2 * sizeof(CreatureState)), "clear actors");
    contact_phase();
    std::array<BodyPhenotype,2> pair_bodies{glands, glands};
    singer.x = singer.y = 0.5f;
    std::array<CreatureState,2> pair{singer, singer};
    s.d.check(s.d.upload(phenotype.ptr, pair_bodies.data(), sizeof(pair_bodies)), "pair phenotypes");
    s.d.check(s.d.upload(animal.ptr, pair.data(), sizeof(pair)), "pair on tile zero");
    s.d.check(s.d.launch(body, 1, 1, 1, 32, 1, 1, 0, nullptr, body_args, nullptr), "publish co-located bodies");
    std::array<u32,2> touched{};
    u16 owner{};
    s.d.check(s.d.download(touched.data(), DevicePtr(w.occupied_tiles_next), sizeof(touched)), "tile owners");
    s.d.check(s.d.download(&occupants, DevicePtr(w.cell_occ_next), sizeof(occupants)), "crowd");
    s.d.check(s.d.download(&owner, DevicePtr(w.tile_occ_id_next), sizeof(owner)), "representative");
    require(occupants == 2u && owner >= 1u && owner <= 2u && touched[owner - 1] == 1u && touched[2 - owner] == 0u,
            "co-located bodies claimed multiple cleanup entries");
    s.d.check(s.d.zero(animal.ptr, 0, sizeof(pair)), "remove both creatures");
    contact_phase();
    s.d.check(s.d.download(&occupants, DevicePtr(w.cell_occ_next), sizeof(occupants)), "vacated count");
    s.d.check(s.d.download(&owner, DevicePtr(w.tile_occ_id_next), sizeof(owner)), "vacated representative");
    require(occupants == 0u && owner == 0u, "dead creatures left a stale occupancy entry");

    // A nonzero previous sample drives the next wave and crosses the periodic x boundary.
    u32 edge = 10u * side, across = edge + side - 1u;
    u64 impulse = u64(0x3c00) << 16;
    u32 water_and_heat = 0x38003c00u;
    s.d.check(s.d.zero(DevicePtr(w.acoust), 0, n * sizeof(u64)), "clear wave");
    s.d.check(s.d.zero(DevicePtr(w.acoust_prev), 0, n * sizeof(u64)), "clear preceding wave");
    s.d.check(s.d.zero(DevicePtr(w.terrain), 0, n * sizeof(float)), "flat wave basin");
    s.d.check(s.d.zero(DevicePtr(w.material), MAT_LOAM, n), "open wave basin");
    s.d.check(s.d.upload(DevicePtr(w.wt + edge), &water_and_heat, sizeof(water_and_heat)), "deep water emitter");
    s.d.check(s.d.upload(DevicePtr(w.acoust_prev + edge), &impulse, sizeof(impulse)), "previous spectral impulse");
    auto band_one = [&](u32 position) {
        u64 wave{};
        s.d.check(s.d.download(&wave, DevicePtr(w.acoust + position), sizeof(wave)), "read wavefront");
        u16 h = u16(wave >> 16);
        return ((h & 0x8000u) ? -1.0 : 1.0) * half_value(h & 0x7fffu);
    };
    step_fields(201u);
    double origin = band_one(edge);
    require(std::abs(origin + 0.980) < 0.001 && band_one(across) == 0.0, "wave history advanced in the wrong order");
    step_fields(202u);
    require(std::abs(band_one(across) - 0.44 * origin) < 0.001, "wave history was overwritten before its neighbor read it");

    // The production growth kernel in a one-layer chamber. Only supplied mineral
    // and ATP are available. The last case destroys its one paid cell by apoptosis.
    Function grow{};
    s.bind(grow, "genesis_dev_grow");
    TissuePool chamber{};
    chamber.max_layers = 1u;
    allocate(chamber.tissue, TISSUE_CELLS); allocate(chamber.neurons, TISSUE_CELLS);
    allocate(chamber.spike_ring, TISSUE_CELLS); allocate(chamber.spike_ring_next, TISSUE_CELLS);
    allocate(chamber.cell_stripe_meta, TISSUE_CELLS); allocate(chamber.layer_pos_to_c, TISSUE_CELLS);
    allocate(chamber.layer_act_pos, TISSUE_CELLS); allocate(chamber.layer_syn_slabs, MAX_STRIPES_PER_LAYER);
    allocate(chamber.layer_n_act, 1); allocate(chamber.layer_active, 1); allocate(chamber.layer_active_next, 1);
    Temporary jobs(s.d, sizeof(u32)), wires(s.d, sizeof(u32)), cursor(s.d, 5 * sizeof(u32));
    u32 job = 1u;
    s.d.check(s.d.upload(jobs.ptr, &job, sizeof(job)), "embryo queued at slot 0");
    void *grow_args[]{&genome.ptr, &phenotype.ptr, &animal.ptr, &chamber, &jobs.ptr, &wires.ptr, &cursor.ptr, &seed, &w};
    GenesisDNA growth{};
    growth.max_layers_gene = 1; growth.num_rules = 1; growth.birth_steps = 8; growth.bio_params[7] = -1;
    auto &rule = growth.rules[0];
    rule.match_state = 16; rule.chem_min[0] = rule.chem_min[1] = -127;
    rule.chem_max[0] = rule.chem_max[1] = 127; rule.dir_mask = 15; rule.param0 = 7;
    struct Supply { u32 inherited_cells; u16 dissolved_half; u32 energy_cells, expected_cells, divisions; bool apoptosis; };
    for (Supply supply : {Supply{0, 0, 10, 0, 0, false}, {4, 0, 2, 2, 2, false}, {3, 0x2000, 8, 5, 5, false},
                          {0, 0x2c00, 0, 0, 0, false}, {0, 0x2400, 10, 0, 1, true}}) {
        rule.opcode = supply.apoptosis ? OP_APOPTOSIS : OP_MITOSIS;
        CreatureState embryo{};
        embryo.x = embryo.y = 10.5f; embryo.num_layers = 1; embryo.alive = 1;
        embryo.carry_a = float(supply.inherited_cells) * CELL_MATERIAL;
        embryo.atp = float(supply.energy_cells) * CELL_ASSEMBLY_ATP;
        u64 mineral = supply.dissolved_half;
        s.d.check(s.d.upload(DevicePtr(w.chem + tile), &mineral, sizeof(mineral)), "chamber substrate");
        s.d.check(s.d.zero(DevicePtr(w.sediment + tile), 0, sizeof(double)), "chamber sediment");
        s.d.check(s.d.upload(animal.ptr, &embryo, sizeof(embryo)), "chamber embryo");
        s.d.check(s.d.upload(genome.ptr, &growth, sizeof(growth)), "chamber genome");
        const u32 schedule[5]{1u};
        s.d.check(s.d.upload(cursor.ptr, schedule, sizeof(schedule)), "reset development cursor");
        s.d.check(s.d.launch(grow, 1, 1, 1, TISSUE_CELLS, 1, 1, 0, nullptr, grow_args, nullptr), "funded development");
        BodyPhenotype tissue{};
        double sediment{};
        s.d.check(s.d.download(&tissue, phenotype.ptr, sizeof(tissue)), "chamber tissue");
        s.d.check(s.d.download(&embryo, animal.ptr, sizeof(embryo)), "chamber reserves");
        s.d.check(s.d.download(&mineral, DevicePtr(w.chem + tile), sizeof(mineral)), "remaining chamber substrate");
        s.d.check(s.d.download(&sediment, DevicePtr(w.sediment + tile), sizeof(sediment)), "remaining chamber sediment");
        u32 living = std::count_if(std::begin(tissue.surface), std::end(tissue.surface), [](u8 kind){ return kind != TK_EMPTY; });
        require(living == supply.expected_cells && embryo.atp == (supply.energy_cells - supply.divisions) * CELL_ASSEMBLY_ATP,
                "division exceeded material or ATP, or apoptosis refunded assembly energy");
        require(double(living) * CELL_MATERIAL + embryo.carry_a + half_value(u16(mineral)) + sediment ==
                supply.inherited_cells * CELL_MATERIAL + half_value(supply.dissolved_half), "chamber lost material");
    }

    // An assay may switch a populated ocean to a calm chamber and back, or skip ticks.
    // Every active location must have exactly its bit in each intersecting 16x16 bin.
    auto check_source_masks = [&](u32 reefs, u32 weather, u32 at_tick) {
        w.num_reefs = reefs; w.challenge_tier = weather;
        step_fields(at_tick);
        WorldSources positions{};
        s.d.check(s.d.download(&positions, DevicePtr(w.sources), sizeof(positions)), "source locations");
        u32 tiles = side >> 4;
        std::vector<u32> expected(size_t(tiles) * tiles * 5u), actual(expected.size());
        auto mark = [&](u32 packed, i32 radius, u32 word, u32 bit) {
            if (packed == ~0u) return;
            i32 x = i32(packed & 1023u), y = i32((packed >> 10) & 1023u);
            for (i32 j = (y - radius) >> 4; j <= (y + radius) >> 4; ++j)
                for (i32 i = (x - radius) >> 4; i <= (x + radius) >> 4; ++i) {
                    u32 cell = (u32(j) & (tiles - 1u)) * tiles + (u32(i) & (tiles - 1u));
                    expected[cell * 5u + word] |= 1u << bit;
                }
        };
        for (u32 i = 0; i < reefs; ++i) mark(positions.reefs[i], 15, i >> 5, i & 31);
        if (weather) for (u32 i = 0; i < w.num_storms; ++i) mark(positions.storms[i], 35, 4, i);
        s.d.check(s.d.download(actual.data(), DevicePtr(w.source_masks), actual.size() * sizeof(u32)), "source tile masks");
        require(actual == expected, "stale or missing source footprint after a chamber or epoch change");
    };
    check_source_masks(0u, 0u, 311u);
    check_source_masks(16u, 2u, 1067u);
    check_source_masks(16u, 2u, 1747u);

    // Exercise the production offspring mutation on a known donor. Historically
    // no number of point mutations from the broad selectors could reach an exact tissue selector.
    constexpr u32 family_size = 1024u;
    Function propagate{};
    s.bind(propagate, "genesis_check_extinct");
    Temporary family_genes(s.d, family_size * sizeof(GenesisDNA)), family(s.d, family_size * sizeof(CreatureState));
    Temporary pending(s.d, family_size), layer_bits(s.d, family_size / 8u);
    s.d.check(s.d.zero(family.ptr, 0, family_size * sizeof(CreatureState)), "empty family");
    s.d.check(s.d.zero(layer_bits.ptr, 0, family_size / 8u), "empty family slab pool");
    s.d.check(s.d.zero(pending.ptr, 0, family_size), "clear family queue");
    s.d.check(s.d.zero(family_genes.ptr, 0, family_size * sizeof(GenesisDNA)), "clear family genomes");
    GenesisDNA donor{};
    donor.num_rules = MAX_DNA_RULES; donor.birth_steps = 40u; donor.max_layers_gene = 1u; donor.adult_steps = 1u;
    for (u32 i = 0u; i < donor.num_rules; ++i) donor.rules[i].match_tk = u8(i % 5u);
    CreatureState parent{};
    parent.alive = 1u; parent.generation = 1u; parent.lineage_id = 1u;
    s.d.check(s.d.upload(family.ptr, &parent, sizeof(parent)), "sole donor");
    s.d.check(s.d.upload(family_genes.ptr, &donor, sizeof(donor)), "broad-selector donor");
    TissuePool family_pool{};
    family_pool.max_layers = family_size;
    family_pool.layer_bitmap = reinterpret_cast<u32 *>(layer_bits.ptr);
    u32 capacity = family_size, target = family_size, draw_seed = 1234u, draw_tick = 10u;
    void *family_args[]{&family_genes.ptr, &family.ptr, &pending.ptr, &family_pool, &capacity, &target,
                        &side, &side, &draw_seed, &draw_tick, &harvest_counter.ptr};
    s.d.check(s.d.launch(propagate, 1, 1, 1, 256, 1, 1, 0, nullptr, family_args, nullptr), "offspring mutation");
    std::vector<GenesisDNA> children(family_size);
    s.d.check(s.d.download(children.data(), family_genes.ptr, children.size() * sizeof(GenesisDNA)), "mutated rules");
    u32 exact_kinds = 0u, shorter = 0u;
    for (u32 i = 1u; i < family_size; ++i) {
        const auto &child = children[i];
        require(child.birth_steps == MAX_BIRTH_STEPS || child.birth_steps == MAX_BIRTH_STEPS - 1,
                "legacy growth length did not mutate from its expressed value");
        shorter += child.birth_steps < MAX_BIRTH_STEPS;
        for (u32 j = 0u; j < child.num_rules; ++j) {
            u32 code = child.rules[j].match_tk;
            if (code >= 5u) exact_kinds |= 1u << ((code - 5u) % TK_TYPES);
        }
    }
    require(std::popcount(exact_kinds & ~3u) >= 6 && shorter > 0u,
            "offspring did not explore tissue-specific predicates or shorter development");

    // Compare an odd-sized crop of the device viewport against host color math.
    // Vary slopes across both periodic boundaries and use positive and negative sound samples.
    Function render{};
    s.bind(render, "genesis_render_ocean");
    u32 viewport = 53u, noise = 123u;
    std::vector<float> heights(n);
    std::vector<u8> materials(n);
    std::vector<u16> light(n);
    std::vector<u32> water(n);
    std::vector<u64> waves(n);
    for (u32 i = 0; i < n; ++i) {
        noise = noise * 1664525u + 1013904223u;
        heights[i] = float(noise & 0xffffu) * (4.0f / 65536.0f);
        materials[i] = u8(noise % 5u);
        water[i] = 0x3000u + ((noise >> 12) & 0xfffu);
        light[i] = u16(0x3000u + ((noise >> 16) & 0xfffu));
        chem[i] = 0x3b20340039003800ull ^ (u64(noise & 0xfffu) << 32u);
        waves[i] = 0xb6003b003500b9a0ull ^ (u64(noise & 1023u) << 48u);
    }
    auto upload = [&](auto *target, const auto &data) {
        s.d.check(s.d.upload(DevicePtr(target), data.data(), data.size() * sizeof(*target)), "viewport fixture");
    };
    upload(w.terrain, heights); upload(w.material, materials); upload(w.wt, water);
    upload(w.light, light); upload(w.chem, chem); upload(w.acoust, waves);
    std::vector<u32> pixels(size_t(viewport) * viewport);
    Temporary rendered(s.d, pixels.size() * sizeof(u32));
    void *render_args[]{&w, &rendered.ptr, &viewport};
    s.d.check(s.d.launch(render, (viewport + 31u) / 32u, (viewport + 7u) / 8u, 1, 32, 8, 1,
                         0, nullptr, render_args, nullptr), "render fixture");
    s.d.check(s.d.download(pixels.data(), rendered.ptr, pixels.size() * sizeof(u32)), "rendered pixels");
    auto sample = [](u64 packed, u32 lane) {
        u16 bits = u16(packed >> (16u * lane));
        return float((bits & 0x8000u ? -1.0 : 1.0) * half_value(bits & 0x7fffu));
    };
    for (u32 py = 0; py < viewport; ++py) for (u32 px = 0; px < viewport; ++px) {
        u32 x = px * side / viewport, y = py * side / viewport, i = y * side + x;
        float dx = heights[y * side + (x + 1) % side] - heights[y * side + (x + side - 1) % side];
        float dy = heights[((y + 1) % side) * side + x] - heights[((y + side - 1) % side) * side + x];
        u32 expected = ocean_rgba({heights[i], dx, dy, sample(water[i], 0), materials[i], sample(light[i], 0),
            sample(chem[i], 1), sample(chem[i], 2), sample(chem[i], 3), sample(waves[i], 0),
            sample(waves[i], 1), sample(waves[i], 2), sample(waves[i], 3)});
        require(pixels[py * viewport + px] == expected, "GPU viewport disagrees with host RGBA");
    }

    // Concentrated basins coexist with tiny dissolved fluxes in long runs.
    // The old single-precision bed lost material even with no animals in this chamber.
    s.d.check(s.d.launch(init, side / 16, side / 16, 1, 16, 16, 1, 0, nullptr, init_args, nullptr), "reset deep basin");
    s.d.check(s.d.download(bed.data(), DevicePtr(w.sediment), n * sizeof(double)), "read deep basin");
    for (u32 i = 0u; i < n; ++i) if ((axion::mix(i ^ 71u) & 255u) == 0u) bed[i] += 8192.0;
    s.d.check(s.d.upload(DevicePtr(w.sediment), bed.data(), n * sizeof(double)), "seed deep basin");
    double deep_start = mineral_mass();
    for (u32 t = 0; t < 128u; ++t) step_fields(t);
    require(std::abs(mineral_mass() - deep_start) < 0.001, "concentrated bed dropped small mineral transfers");

    std::cout << "OK GPU physics: " << count << " kernels, 0 local bytes, relative mineral drift "
              << (end - start) / start << ", relative water drift " << water_drift << '\n';
}
} // namespace

int main(int argc, char **argv) {
    try {
        bool hashes = argc == 5 && std::string_view(argv[1]) == "--fingerprint";
        require(argc == 1 || hashes, "usage: genesis-world-test [--fingerprint WORLD TIER SEED]");
        auto number = [](std::string_view arg) {
            u32 value{};
            auto [end, error] = std::from_chars(arg.data(), arg.data() + arg.size(), value);
            require(error == std::errc{} && end == arg.data() + arg.size(), "invalid fingerprint argument");
            return value;
        };
        u32 side = hashes ? number(argv[2]) : 256u;
        u32 tier = hashes ? number(argv[3]) : 2u;
        u32 seed = hashes ? number(argv[4]) : 77u;
        require((side == 256u || side == 512u || side == 1024u) && tier <= 2u, "unsupported ocean or challenge tier");
        Session s; s.open(); check(s, side, tier, seed, hashes);
    } catch (const std::exception &e) { std::cerr << e.what() << '\n'; return 1; }
}
