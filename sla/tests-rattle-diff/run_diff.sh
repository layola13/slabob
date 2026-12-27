#!/bin/bash
# SLA demo -> Rattle 差分: exit/stdout/编译时间(3次中位)/产物大小
# Rattle 一律 --unproved, 不查证明。用法: SLA=/path/main.exe RAT=/path/rattle ./run_diff.sh
set -u
cd "$(dirname "$0")"
SLA="${SLA:-$HOME/workspace/goals/goal/hidden_files/bu-slabuild-20261224/_build/default/bin/main.exe}"
RAT="${RAT:-$HOME/workspace/goals/goal/hidden_files/slabob-exp/rattle-oracle/rattle}"
OUT="$(mktemp -d)"
median3() { printf '%s\n' "$@" | sort -n | sed -n 2p; }
for sla in d*.sla; do
  name="${sla%.sla}"; rt="$name.rt"
  # SLA
  times=""; ok=1
  for i in 1 2 3; do
    t0=$(date +%s%N); "$SLA" build "$sla" -o "$OUT/$name-sla" >"$OUT/log" 2>&1 || ok=0
    t1=$(date +%s%N); times="$times $(( (t1-t0)/1000000 ))"
  done
  if [ $ok = 1 ]; then
    stdout=$("$OUT/$name-sla" 2>&1); ec=$?; sz=$(stat -c%s "$OUT/$name-sla")
    sla_res="exit=$ec stdout=[${stdout}] $(median3 $times)ms ${sz}B"
  else sla_res="BUILD_FAIL $(head -1 "$OUT/log")"; fi
  # Rattle
  times=""; ok=1
  for i in 1 2 3; do
    t0=$(date +%s%N); "$RAT" build "$name=$rt" --crate-name "$name" --output "$OUT/$name-rat" --unproved >"$OUT/log" 2>&1 || ok=0
    t1=$(date +%s%N); times="$times $(( (t1-t0)/1000000 ))"
  done
  if [ $ok = 1 ]; then
    stdout=$("$OUT/$name-rat" 2>&1); ec=$?; sz=$(stat -c%s "$OUT/$name-rat")
    rat_res="exit=$ec stdout=[${stdout}] $(median3 $times)ms ${sz}B"
  else rat_res="BUILD_FAIL $(grep -m1 '^error' "$OUT/log")"; fi
  echo "| $name | $sla_res | $rat_res |"
done
rm -rf "$OUT"
