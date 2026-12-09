# AXI4 DMA Subsystem Functional Coverage

The merged 32-test regression reaches **100% across 13 covergroups, 77 coverpoints, and 13 crosses**. The model measures accepted operations and observed system behavior, then adds descriptor combinations and concurrency sampling in the random stress sequence.

## Inventory

| Owner | Covergroup | Coverpoints | Crosses | Result |
|---|---|---:|---:|---:|
| Environment | `command_cg` | 3 | 1 | 100% |
| Environment | `intent_cg` | 7 | 1 | 100% |
| Environment | `register_cg` | 6 | 1 | 100% |
| Environment | `memory_cg` | 4 | 2 | 100% |
| Environment | `memory_protocol_cg` | 12 | 1 | 100% |
| Environment | `route_cg` | 5 | 1 | 100% |
| Environment | `completion_cg` | 3 | 1 | 100% |
| Environment | `completion_order_cg` | 5 | 0 | 100% |
| Environment | `irq_cg` | 13 | 0 | 100% |
| Environment | `fault_cg` | 4 | 0 | 100% |
| Environment | `reset_cg` | 3 | 0 | 100% |
| Stress sequence | `descriptor_cg` | 10 | 4 | 100% |
| Stress sequence | `activity_cg` | 2 | 1 | 100% |
| **Total** | **13 groups** | **77** | **13** | **100%** |

Environment groups are defined in [`dma_subsys_coverage.svh`](../tb/uvm/env/dma_subsys_coverage.svh). The two stress groups are defined in [`dma_subsys_random_stress_vseq.svh`](../tb/uvm/env/seq_lib/dma_subsys_random_stress_vseq.svh).

![Merged functional covergroups](functional_groups.png)

## Environment sampling

| Groups | Sampling and intent |
|---|---|
| `command_cg`, `intent_cg` | Accepted commands and published expectations; route, length, acceptance and outcome |
| `register_cg` | Completed monitored AXI4-Lite transactions; block, offset, access, strobes and response |
| `memory_cg`, `memory_protocol_cg` | Adapted AMD VIP observations; initiator, memory target, response and burst attributes |
| `route_cg` | Route request/grant/release/fault events and wait accounting |
| `completion_cg`, `completion_order_cg` | Completion metadata, issue order, completion order and concurrent pending depth |
| `irq_cg`, `fault_cg`, `reset_cg` | Monitored pending/enables, causes, interrupt consistency, fault events and reset context |

Directed scenarios establish each behavior and cross, including both completion-order directions, all initiator-to-target paths, IRQ cause separation, legal maximum extent, response errors, abort phases, and reset arcs. The [test catalogue](AXI_DMA_Subsystem_Test_Scenarios.md) maps them to maintained tests.

## Stress descriptor coverage

`descriptor_cg` samples the generated descriptor classification and configured response pair for each stress operation. It covers:

- CH0/CH1 owner and destination channel, crossed as four stream routes;
- RAM0/RAM1 source and destination, crossed as four memory paths;
- lengths 0, 1, 2–3, 4, 5–63, 64, 65–4095, and 4096 bytes;
- legal, zero-length, source-misaligned, and destination-misaligned descriptors, crossed with owner;
- source and destination 4-KiB split flags; and
- read and write `OKAY`, `SLVERR`, and `DECERR`, crossed as nine response combinations.

Coverage of generated descriptor classes is paired with sequence and scoreboard checks of the resulting completion, error, and memory behavior. The default stress run combines random traffic with a warm-up and response-pair schedule to exercise the planned combinations.

## Stress activity coverage

`activity_cg` samples the busy and route-wait masks while stress activity observation is enabled. Bit 0 represents CH0 and bit 1 represents CH1.

| Busy mask | Waiting mask | Meaning |
|---|---|---|
| `00` | `00` | Both channels idle |
| `01` | `00` | CH0 active |
| `10` | `00` | CH1 active |
| `11` | `00` | Both channels active without route waiting |
| `11` | `01` | CH0 waits while CH1 holds the requested destination |
| `11` | `10` | CH1 waits while CH0 holds the requested destination |

The model applies to normal, unforced integrated stress traffic. A route waiter needs an active competing owner, so a nonzero waiting mask requires both channels busy. Both channels waiting simultaneously is outside that reachable state space.

The implementation gives `waiting=3` an explicit `illegal_bins simultaneous_wait`, and the cross marks `busy in {0,1,2}` with `waiting in {1,2}` as `illegal_bins wait_without_dual_busy`. These values are checked as illegal samples. All six legal cross bins are covered in the merged report. White-box status-fault sequences are separate scenarios and do not sample this stress activity group.

## Coverage interpretation and reproduction

The functional model is distinct from project SVA and structural coverage. The `.el` file applies to structural objects; functional groups use their declared bins and crosses. Ignored values, where present, are explicitly enumerated in the source.

```bash
bash sim/run_vcs_core_amd_vip.sh
```

Run from the subsystem project directory. The launcher includes `group` in URG metrics and uses `-flex_merge union` for functional/assertion data. Inspect one row for each of the 13 group types in `groups.html`; each group and its reported instances reach 100% in the supplied result. The [verification report](AXI4_DMA_Subsystem_Functional_Verification_Report.md) provides the complete metric summary and stress observations.
