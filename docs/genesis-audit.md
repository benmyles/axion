# Genesis correctness and performance audit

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
./axion genesis probe --metrics-only --load examples/genesis-v70.2.gen
```

The native GPU test enumerates every kernel in the loaded module and checks `CU_FUNC_ATTRIBUTE_LOCAL_SIZE_BYTES`. It also checks field conservation, occupancy visibility, stimulus lane isolation, food decay and the 64-layer source encoding. The CLI suite covers checkpoint round trips, truncated files, extinct populations, tissue fates, controls, probes, conversation and journal artifacts. Compute Sanitizer memory, initialization and synchronization checks exercised a loaded 64-organism evolution and its snapshot. These checks establish coverage of those paths, with numerical tolerance and stochastic outcomes remaining part of the model.

Compute Sanitizer also reported zero shared-memory hazards in single-launch checks of development, wiring and all four neural execution widths. The host CLI suite passed with Clang AddressSanitizer and UndefinedBehaviorSanitizer. This CUDA driver required AddressSanitizer’s shadow gap protection to be disabled. Leak detection was disabled for that run. On this workstation, the build used `CXX=/usr/bin/g++ CUDA_CLANG=/usr/bin/clang++` to bypass a loop between two local compiler wrappers.
