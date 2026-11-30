# Genesis correctness and performance audit

## v70.4 live throughput and recording

On the RTX PRO 2000 Blackwell Laptop GPU, a complete 1024×1024 tick with 512 live founders ran **5.0–6.5% faster** than v70.3. The profiled ocean stage fell from 252–255 µs to 229–232 µs. The 512×512 workloads gained 3.1–4.1%, and the 256×256 workloads gained 0.4–2.0%. Each entry is the median of five interleaved processes per build. Each process timed seven 32-tick samples, starting each sample from the same archived genomes in a fresh ocean. The separate ocean-only benchmark now advances its weather clock continuously across timing batches. Both comparison builds used that timing correction. [All 90 process measurements and live layer counts](../journal/runs/00000017-genesis/measurements.json)

| 1024×1024 cohort | v70.3 ticks/s | v70.4 ticks/s | Gain |
| --- | ---: | ---: | ---: |
| v68 founders | 2,416.0 | 2,535.9 | 5.0% |
| v70.3 endpoint | 2,263.1 | 2,386.4 | 5.4% |
| v65 endpoint | 2,391.1 | 2,546.7 | 6.5% |

The 64×4 ocean tile stages aligned strips into shared memory with asynchronous copies. Paired half-precision packing, power-of-two wrapping and an exact test for silent wave neighborhoods reduce work inside the tile. The silence test includes the preceding sample, all four reflecting neighbors and the external sources. Tests compared ten fields with the v70.3 binary at four times, three ocean sizes, three challenge tiers and two seeds. All 720 field hashes matched. Trials with a separate acoustic kernel, cached per-cell source coverage, packed single-precision arithmetic, higher occupancy targets and larger tiles are archived with their timings and local-memory use. The v68-founder ocean still takes 232.3 µs by itself. A 100× improvement over its v70.3 end-to-end result would allow 4.14 µs for the entire tick. [Experiments](../journal/runs/00000017-genesis/measurements.json) · [NVIDIA PTX asynchronous copy instructions](https://docs.nvidia.com/cuda/parallel-thread-execution/#data-movement-and-conversion-instructions-cp-async)

The video path now samples the packed ocean fields directly into the 768×768 RGBA viewport. At 1024×1024 the map download fell from 27 MiB of fields per frame to 2.25 MiB of pixels. The original CPU renderer and the GPU renderer agreed on all 5,308,416 pixels across nine frozen scenes covering all three sizes, underwater lighting, five materials, chemistry and signed acoustic waves. In the three 1024×1024 scenes, map preparation and download fell from 12.18–18.25 ms to 0.319–0.337 ms per frame. These are medians of 21 paired measurements per scene. The public `genesis bench` command reports the current renderer and host readback as `genesis_bench=video_map`, after its coupled timing samples.

A complete 2,048-tick, 1024×1024 run recording 172 real AV1 frames took **6.20 seconds with the old recording path and 2.75 seconds with the released path** (2.26×). Both paths used the v70.4 simulation, 256 slots, archived founders and ocean seed 704. Each result is the median of three interleaved processes. The short test records a frame roughly every 12 ticks. The 100,000-tick experiment records one roughly every 156 ticks, so the short-run recording gain cannot be applied directly to the long-run rate. [Timing inputs, frame counts and individual samples](../journal/runs/00000017-genesis/measurements.json)

NVIDIA Compute Sanitizer’s initialization check found an uninitialized driver copy on the previous software-frame input path. Standalone FFmpeg reproduced the same report when encoding a black frame. Where available, the recorder now uploads NV12 to a CUDA surface before handing it to NVENC. The complete Axion and FFmpeg process tree passed the initialization check with this path. An FFmpeg build advertising no CUDA upload filter also encoded a playable yuv420p video through the compatibility path. An encoder failure preserved the previously published file.

Native and driver-compiled PTX each reported zero local bytes for all **23 kernels**. The simulation retains 4-byte synapses and 8-byte neurons. The native GPU and CLI suites, host address and undefined-behavior sanitizers, and targeted CUDA checks passed. A host stimulus conversion also rounded subnormal ties incorrectly and saturated overflow. Its corrected output agreed with the device on **253,953 inputs**, including positive and negative half-precision midpoints, the adjacent floats, infinities and NaNs. [Validation results](../journal/runs/00000017-genesis/measurements.json)

### 100,000-tick replication and fresh scouts

The recorded Challenge 1 replication used the same 512 archived founders and ocean seed 704 as v70.3. It reached 100,000 ticks at 855.6 ticks/s with recording, with 1,021 survivors, 315,748 births, 315,239 deaths and zero rescues. The maximum generation reached 307. The final dry-material census differed from its starting value by +0.355 units out of 4.284 million (+0.083 ppm). Mean brain size fell from 83.4 neurons at tick 1 to 26.5. Screening all 1,021 surviving genomes found 518 hatchlings with ears and zero with vocal glands. The drift arm reached confirmed extinction at tick 4,608. [Infographic](../journal/runs/00000017-genesis/infographic.webp) · [Checkpoint](../examples/genesis-v70.4.gen) · [AV1 video](../journal/genesis-v70.4.mp4)

| Held-out condition | Harvested ATP in two 600-tick worlds | Change from intact |
| --- | ---: | ---: |
| Intact | 299,598.7 | reference |
| Frozen weights | 274,563.0 | −8.4% |
| Apical input silenced | 254,469.2 | −15.1% |
| Uniform axon delays | 284,155.7 | −5.2% |
| Internal signals silenced | 291,159.2 | −2.8% |
| Blind | 289,838.2 | −3.3% |
| Deaf | 286,549.9 | −4.4% |
| Random reproduction | no living subjects | — |

Three fresh 512×512 scouts started with 256 primitive founders each, on Challenge 1 without rescue. Seed 701 reached confirmed extinction at tick 2,048. Seeds 702 and 703 reached tick 8,000 with 299 and 510 survivors and mean brain sizes of 140.8 and 125.5 neurons. Neither endpoint produced a hatchling with both hearing and vocal tissue in the screen. All populations, ablations and eligible probe counts are recorded, including the failed establishment. [Scout results and all 22 probes on each surviving cohort](../journal/runs/00000017-genesis/measurements.json)

### Million-tick population

The first surviving fresh scout in seed order, 702, supplied all 299 of its living genomes to a new 1024×1024 ocean, seed 705. The run allowed 1,024 organisms, used Challenge 1, disabled rescue and checked for extinction every 256 ticks. It completed **1,000,000 actual ticks** in 732.81 seconds with hardware recording, averaging 1,364.6 ticks/s. The population had 911 survivors, 3,101,700 natural births and 3,101,088 deaths. The maximum generation rose from 36 to 3,503. [Founding checkpoint](../examples/genesis-v70.4-million-founder.gen) · [Endpoint checkpoint](../examples/genesis-v70.4-million.gen) · [Measured history](../journal/runs/00000018-genesis/measurements.json)

Mean neural count fell from 109.3 at tick 1 to 19.5 at the endpoint, while mean rulebook length reached 95.0 of the 96 available entries. The endpoint represented 62 body morphologies. Re-hatching all 911 genomes yielded 886 auditory subjects and zero vocal subjects. Hearing loss reduced held-out ATP by 14.3%. Freezing weights increased it by 0.7%. These observations establish neither language nor a consistent benefit from within-lifetime plasticity. [Run infographic](../journal/runs/00000018-genesis/infographic.webp) · [Verified AV1 video](../journal/genesis-v70.4-million.mp4)

| Held-out condition | Harvested ATP | Change from intact |
| --- | ---: | ---: |
| Intact | 425,460.9 | reference |
| Frozen weights | 428,510.9 | +0.7% |
| Apical input silenced | 432,441.9 | +1.6% |
| Uniform axon delays | 391,325.7 | −8.0% |
| Internal signals silenced | 418,803.8 | −1.6% |
| Blind | 424,827.1 | −0.1% |
| Deaf | 364,518.2 | −14.3% |
| Random reproduction | extinct by tick 5,888 | no held-out subjects |

The dry-material inventory changed by **−222.007 units out of 4,274,285.755 (−51.940 ppm)**. The short validation worlds understated the drift over this longer horizon. The observation, the complete controls and the consumed tick count are preserved in the run data. [Compartment census](../journal/runs/00000018-genesis/measurements.json)

## v70.3 material conservation

The whole-ecosystem census includes terrain, sediment, all four dissolved chemicals, carried soil and chemicals, living tissue, edible objects and bound mineral. It sums the stocks in double precision before hatching, after hatching and at the end of each evolution arm. The simulation stores dissolved concentrations in half precision and sediment in single precision. Sunlight, geothermal forcing and founders’ initial ATP remain external energy inputs. The census measures dry material.

The model assigns one dry-material unit to 256 cells. Each new cell uses 1/256 unit of inherited or local dissolved mineral A and 8/256 ATP for assembly. Every layer and tissue type pays the same cost. Apoptosis returns mineral, and death returns tissue as organic food. A culture regression independently exhausts mineral and ATP, observes unspent mineral and checks that apoptosis leaves the assembly energy spent. The journal distinguishes the isolated, supplied culture from the specimen’s measured surface.

Food retains fractional bites. Parts, binding polymer and soil travel with a crafted object until use or decay. When a chemical transfer exceeds the precision of the dissolved field, the tile’s finite mineral bed receives the residual. The ocean settles the difference between its signed face fluxes and the measured change in packed chemicals once per tile. After 4,096 ticks in an isolated 256×256 ocean, relative mineral drift fell from −6.99×10⁻⁶ to −1.72×10⁻⁹. The ATP assay now counts gross substrate-derived energy to 1/1,048,576 ATP per feeding organism per tick. Earlier assays truncated each uptake to a hundredth of an ATP.

Six 256×256 worlds compared the v70.2 GPU image and the final v70.3 code at 4,096 ticks. Each used 256 founders, Challenge 1 and one of seeds 701–703. The same inventory reader priced the older image’s tissue using the new unit. Hatching added 63.49–162.14 apparent material units in the old image. In v70.3 all six hatches balanced to eight decimal places and final drift ranged from +0.0083 to +0.0116 ppm. The older v70.2-endpoint cohort lost 3,763–4,962 units over the same interval. These are total inventory changes across stochastic worlds. [Compartment totals and seeds](../journal/runs/00000016-genesis/measurements.json)

## v70.3 evolution and ablations

Two 1024×1024 runs started from the same 512 archived founders in ocean 704, on Challenge 1 with 1,024 slots and rescue disabled. The recorded run used `7ca42dc`. The repeat used `dfaea00`, which publishes a newly dropped object once the next object phase places it on its tile. Concurrent GPU evolution can yield different lineages at the same seed. These runs do not isolate the biological effect of that fix. [Founder genomes](../examples/genesis-v70-founder.gen) · [Recorded endpoint](../examples/genesis-v70.3.gen)

| At 100,000 ticks | Recorded run | Repeat |
| --- | ---: | ---: |
| Living organisms | 1,019 | 979 |
| Natural births | 318,092 | 285,038 |
| Deaths | 317,585 | 284,571 |
| Maximum generation | 309 | 294 |
| Morphologies | 119 | 81 |
| Mean neurons at tick 1 → endpoint | 83.4 → 26.3 | 83.4 → 0.1 |
| Dry-material change, out of 4.284 million units | +0.258 (+0.060 ppm) | +0.415 (+0.097 ppm) |
| Random-reproduction arm confirmed extinct at tick | 2,816 | 7,680 |

| Held-out condition | Recorded cohort ATP | Difference from intact | Repeat cohort ATP | Difference from intact |
| --- | ---: | ---: | ---: | ---: |
| Intact | 288,324.1 | reference | 337,489.0 | reference |
| Frozen weights | 277,914.7 | −3.6% | 335,355.5 | −0.6% |
| Apical input silenced | 280,939.2 | −2.6% | 341,664.6 | +1.2% |
| Uniform axon delays | 292,428.1 | +1.4% | 329,379.6 | −2.4% |
| Internal signals silenced | 273,564.0 | −5.1% | 344,614.0 | +2.1% |
| Blind | 259,726.6 | −9.9% | 335,120.3 | −0.7% |
| Deaf | 272,874.9 | −5.4% | 340,479.4 | +0.9% |
| Random reproduction | no living subjects | — | no living subjects | — |

The probe screened every surviving genome. One of 1,019 hatchlings from the recorded endpoint had hearing and vocal tissue. Its spoken-cue hit rate was 33.3%, with 50.0% after reversal. The repeat yielded zero eligible hatchlings among 979. Those sample sizes leave learned communication unestablished. Three 8,000-tick, 512×512 continuations from the recorded endpoint ended with 510, 461 and 511 survivors. Freezing plasticity reduced harvested ATP by 11.3%, 3.4% and 12.0% across those related populations. [Control and probe outputs](../journal/runs/00000016-genesis/measurements.json) · [Recorded run infographic](../journal/runs/00000016-genesis/infographic.webp) · [AV1 video](../journal/genesis-v70.3.mp4)

## v70.3 performance and verification

The complete benchmark uses 512 live founders per sample. The table shows the median of five processes per build and configuration, each taking seven 32-tick samples on the RTX PRO 2000 Blackwell Laptop GPU. The process order was interleaved. The archived genome input is fixed. Actual layer counts can change when development has to pay for tissue.

| Ocean | Founder file | v70.2 ticks/s | v70.3 ticks/s | Change |
| --- | --- | ---: | ---: | ---: |
| 256×256 | v68 founders | 6,554 | 6,761 | +3.2% |
| 256×256 | v70.2 endpoint | 5,970 | 6,028 | +1.0% |
| 256×256 | v65 endpoint | 3,148 | 6,317 | +100.7% |
| 512×512 | v68 founders | 4,881 | 5,058 | +3.6% |
| 512×512 | v70.2 endpoint | 4,443 | 4,525 | +1.9% |
| 512×512 | v65 endpoint | 2,662 | 4,874 | +83.0% |
| 1024×1024 | v68 founders | 2,422 | 2,419 | −0.1% |
| 1024×1024 | v70.2 endpoint | 2,286 | 2,290 | +0.2% |
| 1024×1024 | v65 endpoint | 1,815 | 2,407 | +32.6% |

At 1024×1024 the v65 cohort executed 3,073 active layers after the change, down from 5,926. Its brain stage dropped from 262 to 117 µs per tick. The v68 and v70.2 cohorts showed little net throughput change at that size. A separate timing experiment with the same finite-growth rules found that updating reef and storm footprints when they move, together with atomic object-tile publication, improved live throughput by 0.7–2.8% across six configurations. All 720 dense-field hashes matched across three sizes, three challenge tiers, two seeds, four sampling times and ten fields. A trial of sparse object-map clearing slowed both 256×256 cohorts, so the release retains the dense clear. A 100× gain over the measured v70.2 v68-founder baseline would allow 4.13 µs per complete tick. Its v70.3 ocean stage alone took 251 µs. The 100× live-throughput target remains open. [Individual timings and active layer counts](../journal/runs/00000016-genesis/measurements.json)

The public CLI suite and GPU regressions passed. Native and driver-compiled PTX each reported 0 bytes of local memory for all 22 kernels, with 4-byte synapses and 8-byte neurons. Compute Sanitizer reported zero errors in memory, initialization and synchronization checks and zero shared-memory hazards in targeted developmental, wiring, ecology, object and weather launches. The host CLI suite also passed under AddressSanitizer and UndefinedBehaviorSanitizer. The 643-frame NVENC AV1 recording is 1280×768 in yuv420p and runs for 40.19 seconds. FFmpeg and GStreamer decoded it through the last frame. [Validation details](../journal/runs/00000016-genesis/measurements.json)

## v70.2 performance and validation

On the RTX PRO 2000 Blackwell Laptop GPU, the v70.2 simulation in `c61f518` improved live 1024×1024 throughput by 10.7–18.9%. Each number below is the median of five independent processes. Each process took the median of seven 32-tick samples and restarted each sample with 512 organisms from the indicated checkpoint. The v70.1 and v70.2 processes ran in interleaved order. The smaller worlds gained 2.0–2.7% at 512×512 and measured 0.1–0.9% slower at 256×256. [Individual timings, layer counts and field fingerprints](../journal/runs/00000015-genesis/measurements.json)

| 1024×1024 cohort | v70.1 ticks/s | v70.2 ticks/s | Gain |
| --- | ---: | ---: | ---: |
| v68 founders | 2,035.3 | 2,419.6 | 18.9% |
| v70.1 endpoint | 1,835.3 | 2,118.6 | 15.4% |
| v65 endpoint | 1,643.3 | 1,819.9 | 10.7% |

The large ocean uses one allocation for the dense fields. It requests lossless GPU memory compression and checks what the driver actually granted. If the request fails, it uses ordinary device memory. At 1024×1024, reusing the previous acoustic sample's plane reduced the field storage from 87 to 79 MiB (80 MiB after mapping-page rounding on this GPU). The driver confirmed compression on every large-world benchmark run. In the isolated allocation experiment the 1024×1024 step took 310.6 µs with plain memory and 287.3 µs with compression. [NVIDIA allocation properties](https://docs.nvidia.com/cuda/cuda-driver-api/cuda_driver_api/structCUmemAllocationProp__v1.html)

The ocean kernel now reads the reef and storm mask for each 16×16 area directly. Only the first creature to publish a tile records its representative ID and cleanup entry. This preserves the count for co-located bodies and clears the old snapshot even after its publisher dies. In the coupled v68-founder benchmark the median profiled ocean stage fell from 314.9 to 253.5 µs. The 100× target over the audited v69 baseline still allows only 4.7 µs for the entire tick.

Ten fields produced the same byte-level hashes as the earlier binary at ticks 1, 17, 72 and 192 across three grid sizes, all three challenge tiers and two seeds. The fixture includes nonzero current and previous acoustic bands and weatherable walls. These comparisons cover the isolated ocean. Concurrent creatures can follow different trajectories when several arrive on one tile. The native regression also checks a sound wave crossing the periodic boundary, two bodies sharing tile zero, cleanup after death, and ordinary allocation after the driver declines a memory mapping. The GPU test checks all 22 kernels for zero local bytes. Compute Sanitizer reported zero errors on a loaded 1024×1024 evolution and zero shared-memory hazards in the ocean-kernel check. The host CLI suite passed under AddressSanitizer and UndefinedBehaviorSanitizer with the driver options documented below. The optional `NATIVE=0` build links its embedded PTX through the same CUDA driver linker as the native build. Direct PTX loading had generated 8 local bytes per thread in the synthetic plasticity benchmark. Both build modes now report zero on the same 22 kernels.

### Extinction and measured time

The unobserved random-reproduction control checks for complete extinction every 256 ticks. The selected arm retains the requested horizon by default. `--stop-on-extinction` enables the same census for a selected scout, and `--rescue` keeps both arms running. Checkpoints, journals and throughput use the actual completed tick. A fresh 64-organism scout at 256×256, seed 701, ran its requested million ticks in 46.72 s and ended extinct. Two independent runs with extinction stopping confirmed zero survivors at tick 1,280 and took 0.53 and 0.47 s. The saved time comes from ending an empty-world experiment. [Scout timings and population balances](../journal/runs/00000015-genesis/measurements.json)

### Milestone and communication assays

A 1024×1024 repeat used the same 512 archived founders, ocean seed 704 and challenge level as v70 and v70.1. The selected arm completed 100,000 ticks at 665.7 ticks/s with AV1 capture. It recorded 264,460 births and 263,950 deaths, leaving 1,022 survivors and zero rescues. They represented 128 body morphologies and reached generation 280. Mean brain size fell from 113.7 to 4.8 neurons. The v70.1 repeat ended at 66.4 mean neurons, so the two recorded-run speeds include different neural workloads. The drift census confirmed extinction at tick 13,312. [Run infographic](../journal/runs/00000015-genesis/infographic.webp) · [Observations](../journal/runs/00000015-genesis/observations.json.gz) · [Checkpoint](../examples/genesis-v70.2.gen)

| Held-out arm | Combined harvested ATP | Difference from intact |
| --- | ---: | ---: |
| Intact | 360,185.4 | baseline |
| Frozen weights | 364,416.8 | +1.2% |
| Apical input silenced | 361,478.0 | +0.4% |
| Uniform axon delays | 352,894.6 | −2.0% |
| Internal signals silenced | 359,768.0 | −0.1% |
| Blind | 270,972.8 | −24.8% |
| Deaf | 279,646.0 | −22.4% |
| Random reproduction | extinct | no living assay subjects |

Earlier communication assays screened the first 512 fitness-ranked candidates and interactive conversation screened the first 256. Eleven assays now share one population-wide screen in batches of up to 512. Each source individual is selected at most once before any replication needed to fill a chamber. The chamber redevelops the selected genomes and reports its eligible subjects. External ATP penalties preserve the reserve and cannot raise a depleted individual's ATP.

On the v70.2 endpoint the earlier Q&A procedure reported zero vocalists. In the new screen, 849 of the 1,022 hatchlings expressed exposed ears and two expressed glands. Both gland-bearing subjects also expressed ears. The Q&A hit rate was 8.3% of scored response samples and 16.7% after reversal in the archived probe. The peer-teaching chamber had one eligible pair. Student accuracy went from 25% to 0% after exposure. Two Q&A subjects and one peer pair leave learned communication unestablished. Rescreening v70.1 found six gland-bearing hatchlings and no hatchling with both tissues. Reports mark that Q&A result as having no eligible subjects. [All 22 assays for both endpoints](../journal/runs/00000015-genesis/measurements.json)

Three 8,000-tick continuations at 512×512 (seeds 701–703) ended with 509, 511 and 508 survivors and zero rescues. Their mean brain sizes were 1.7, 8.4 and 2.7 neurons. Freezing synapses changed held-out harvested energy by +3.3%, +7.8% and −2.7%. A repeat finished with 512, 511 and 512 survivors and zero rescues. Both sets of continuations share the selected v70.2 endpoint. [Follow-up measurements](../journal/runs/00000015-genesis/measurements.json)

## Earlier milestones

The v70 selected population completed 100,000 ticks on a 1024×1024 ocean at 544.9 ticks/s with video capture. Starting with 512 founders, it recorded 344,852 births, 344,341 deaths, and zero rescues. The 1,023 survivors represented 105 body morphologies. Their mean brain size fell from 113.7 to 41.8 neurons. The largest generation number was 332. [Run evidence](../journal/runs/00000013-genesis/observations.json.gz) · [Checkpoint](../examples/genesis-v70.gen)

## Correctness findings

| Area | Failure and correction |
| --- | --- |
| Development and neural wiring | Interior organ fates had been overwritten by depth. Differentiation now retains the DNA-selected tissue. Interior somatic slabs survive development, and exterior sensing uses the exposed surface. Convergence accounts for changes in the entire cell state, including its morphogens. Six source bits identify any of the 64 layers, including after maturation. |
| GPU execution | Compute Sanitizer found reads of uninitialized warm-up counters and a divergent block barrier during synapse slab allocation. Initialization and uniform block voting fix those paths. Neural ticks accumulate secretions and energy costs separately, so all four execution queues read the same internal chemical state. Snapshot downloads gather initialized synapses. |
| Physics and resources | Wildlife had been reading a cleared occupancy grid. Separate read and write grids retain the last completed positions while the next set is assembled. Prey and reefs share the ocean's season. Neighboring tiles exchange chemicals and water through shared faces. A finite sediment bed and a vapor reservoir account for dissolved minerals, evaporation, rainfall and packing residuals. |
| Food and contact | Uptake and food bites debit the available stock under contention. Food objects accumulate energy from local nutrients. Gland counts and illumination no longer set the energy from a captured prey item. Passive uptake depends on exposed area and the local concentration gradient. Metabolism uses stored substrate. Contact transfers settle before body integration, without consulting lineage identity. |
| Survival and assays | Rescue is opt-in through `--rescue`. Resumed populations retain founder generations and lineages. Selected and drift arms start from the same cohort. An extinct arm records zero subjects and zero assay ticks. The four-channel signal probe measures cue separation, and the observer probe counts physical tutor demonstrations. |
| Files and reporting | Checkpoint reads validate lengths. Checkpoint and AV1 writes use same-directory staging and propagate failure. Headless `--metrics-only` runs omit journal generation. Journal retries recognize previously published receipts. Population summaries distinguish slot capacity, births, deaths and rescues. |

The isolated GPU physics regression steps the actual 256×256 ocean through 192 ticks. On v70.1, relative drift was −5.42×10⁻⁷ for dissolved chemicals plus sediment and −1.04×10⁻⁸ for liquid plus atmospheric water. This test covers ocean transport and reactions. The complete organism, terrain and object system has additional transfers and external heat and light inputs.

## Population selection and behavior

In three fresh 512×512 scouts (seeds 701–703, Challenge 1, 8,000 ticks), seed 703 survived with 510 organisms. Two went extinct. In a second run of those seeds, seed 701 survived with 512 organisms and the other two went extinct. The first surviving checkpoint from that saved repeat founded the 1024×1024 experiment in a new ocean with seed 704. The repeated outcomes show substantial variation even at a fixed seed under concurrent GPU evolution. [Founder genomes](../examples/genesis-v70-founder.gen)

The two held-out worlds each ran for 600 ticks. Percentages use the combined ATP harvested by the intact arm as the denominator.

| Arm | Harvested ATP | Difference from intact |
| --- | ---: | ---: |
| Intact | 246,398.6 | baseline |
| Frozen weights | 239,538.1 | −2.8% |
| Apical input silenced | 229,460.7 | −6.9% |
| Uniform axon delays | 235,979.7 | −4.2% |
| Internal signals silenced | 245,933.4 | −0.2% |
| Blind | 195,047.6 | −20.8% |
| Deaf | 247,121.9 | +0.3% |
| Random reproduction | extinct | no living assay subjects |

The vocal question-and-answer probe had zero eligible vocalists. The motor demonstration probe scored 4.5% both before and after exposure and 4.5% under the blind control. These observations leave conversational ability and acquired imitation unestablished.

## GPU timings

Measurements used the RTX PRO 2000 Blackwell Laptop GPU. Each coupled timing is the median of three processes, each with seven 32-tick samples. Every sample redeveloped 512 organisms from the archived v68 founder file in a fresh ocean. The v69 comparison used its original cubin and the corrected host timing procedure. The old timing procedure could report a fast result after the population died. Across versions, the development and physics changes also change the number of layers that execute.

| Ocean | v69 ticks/s | v70 ticks/s | v70.1 ticks/s | Active layers, v69 / v70 / v70.1 |
| --- | ---: | ---: | ---: | ---: |
| 256×256 | 8,395 | 7,779 | 6,539 | 1,756 / 1,996 / 1,913 |
| 512×512 | 6,170 | 5,583 | 4,782 | 1,853 / 2,057 / 2,003 |
| 1024×1024 | 2,125 | 2,221 | 2,037 | 1,949 / 2,054 / 2,045 |

Holding v70 physics fixed, changing the ocean kernel's memory-access pattern to aligned 64×4 tiles reduced its isolated 1024×1024 step from 406.0 to 304.7 µs (1.33×). Six tile shapes and two halo-loading strategies yielded identical hashes of the water/temperature, velocity, chemical, acoustic, light, material, terrain, sediment and vapor fields after 144 ticks. In the coupled benchmark, the same layout change raised throughput from 1,792 to 2,221 ticks/s (1.24×). The official video run used the earlier 16×16 layout.

The 22-probe command on the archived v69 endpoint took 11.60 s in v69, 3.44 s in v70 and 3.45 s in v70.1 with journal output. The v70.1 metrics-only invocation took 1.55 s. Stimulus writes and partial chemical clears operate on the requested packed GPU lanes. Those single-process wall times include the full probe command.

The v70.1 coupled benchmark was 4.2% slower than v69 at 1024×1024 and about 22% slower at the smaller sizes. It executes the corrected physics and redeveloped neural connections. At 1024×1024 the median profiled ocean and brain stages took 315 and 130 µs per tick, respectively. A 100× improvement over v69 would allow 4.7 µs for the entire tick. Reading and writing just the four packed ocean fields at that rate represents 10.7 TB/s of logical field traffic. The measured gap puts a concrete budget on proposals to reuse field data across ticks. [Individual measurements](../journal/runs/00000014-genesis/audit-measurements.json)

## v70.1 results

The earlier 100,000-tick experiment used v70. In v70.1 the growth rule specifies the target class, affinity and synaptic compartment. Local sprouts inherit the compartment and receptor of an established projection. Evolved cellular traits specify the channel and polarity of internal secretion. Sparse terrain weathering completes before neighboring tiles read the terrain. Mining divides the excavated material between soil and carried mineral.

Each active vocal effector emits into its own frequency band and draws ATP. A physical resonator responds to movement at a frequency set by its material. The GPU regression drives three bands simultaneously after a recorded emission on the preceding tick, measures the metabolic cost, and checks a resonator at rest and in motion. A second regression redevelops a colony whose growth rules all request apical contacts and checks every reported champion synapse.

Three separate v70.1 worlds started from the v70 endpoint and ran for 8,000 ticks at 512×512. They finished with 512, 499 and 512 survivors and zero rescues. Their mean brain sizes were 30.8, 54.2 and 34.9 neurons. Freezing weights reduced held-out energy by 4.5%, 3.8% and 6.9%, respectively. The blind control varied from a 43.4% loss to a 3.7% gain. The continuations share a selected lineage. The de novo scouts above measure the separate difficulty of establishing one.

A second 100,000-tick run used the v70.1 simulation in `823abc9` and the same archived founders, ocean seed 704 and challenge level. The selected arm averaged 559.3 ticks/s with recording. Starting from 512 founders, it recorded 268,744 births, 268,235 deaths and zero rescues. At the endpoint 1,021 organisms survived, with 176 body morphologies, a maximum generation of 290, and 66.4 mean neurons (113.7 at hatching). The recorded video displays cumulative harvested ATP for its featured organism. [Observations](../journal/runs/00000014-genesis/observations.json.gz) · [Checkpoint](../examples/genesis-v70.1.gen) · [Run infographic](../journal/runs/00000014-genesis/infographic.webp)

| v70.1 arm | Harvested ATP in two held-out worlds | Difference from intact |
| --- | ---: | ---: |
| Intact | 308,016.3 | baseline |
| Frozen weights | 293,221.1 | −4.8% |
| Apical input silenced | 210,697.2 | −31.6% |
| Uniform axon delays | 302,401.3 | −1.8% |
| Internal signals silenced | 305,185.8 | −0.9% |
| Blind | 305,884.4 | −0.7% |
| Deaf | 308,901.2 | +0.3% |
| Random reproduction | extinct | no living assay subjects |

The revised vocal effectors emitted sound during evolution. The held-out question-and-answer assay again found zero eligible vocalists. In the observational motor probe, 32 observers saw 709 physical demonstrations. Motor accuracy went from 26.6% to 14.3%, with 17.8% in the blind control. This cohort showed no positive imitation result. [All 22 probe results](../journal/runs/00000014-genesis/audit-measurements.json)

## Reproduction

```sh
make NATIVE=1 -j
make test
./build/genesis-world-test --fingerprint 1024 2 77
./axion genesis bench --metrics-only --world 1024 --pop 512 --repeats 7 --load examples/genesis-v68-founder.gen
python3 tools/genesis_ab.py --load fresh --seeds 701,702,703 --ticks 8000 --challenge 1
./axion genesis probe --metrics-only --load examples/genesis-v70.4.gen
./axion genesis evolve --metrics-only --material-budget --world 256 --pop 256 --ticks 4096 --seed 701 --challenge 1 --load examples/genesis-v70-founder.gen
```

The native GPU test enumerates every kernel in the loaded module and checks `CU_FUNC_ATTRIBUTE_LOCAL_SIZE_BYTES`. It also checks field conservation, occupancy visibility, stimulus lane isolation, food decay and the 64-layer source encoding. The CLI suite covers checkpoint round trips, truncated files, extinct populations, tissue fates, controls, probes, conversation and journal artifacts. Compute Sanitizer memory, initialization and synchronization checks exercised a loaded 64-organism evolution and its snapshot. These checks establish coverage of those paths, with numerical tolerance and stochastic outcomes remaining part of the model.

Compute Sanitizer also reported zero shared-memory hazards in single-launch checks of development, wiring and all four neural execution widths. The host CLI suite passed with Clang AddressSanitizer and UndefinedBehaviorSanitizer. This CUDA driver required AddressSanitizer’s shadow gap protection to be disabled. Leak detection was disabled for that run. On this workstation, the build used `CXX=/usr/bin/g++ CUDA_CLANG=/usr/bin/clang++` to bypass a loop between two local compiler wrappers.
