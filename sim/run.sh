#!/usr/bin/env bash
set -euo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
run_dir="$(mktemp -d)"
trap 'rm -rf -- "$run_dir"' EXIT
cd -- "$run_dir"

xvlog --sv "$root/rtl/aurora_reset_ctrl.v" "$root/rtl/aurora_stream_test.v" \
    "$root/sim/tb_aurora_rtl.sv"
xelab tb_aurora_rtl -s aurora_rtl
xsim aurora_rtl -runall | tee xsim-output.txt
grep -Fq 'PASS: Aurora reset sequence and AXI4-Stream generator/checker' xsim-output.txt
