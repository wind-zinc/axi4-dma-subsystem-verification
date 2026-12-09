# AXI4-Lite Decode-Error Response Policy

The write crossbar in `rtl/vendor/verilog_axi/axil_crossbar_wr.v` handles an unmapped write locally. Its DECERR response follows the matching W-channel handshake and remains ordered with the other responses for that source.

## Write-data and response ordering

- The error-path W-credit count records accepted write data for local decode-error commands.
- Local DECERR BVALID requires matching write-data credit.
- Source WREADY and write-routing state depend on a valid write command.
- While a local DECERR occupies the response head, downstream BREADY remains suppressed.
- Reset clears write selection, drop state, selection validity, and credit state together.

This policy supports independent AW and W arrival and multiple outstanding writes without issuing a response before its data beat or consuming another target's response. Simulation checks enforce credit bounds and valid error-routing state.

## Verification

| Test | Checked behavior |
|---|---|
| `dma_subsys_register_access_policy_test` | Legal register policy, invalid offsets, and top-level decode errors |
| `dma_subsys_axil_protocol_timing_test` | Independent AW/W timing and stable stalled B/R responses |
| `dma_subsys_axil_condition_closure_test` | Channel/global conditions, no-op writes, strobe masks, and response paths |

All three tests pass in the [32-test results](regression_results.tsv). Their scenarios are specified in the [test catalogue](AXI_DMA_Subsystem_Test_Scenarios.md).
