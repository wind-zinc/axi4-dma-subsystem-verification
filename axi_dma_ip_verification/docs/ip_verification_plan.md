# AXI4 DMA IP Verification Plan

The verification target is `axi_dma_ip`: an AXI4-Lite-programmed, queued memory-to-memory DMA with an internal AXI4-Stream FIFO. Verification establishes a complete contract from descriptor programming and admission to byte-level memory effects, completion metadata, queue/counter state, and IRQ.

The maintained regression contains 28 tests. Seven functional covergroups measure 43 coverpoints and 7 crosses; 30 assertions and 19 cover properties check protocol and internal behavior. The [test catalogue](case.md) and [coverage guide](coverage_point_introduction.md) provide the executable scenario and bin inventories.

## Configuration

| Item | Verified configuration |
|---|---|
| AXI4-Lite address / data | 8 / 32 bits |
| AXI4 address / data / ID | 16 / 32 / 8 bits |
| Maximum burst | 16 beats |
| Descriptor length / tag | 20 / 8 bits |
| AXI4-Stream width / FIFO | 32 bits / 16 entries |
| Request / completion FIFO | 4 / 4 entries |
| Verification memory / clock | 64 KiB / 100 MHz |
| `ENABLE_UNALIGNED` / `ENABLE_SG` | `0` / `0` |

Source and destination share one AXI address space. Accepted descriptors execute one at a time in order, while later requests may queue. Completion is committed after both terminal DMA status channels return. The configured admission policy accepts aligned, non-overlapping ranges, including sub-beat lengths.

## Requirement-to-check mapping

| Requirement | Stimulus | Checking and evidence |
|---|---|---|
| Register programming and prediction | RAL smoke, WSTRB, access policy, RO protection, command no-op | Monitored AXI4-Lite transactions, RAL prediction, readback, command/counter checks |
| Descriptor admission | Invalid descriptor, alignment/range/overlap rejection | Rejection sticky state, unchanged accepted count, no unintended DMA activity |
| Transfer integrity | Random/RAL smoke, length sweep, sub-beat tags | Independent source snapshot, AXI write-byte comparisons, completion tag/length |
| Boundary splitting | Source/destination 4-KiB matrix | AXI addresses, burst ranges, beat size, data and 4-KiB SVA |
| Request/completion queues | Queue saturation, intermediate occupancy, empty pop/read | FIFO bounds, occupancy reads, in-order metadata and sticky status |
| Backpressure and outstanding requests | AXI backpressure, outstanding, write-engine corners | Stable stalled payloads, accepted burst accounting, forward progress and final data |
| Error responses | Read/write SLVERR and DECERR | Address-selected injection hit and expected completion error encoding |
| IRQ lifecycle | Disabled/enabled IRQ, completion production and pop | Level-sensitive relation to enable and pending completion, rise/fall coverage |
| Reset and reuse | Active reset, SVA activation | Reset state, discarded active work, cleared queues/counters/IRQ and subsequent clean transfer |
| Internal corner activation | SVA activation and write-engine corners | Simulation-only hooks, assertion/cover-property activation and scenario checks |

## Independent prediction and observation

The AXI4-Lite monitor reconstructs programming transactions and feeds a passive `uvm_reg_predictor`. A byte-addressable reference memory starts with the same deterministic contents as the AXI RAM. At descriptor start, the scoreboard snapshots the expected source bytes, then checks accepted writes at `WSTRB` byte-lane granularity and updates expected memory for later descriptors.

The scoreboard checks AR/AW ranges, burst type and size, `WLAST`, destination bytes, completion metadata, and outstanding activity. Error-response sequences check the expected status encoding and injection hit. The AXI memory proxy controls individual channel stalls, queued address requests, and address-selected response errors without deriving expected data from the DUT's implementation.

## Assertions and functional coverage

| Checker | Assertions | Cover properties | Contract |
|---|---:|---:|---|
| `axi_dma_axil_sva` | 5 | 5 | AXI4-Lite stability under stall |
| `axi_dma_bus_sva` | 14 | 6 | AXI payload stability, legal bursts/sizes, known values and 4-KiB rules |
| `axi_dma_internal_sva` | 11 | 8 | Descriptor/stream/completion stability, FIFO bounds, counters, IRQ and reset |
| **Total** | **30** | **19** | |

Functional groups cover AXI4-Lite access, descriptors, IRQ, manager status, queue levels, completions, and outstanding read/write bursts. Each group has defined sampling and legal bins in the [coverage guide](coverage_point_introduction.md). Structural scope and exclusions are configured by `sim/cm_hier_final.cfg`, `sim/cm_assert_hier.cfg`, and `sim/exclusions/final_cond.el`.

## Execution and completion criteria

```bash
bash sim/run_regression.sh
```

Run from the IP project directory. The launcher compiles once, runs all 28 tests with incrementing seeds, retains per-test logs, and produces a merged VDB and URG report. A focused test can be selected with `TEST=<test_name> SEED=<seed> bash sim/run.sh`.

Completion review requires every scheduled test to pass its explicit checks, no unexpected UVM/SVA/protocol failure, reconciled scoreboard activity, functional-bin coverage, assertion activation, and reviewed structural coverage for the configured feature set. Retain logs, the VDB, and the HTML report together.

The recorded results are **28/28 PASS**, **100% functional coverage**, **100% assertion coverage**, and **96.76% overall URG score**. The [verification report](AXI4_DMA_UVM_Functional_Verification_Report.pdf) preserves the coverage dashboard and the verification conclusions.

## Configuration changes

Changes to widths, FIFO depths, burst limits, memory size, alignment policy, descriptor validation, or hierarchy require review of constraints, expected results, coverage bins, assertions, and exclusion applicability. Parameterized configurations use their own regression evidence.
