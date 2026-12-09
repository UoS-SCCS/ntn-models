#!/usr/bin/env bash
# Reproduce every result reported in the paper.
#   ./run_all.sh            prove all theories, write results/, compare with
#                           expected_results.txt
#   ./run_all.sh C_split_mme.spthy ...   only the given theories
# Requires: tamarin-prover (tested with 1.10.0) and maude on PATH.
set -u
export LANG=C.UTF-8 LC_ALL=C.UTF-8
cd "$(dirname "$0")"
mkdir -p results
theories=("$@")
if [ ${#theories[@]} -eq 0 ]; then
  theories=(A_ground_aka.spthy B_token_assisted.spthy C_split_mme.spthy
            D_onboard_iops.spthy E_onboard_fullk.spthy
            B_token_insider.spthy C_split_mme_satbind.spthy
            C_split_mme_feeder.spthy D_onboard_iops_fullstate.spthy
            E_onboard_fullk_fullstate.spthy BC_composed.spthy)
fi
: > results/SUMMARY.txt
for f in "${theories[@]}"; do
  name="${f%.spthy}"
  echo ">> $name"
  tamarin-prover --prove "$f" 2>&1 \
    | sed -n '/summary of summaries/,$p' > "results/$name.txt"
  grep -E '\((exists-trace|all-traces)\):' "results/$name.txt" \
    | sed -E "s/^ *([A-Za-z0-9_]+) \((exists-trace|all-traces)\): (verified|falsified).*/$name \1 \3/" \
    >> results/SUMMARY.txt
done
echo
echo "lemmas checked: $(wc -l < results/SUMMARY.txt)"
if [ $# -eq 0 ]; then
  if diff <(sort expected_results.txt) <(sort results/SUMMARY.txt) > results/DIFF.txt; then
    echo "all results match expected_results.txt"
    rm -f results/DIFF.txt
  else
    echo "MISMATCH with expected_results.txt (see results/DIFF.txt)"; exit 1
  fi
fi
