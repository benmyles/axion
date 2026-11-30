# Genesis correctness and performance audit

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

The isolated GPU physics regression steps the actual 256×256 ocean through 192 ticks. Relative drift was −5.42×10⁻⁷ for dissolved chemicals plus sediment and −1.01×10⁻⁸ for liquid plus atmospheric water. This test covers ocean transport and reactions. The complete organism, terrain and object system has additional transfers and external heat and light inputs.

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

| Ocean | v69 ticks/s | Audited ticks/s | v69 / audited final worklist layers |
| --- | ---: | ---: | ---: |
| 256×256 | 8,395 | 7,779 | 1,756 / 1,996 |
| 512×512 | 6,170 | 5,583 | 1,853 / 2,057 |
| 1024×1024 | 2,125 | 2,221 | 1,949 / 2,054 |

Within the audited physics, changing the ocean kernel's memory-access pattern to aligned 64×4 tiles reduced its isolated 1024×1024 step from 406.0 to 304.7 µs (1.33×). Six tile shapes and two halo-loading strategies yielded identical hashes of the water/temperature, velocity, chemical, acoustic, light, material, terrain, sediment and vapor fields after 144 ticks. In the coupled benchmark, the same layout change raised throughput from 1,792 to 2,221 ticks/s (1.24×). The official video run used the earlier 16×16 layout.

The 22-probe command on the archived v69 endpoint took 11.60 s in the old build and 3.44 s in the audited build with journal output. Writing only the requested packed GPU lanes removed whole-field read–modify–write round trips. The audited metrics-only invocation took 1.54 s. Those single-process wall times include the full probe command. The project has yet to demonstrate 100× coupled simulation throughput.

## Reproduction

```sh
make NATIVE=1 -j
make test
./axion genesis bench --metrics-only --world 1024 --pop 512 --repeats 7 --load examples/genesis-v68-founder.gen
python3 tools/genesis_ab.py --load fresh --seeds 701,702,703 --ticks 8000 --challenge 1
./axion genesis probe --metrics-only --load examples/genesis-v70.gen
```

The native GPU test enumerates every kernel in the loaded module and checks `CU_FUNC_ATTRIBUTE_LOCAL_SIZE_BYTES`. It also checks field conservation, occupancy visibility, stimulus lane isolation, food decay and the 64-layer source encoding. The CLI suite covers checkpoint round trips, truncated files, extinct populations, tissue fates, controls, probes, conversation and journal artifacts. Compute Sanitizer memory, initialization and synchronization checks exercised a loaded 64-organism evolution and its snapshot. These checks establish coverage of those paths, with numerical tolerance and stochastic outcomes remaining part of the model.
