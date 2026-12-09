#!/usr/bin/env bash
set -euo pipefail

project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
launcher="${project_root}/sim/run_vcs_core_amd_vip.sh"
test_name="dma_subsys_status_fault_expansion_test"
build_dir="${VCS_BUILD_DIR:-${project_root}/build/vcs_status_fault_expansion_check}"
run_stamp="${RUN_STAMP_OVERRIDE:-$(date +%Y%m%d_%H%M%S)}"
run_dir="${EOS_CHECK_DIR:-${build_dir}/runs/${run_stamp}}"
seed_text="${SEED:-2026}"

if (( $# != 0 )); then
  echo "ERROR: this check takes no arguments; use SEED to select a seed." >&2
  exit 2
fi
if [[ ! "${seed_text}" =~ ^[0-9]+$ ]] || (( ${#seed_text} > 10 )); then
  echo "ERROR: invalid random seed '${seed_text}'." >&2
  exit 2
fi
seed=$((10#${seed_text}))
if (( seed < 1 || seed > 4294967295 )); then
  echo "ERROR: SEED must be in [1, 4294967295]." >&2
  exit 2
fi

mkdir -p "${run_dir}"
sim_log="${run_dir}/simulation.log"
result_file="${run_dir}/results.tsv"
printf 'test\tseed\tstatus\tlog\n' > "${result_file}"

status=0
if VCS_BUILD_DIR="${build_dir}" COVERAGE=0 SKIP_URG=1 \
   COMPILE_ONLY=0 REUSE_COMPILED_SIMV=0 URG_ONLY=0 \
   SIM_LOG="${sim_log}" \
   bash "${launcher}" "+UVM_TESTNAME=${test_name}" "+ntb_random_seed=${seed}" \
     2>&1 | tee "${run_dir}/run.log"; then
  if [[ ! -f "${sim_log}" ]] ||
     ! grep -Fq '[STATUS_RECOVERY] CH0 completed a checked 64-byte transfer after fault reset' "${sim_log}"; then
    echo "ERROR: post-fault recovery evidence is missing; see ${sim_log}" >&2
    status=4
  fi
else
  status="$?"
fi

if (( status == 0 )); then
  printf '%s\t%s\tPASS\t%s\n' "${test_name}" "${seed}" "${sim_log}" >> "${result_file}"
  echo "STATUS FAULT EXPANSION CHECK PASS"
else
  printf '%s\t%s\tFAIL(%s)\t%s\n' "${test_name}" "${seed}" "${status}" "${sim_log}" >> "${result_file}"
  echo "STATUS FAULT EXPANSION CHECK FAIL (status ${status})" >&2
fi
echo "Simulation log: ${sim_log}"
echo "Results:        ${result_file}"
exit "${status}"
