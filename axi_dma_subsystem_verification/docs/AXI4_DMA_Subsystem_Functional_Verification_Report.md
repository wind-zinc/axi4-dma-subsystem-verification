# AXI4 DMA Subsystem Functional Verification Report

## Result

**The complete 32-test subsystem regression passes. All 13 functional covergroups reach 100%, with zero UVM errors/fatals and zero assertion failures in the merged report.** The regression checks the complete operation contract across two DMA channels, two external masters, shared routes, two memory targets, and software-visible completion and interrupt state.

| Evidence | Result |
|---|---|
| Regression | **32/32 PASS** |
| UVM summaries | `UVM_ERROR=0`, `UVM_FATAL=0` in every test |
| Complete simulation transcripts | No detected project SVA or AMD VIP protocol error through end of simulation |
| Functional coverage | **13/13 groups at 100.00%** |
| FSM / branch coverage | **100.00% / 100.00%** |
| Random stress | 450 DMA commands completed; both stress groups at 100% |
| Independent IRQ model in stress | 910,604 checked cycles |
| Simulator / reporter | Synopsys VCS / URG `V-2023.12-SP2` |

The [results table](regression_results.tsv) records each test's verdict, UVM severity counts, IRQ-model comparisons, and scoreboard counts where present.

## Verification contract

The DUT is `axi_dma_subsystem_core`, configured for two DMA channels, two external masters, 32-bit AXI addresses/data, 4-bit initiator IDs, 6-bit memory-side IDs, and two 64-KiB memory windows. DMA bursts contain at most 16 beats. The 32-bit AXI-Stream switch connects each read stream to its selected write engine through 32-beat wrapper FIFOs.

Expected intent, observations, and predictions remain distinct:

1. Virtual sequences publish owner, route, length, acceptance, completion, and error expectations before activity begins.
2. AMD VIP and project monitors observe register accesses, AXI traffic, route lifecycle, tags, completions, interrupts, faults, and reset.
3. A sparse byte-addressable model and scoreboard check memory contents, byte enables, ordering, completion metadata, route release, and final destination guards.
4. A separate cycle-based IRQ model checks pending/enables, counters, fault capture, IRQ outputs, and global AXI4-Lite response behavior.
5. Project SVA and VIP checkers enforce protocol rules. End checks reject unresolved expected activity, route ownership, incomplete comparisons, and hangs.

The global IRQ model checks RTL state transitions independently of the transaction scoreboard. Passive RAL prediction follows monitored AXI4-Lite accesses.

## Coverage results

The dashboard reports the merged test contributions with the checked-in hierarchy configuration and strict structural exclusions.

| Metric | Result |
|---|---:|
| Overall URG score | **96.04%** |
| Line | 99.36% |
| Condition | 93.60% |
| Toggle | 92.14% |
| FSM | 100.00% |
| Branch | 100.00% |
| Assertion, aggregate | 87.16% |
| Assertion, testbench hierarchy | 91.23% |
| Functional group | **100.00%** |

The aggregate score and testbench hierarchy score are different URG scopes: the dashboard's overall score is 96.04%, while `tb_axi_dma_core_amd_vip` reports 96.06%. Aggregate assertion coverage includes instrumented VIP/UVM package properties; coverage percentage measures activation, while failure counts establish assertion outcomes.

![Merged URG dashboard](Coverage_report.png)

### Functional model

The model contains 13 covergroups, 77 coverpoints, and 13 crosses. All 13 groups and their reported instances reach 100%.

| Covergroup | Main dimensions | Result |
|---|---|---:|
| `command_cg` | Accepted source/destination channel, length and route | 100% |
| `intent_cg` | Expected route, length, outcome, acceptance, completion and IRQ | 100% |
| `register_cg` | Block/address, operation, WSTRB and response | 100% |
| `memory_cg` | DMA0/DMA1/EXT0/EXT1, RAM0/RAM1, access and response | 100% |
| `memory_protocol_cg` | Burst, size, beats, ID, page position, strobes and protocol class | 100% |
| `route_cg` | Request, grant, release, fault, route and wait | 100% |
| `completion_cg` | Owner, result/error class and abort | 100% |
| `completion_order_cg` | Issue/completion order, reordering and pending depth | 100% |
| `irq_cg` | Pending/enables, causes, masks and channel/global IRQ | 100% |
| `fault_cg` | Manager/route fault type, source and enable | 100% |
| `reset_cg` | Assertion/deassertion, epoch and active context | 100% |
| Stress `descriptor_cg` | Channel route, RAM path, length, validation and read/write responses | 100% |
| Stress `activity_cg` | Busy channels and destination-route wait | 100% |

![Functional covergroup report](functional_groups.png)

The [functional coverage guide](functional_coverage.md) records sampling, group sizes, and the stress activity model's six legal busy/wait combinations. Functional and assertion coverage are merged with `-flex_merge union`; structural coverage follows URG's default merge behavior.

### Structural exclusions

| Object type | Directives |
|---|---:|
| Line block | 6 |
| Condition | 22 |
| Toggle | 164 |
| FSM transition | 2 |
| Branch | 2 |

`sim/cm_hier.cfg` defines structural scope. `sim/exclusions/subsystem_unreachable.el` is applied with `-excl_strict`; it addresses configured constants and reviewed unreachable structural objects. It does not waive assertion failures or functional covergroups. The [waiver rationale](AXI_DMA_Subsystem_Coverage_Waiver_Rationale.md) lists the object families and configuration dependencies.

## Concurrent stress results

The default stress configuration runs 200 randomized commands per channel, one warm-up pair, and 24 response-error pairs: 225 commands per channel and 450 in total. Concurrent workers add EXT0/EXT1 memory traffic, delay/backpressure variation, and IRQ enable/clear operations.

| Recorded observation | Result |
|---|---:|
| Completed commands, CH0 / CH1 | 225 / 225 |
| Expected error outcomes, CH0 / CH1 | 46 / 44 |
| External worker transactions, EXT0 / EXT1 | 8,845 / 9,999 |
| Simultaneous DMA busy | 25,013 cycles |
| Route waiting | 18,704 cycles |
| External transactions during DMA activity | 3,646 |
| IRQ operations | 19,572 |
| Memory-delay updates | 5,708 |
| Source / destination 4-KiB splits | 73 / 81 |
| Independent IRQ comparisons | 910,604 cycles |
| Descriptor / activity coverage | 100.00% / 100.00% |

The sequence checks completion/error counters, final destination data and guard bytes, route release, and idle/IRQ state. Activity thresholds require observed simultaneous operation, contention, external traffic during DMA activity, and boundary splitting.

## Assertions and terminal checks

The project checker defines 21 assertions and 5 cover properties per memory interface. Across MEM0 and MEM1, the report contains 42 assertion instances and 10 cover-property instances. The merged assertion report records zero failures, and all 10 project cover-property instances match.

The checks cover reset clearing; AW/W/AR/B/R payload stability; known addresses, controls, data, responses and IDs; legal sizes and burst encodings; FIXED/WRAP constraints; and INCR 4-KiB boundaries. AMD VIP supplies AXI4 and AXI4-Lite protocol checking.

The status-fault expansion scenario completes a checked 64-byte CH0 transfer after fault reset. Its transcript reports `STATUS_RECOVERY`, followed by clean scoreboard and end-of-simulation checks.

## Regression inventory

| Group | Test | Result | Verification objective |
| --- | --- | --- | --- |
| Infrastructure | `amd_axi_vip_smoke_test` | PASS | Start and exercise all five AMD VIPs, including register access and EXT0/EXT1 memory traffic. |
| Infrastructure | `dma_subsys_vip_manager_smoke_test` | PASS | Check VIP manager configuration, startup order, handles, and lifecycle. |
| Infrastructure | `dma_subsys_env_smoke_test` | PASS | Check reusable UVM environment construction, connectivity, and idle-state behavior. |
| Infrastructure | `dma_subsys_ral_smoke_test` | PASS | Check RAL frontdoor access, passive prediction, mirrors, reset values, and version values. |
| Nominal/routing | `dma_subsys_ch0_to_ch1_test` | PASS | Check the primary DMA0-driven RAM0-to-RAM1 path. |
| Nominal/routing | `dma_subsys_ch1_to_ch0_test` | PASS | Check the reverse DMA1-driven RAM1-to-RAM0 path. |
| Nominal/routing | `dma_subsys_crossbar_path_matrix_test` | PASS | Exercise every legal DMA0/DMA1 and EXT0/EXT1 path to RAM0/RAM1. |
| Nominal/routing | `dma_subsys_completion_reorder_test` | PASS | Check correlation when two channels complete out of issue order. |
| Nominal/routing | `dma_subsys_completion_order_reverse_test` | PASS | Exercise the opposite issue/completion ordering combination. |
| Nominal/routing | `dma_subsys_route_contention_test` | PASS | Check destination ownership, arbitration, wait accounting, and release. |
| Length/AXI | `dma_subsys_transfer_length_boundary_test` | PASS | Exercise software-visible length classes and boundary transitions. |
| Length/AXI | `dma_subsys_axi_burst_shape_test` | PASS | Exercise legal FIXED, INCR, and WRAP burst forms. |
| Length/AXI | `dma_subsys_toggle_value_sweep_test` | PASS | Toggle tags, lengths, addresses, and response encodings across reachable values. |
| Length/AXI | `dma_subsys_legal_extent_test` | PASS | Exercise the maximum legal 65,536-byte transfer within one RAM window. |
| Length/AXI | `dma_subsys_axi_attribute_toggle_test` | PASS | Exercise programmable external-master IDs, CACHE, PROT, and related attributes. |
| Length/AXI | `dma_subsys_bus_toggle_closure_test` | PASS | Exercise remaining reachable bus, address, and length toggles. |
| AXI-Lite | `dma_subsys_register_access_policy_test` | PASS | Check RW/RO/WO policy, WSTRB behavior, and invalid-address responses. |
| AXI-Lite | `dma_subsys_axil_protocol_timing_test` | PASS | Check AW/W independence and B/R stability under backpressure. |
| AXI-Lite | `dma_subsys_axil_condition_closure_test` | PASS | Exercise remaining reachable channel/global register and AXI-Lite conditions. |
| Error/abort | `dma_subsys_descriptor_error_test` | PASS | Check disabled, zero-length, alignment, range, overlap, busy, and route errors. |
| Error/abort | `dma_subsys_memory_response_error_test` | PASS | Check AXI read/write `SLVERR` and `DECERR` mapping into completion status. |
| Error/abort | `dma_subsys_status_fault_injection_test` | PASS | Check tag/length/status protection and manager/route fault reporting. |
| Error/abort | `dma_subsys_status_fault_expansion_test` | PASS | Expand channel, source, and encoding permutations for status faults. |
| Error/abort | `dma_subsys_abort_timing_test` | PASS | Distinguish pending-command and in-flight abort behavior. |
| Error/abort | `dma_subsys_abort_phase_matrix_test` | PASS | Cover both channel roles, multiple abort phases, and subsequent recovery. |
| IRQ/reset | `dma_subsys_irq_mask_multi_pending_test` | PASS | Check pending-cause separation, masks, channel interrupts, and global interrupt. |
| IRQ/reset | `dma_subsys_irq_status_separation_test` | PASS | Check independent completion/error/fault storage and byte-strobe-aware clearing. |
| IRQ/reset | `dma_subsys_reset_recovery_test` | PASS | Check idle and active reset, route/interrupt cleanup, and post-reset transfer reuse. |
| IRQ/reset | `dma_subsys_fsm_reset_arc_test` | PASS | Exercise reset exits from every reachable nonterminal state and legal stalled abort branches. |
| Rollover | `dma_subsys_tag_counter_rollover_test` | PASS | Exercise counter low-byte rollover and hardware-tag transitions with deterministic errors. |
| Rollover | `dma_subsys_legal_tag_rollover_test` | PASS | Exercise hardware-tag transitions using legal successful transfers. |
| Random stress | `dma_subsys_random_stress_test` | PASS | Check simultaneous DMA, external traffic, randomized latency, IRQ activity, invalid descriptors and response combinations. |


## Reproduce and inspect

From the subsystem project directory:

```bash
bash sim/run_vcs_core_amd_vip.sh
```

Retain the complete per-test logs, merged VDB, URG log, and generated HTML report. Review `dashboard.html`, `groups.html`, `tests.html`, and `asserts.html` together. The launcher prints the artifact locations.

- [Project guide](../README.md)
- [Test scenarios](AXI_DMA_Subsystem_Test_Scenarios.md)
- [Results table](regression_results.tsv)
- [Functional coverage](functional_coverage.md)
- [RTL specification](rtl_spec.md)
- [VIP dependency](amd_axi_vip_external_dependency.md)
