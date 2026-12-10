# AMD AXI VIP External Dependency

Generate the AMD AXI VIP sources locally with a licensed Vivado 2022.2 installation.

Set `AXI_VIP_HOME` to the exported source bundle. The default used by
`sim/run_vcs_core_amd_vip.sh` is:

```text
$HOME/Desktop/verify_study/vip
```

The bundle must contain the following paths:

```text
vendor/xilinx_vip/hdl/axi_vip_pkg.sv
ipstatic/hdl/axi_vip_v1_1_vl_rfs.sv
generated/axil_cpu_vip/sim/axil_cpu_vip_pkg.sv
generated/ext_m0_vip/sim/ext_m0_vip_pkg.sv
generated/ext_m1_vip/sim/ext_m1_vip_pkg.sv
generated/mem0_vip/sim/mem0_vip_pkg.sv
generated/mem1_vip/sim/mem1_vip_pkg.sv
```

The five generated instances are fixed by the static test top:

| Instance | Mode | Address/Data/ID width |
| --- | --- | --- |
| `axil_cpu_vip` | AXI4-Lite master | 32 / 32 / 0 |
| `ext_m0_vip`, `ext_m1_vip` | AXI4 masters | 32 / 32 / 4 |
| `mem0_vip`, `mem1_vip` | AXI4 slaves | 32 / 32 / 6 |

The launcher compiles `sim/run_core_amd_vip.f`.
Run the 32-test regression and generate the merged URG report.

```bash
bash sim/run_vcs_core_amd_vip.sh
```

Run the VIP smoke test.

```bash
bash sim/run_vcs_core_amd_vip.sh +UVM_TESTNAME=amd_axi_vip_smoke_test
```

The smoke test starts all five VIP agents, reads both AXI-Lite channel windows,
then performs independent write/readback operations through `ext_m0 -> mem0`
and `ext_m1 -> mem1`.

Compile and elaborate the testbench.

```bash
COMPILE_ONLY=1 bash sim/run_vcs_core_amd_vip.sh
```

Run `simv` through the launcher so it selects the UVM test and starts the VIP agents. Inactive agents can leave outputs at `X` after reset and trigger a protocol fatal.

A passing smoke run reports `AMD_AXI_VIP_SMOKE`, `UVM_ERROR=0`, and `UVM_FATAL=0`.
