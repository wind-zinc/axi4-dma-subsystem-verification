# AXI DMA Subsystem Verification

SystemVerilog/UVM verification environment for a dual-channel AXI4 DMA subsystem. The DUT combines two DMA channels, two external AXI masters, two memory targets, AXI-Lite control registers, AXI-Stream routing, completion tracking, and interrupt/status logic.

See the [RTL specification](docs/rtl_spec.md) for architecture and register behavior.

## Verification Status

All 32 tests pass with Synopsys VCS/URG `V-2023.12-SP2`, including the multi-master random stress test. The 13 functional covergroups reach 100%.

| Metric | Result |
| --- | ---: |
| Regression | 32/32 PASS |
| Overall coverage score | 96.04% |
| Line | 99.36% |
| Condition | 93.60% |
| Toggle | 92.14% |
| FSM | 100.00% |
| Branch | 100.00% |
| Assertion, testbench hierarchy | 91.23% |
| Assertion, aggregate | 87.16% |
| Functional covergroups | 100.00% |

See the [functional verification report](docs/AXI4_DMA_Subsystem_Functional_Verification_Report.md) for results and the [coverage waiver rationale](docs/AXI_DMA_Subsystem_Coverage_Waiver_Rationale.md) for reviewed structural exclusions.

All tests report `UVM_ERROR=0` and `UVM_FATAL=0`, with no project SVA or AMD VIP protocol errors. The aggregate assertion value includes VIP/UVM packages; the merged assertion report records zero failures.

![Subsystem coverage dashboard](docs/images/Coverage_report.png)

The [32-test results table](docs/regression_results.tsv) lists each test and its simulation counts.

## RTL Architecture

![Dual-channel subsystem architecture](docs/images/subsystem_architecture.svg)

The testbench instantiates `axi_dma_subsystem_core`. EXT0 and EXT1 are external AXI masters; MEM0 and MEM1 VIPs provide the two 64-KiB memory targets. The route controller manages destination ownership, and stream `TDEST` selects the write engine through the 2-to-2 switch.

| Address space | Range |
|---|---|
| RAM0 | `0x0000_0000` to `0x0000_FFFF` |
| RAM1 | `0x1000_0000` to `0x1000_FFFF` |
| AXI4-Lite CH0 | `0x0000_0000` to `0x0000_0FFF` |
| AXI4-Lite CH1 | `0x0000_1000` to `0x0000_1FFF` |
| AXI4-Lite GLOBAL | `0x0000_2000` to `0x0000_2FFF` |

## Repository Layout

```text
axi_dma_subsystem_verification/
|-- rtl/                         RTL and vendored AXI/AXI-Stream components
|-- tb/
|   |-- tb_axi_dma_core_amd_vip.sv
|   |-- sva/                     Project protocol assertions
|   |-- unit/                    Standalone IRQ model/controller tests
|   `-- uvm/                     Agents, environment, RAL, sequences, and tests
|-- sim/
|   |-- run_core_amd_vip.f       VCS source list
|   |-- run_vcs_core_amd_vip.sh  Compile, test, merge, and URG launcher
|   |-- run_irq_model_checks.sh Standalone IRQ and checker-mutation regression
|   |-- run_random_stress.sh    Compile-once multi-seed stress regression
|   |-- cm_hier.cfg              Coverage hierarchy configuration
|   `-- exclusions/              Reviewed structural exclusions
`-- docs/
    |-- images/                   Coverage screenshots and architecture
    |   |-- Coverage_report.png
    |   |-- functional_groups.png
    |   `-- subsystem_architecture.svg
    |-- rtl_spec.md
    |-- AXI_DMA_Subsystem_Test_Scenarios.md
    |-- functional_coverage.md
    |-- AXI4_DMA_Subsystem_Functional_Verification_Report.md
    |-- regression_results.tsv
    |-- AXI_DMA_Subsystem_Coverage_Waiver_Rationale.md
    |-- amd_axi_vip_external_dependency.md
    `-- RTL_fix_intro.md
```

## Requirements

- Linux or a compatible Bash environment
- Synopsys VCS and URG `V-2023.12-SP2`
- UVM 1.2
- AMD/Xilinx AXI VIP generated with Vivado 2022.2

The generated VIP tree is selected with `AXI_VIP_HOME`. Its required layout is described in [docs/amd_axi_vip_external_dependency.md](docs/amd_axi_vip_external_dependency.md).

## Running the Verification Environment

Run commands from the `sim` directory:

### Full regression

```bash
cd sim
bash run_vcs_core_amd_vip.sh
```

The launcher compiles once, runs all 32 tests, keeps per-test logs, merges coverage, and runs URG. The main suite includes one random stress run.

| Output | Default path under the project |
|---|---|
| Per-test logs | `build/vcs_core_amd_vip/regression/<timestamp>/logs/` |
| Merged VDB | `build/vcs_core_amd_vip/coverage/regression_<timestamp>.vdb` |
| URG report | `build/vcs_core_amd_vip/coverage/urg_regression_<timestamp>/` |
| URG log | Beside the report directory, with `.log` suffix |

### Standalone IRQ model regression

```bash
bash run_irq_model_checks.sh
```

This standalone VCS flow runs directed and randomized IRQ controller traffic with three seeds, followed by five checker-mutation cases. The mutations pass when the independent model detects the expected mismatch.

### One test

```bash
bash run_vcs_core_amd_vip.sh +UVM_TESTNAME=dma_subsys_ch0_to_ch1_test
```

### Random stress

```bash
bash run_random_stress.sh
```

The default seeds are `17 81 2026 4096 65537`. Each seed runs 450 DMA commands, concurrent EXT0/EXT1 traffic, randomized memory backpressure and latency, IRQ mask/clear activity, invalid descriptors, and all nine OKAY/SLVERR/DECERR read/write combinations. The test checks data and destination guards, command/completion/error counters, route release, and independent IRQ state. Activity counters require observed dual-channel operation, route contention, external traffic during DMA activity, and 4-KiB splits.

```bash
STRESS_SEEDS="17 81 2026" bash run_random_stress.sh \
  +STRESS_DMA_PER_CH=500 +STRESS_ERROR_PAIRS=64

COVERAGE=1 STRESS_SEEDS="17 81 2026" bash run_random_stress.sh
```

The launcher compiles once, records per-seed logs and `results.tsv`, and returns failure if any seed fails. Set `COVERAGE=1` to collect the seed runs in a cumulative VDB and generate a final URG report. The default is `COVERAGE=0`. A single seed can also be run with `run_vcs_core_amd_vip.sh +UVM_TESTNAME=dma_subsys_random_stress_test +ntb_random_seed=17`.

Stress logs and `results.tsv` are written under `build/vcs_random_stress/runs/<timestamp>/`; coverage runs also keep `coverage.vdb`, `urg/`, and `urg.log` there.

### URG from an existing coverage database

```bash
COV_DIR=/absolute/path/to/regression_timestamp.vdb \
URG_ONLY=1 \
bash run_vcs_core_amd_vip.sh +UVM_TESTNAME=amd_axi_vip_smoke_test
```

The launcher uses `-flex_merge union` for functional and assertion data. `URG_FLEX_MERGE=none` selects native merging.

### Coverage without the exclusion file

```bash
COVERAGE_EL= bash run_vcs_core_amd_vip.sh
```

## Verification Environment

The environment uses five AMD AXI VIP agents:

| Agent | Mode | Role |
| --- | --- | --- |
| AXI-Lite CPU | Master | Register access and AXI-Lite timing |
| EXT0, EXT1 | AXI4 masters | External traffic, path contention, burst types, and attributes |
| MEM0, MEM1 | AXI4 slaves | Memory data, latency, backpressure, and response injection |

The main checking components are:

- an independent sparse byte-addressable reference memory;
- an end-to-end scoreboard for commands, routes, AXI traffic, completions, registers, and interrupts;
- an independent cycle-based IRQ state model for pending/enables, counters, fault capture, IRQ outputs, and global AXI-Lite responses;
- a UVM RAL model with passive bus prediction;
- project SVA bound to both memory-side AXI interfaces;
- AMD VIP protocol checking; and
- 13 functional covergroups: 11 environment groups plus descriptor and activity groups in random stress, totaling 77 coverpoints and 13 crosses.

## Tests and Coverage

The regression covers environment startup, RAL access, bidirectional transfers, all legal crossbar paths, completion ordering, route contention, transfer-length boundaries, AXI burst forms and attributes, AXI-Lite policy and timing, descriptor rejection, response errors, internal faults, abort behavior, interrupt masking, reset recovery, tag/counter rollover, and sustained randomized multi-master traffic.

- [Test scenarios](docs/AXI_DMA_Subsystem_Test_Scenarios.md) — all 32 tests, including random stress.
- [Functional coverage guide](docs/functional_coverage.md) — group inventory, sampling, and the six legal busy/wait combinations.
- [Functional verification report](docs/AXI4_DMA_Subsystem_Functional_Verification_Report.md)
- [Coverage waiver rationale](docs/AXI_DMA_Subsystem_Coverage_Waiver_Rationale.md)
- [Coverage dashboard](docs/images/Coverage_report.png)

![All 13 functional covergroups](docs/images/functional_groups.png)

## Adding a Test

1. Add a virtual sequence under `tb/uvm/env/seq_lib/`.
2. Include it from `tb/uvm/env/dma_subsys_env_pkg.sv`.
3. Add a concrete test under `tb/uvm/tests/`.
4. Add the test source to `sim/run_core_amd_vip.f`.
5. Add the test name to `regression_tests` in `sim/run_vcs_core_amd_vip.sh`.
6. Publish the expected scoreboard intent before starting DUT activity.
7. Run the new test, the related scenario group, and the full regression.

For a new coverage item, define its sampling event and legal value space, then add or extend a scenario that exercises it.

## Documentation

| Document | Contents |
| --- | --- |
| [RTL specification](docs/rtl_spec.md) | Architecture, interfaces, configuration, registers, data flow, state machines, errors, interrupts, and reset. |
| [Test scenarios](docs/AXI_DMA_Subsystem_Test_Scenarios.md) | Stimulus, checks, and pass criteria for all maintained tests. |
| [Verification report](docs/AXI4_DMA_Subsystem_Functional_Verification_Report.md) | Regression, coverage, assertion, and scoreboard results. |
| [Functional coverage guide](docs/functional_coverage.md) | Groups, sampling, crosses, and legal stress states. |
| [Coverage waiver rationale](docs/AXI_DMA_Subsystem_Coverage_Waiver_Rationale.md) | Structural exclusion inventory and reachability analysis. |
| [AMD AXI VIP dependency](docs/amd_axi_vip_external_dependency.md) | Generated VIP layout, interfaces, and launcher configuration. |
| [AXI-Lite decode response](docs/RTL_fix_intro.md) | Write-data credit and DECERR response ordering. |

## License

See the repository-level license and the notices retained in vendored source files.
