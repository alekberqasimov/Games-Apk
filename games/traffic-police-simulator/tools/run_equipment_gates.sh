#!/usr/bin/env bash
# Только проверка обычной игры и отдельных новых профилей. Не используем хранилище игрока.
set -euo pipefail
game=$(cd "${1:?путь игры}" && pwd)
parent=${2:-${TMPDIR:-/tmp}}
[[ -d "$parent" ]]
run=$(mktemp -d "$parent/traffic-equipment.XXXXXXXX")
bin=${EQUIPMENT_GODOT:-godot}
export TRAFFIC_QA_PROFILE=isolated
run_case() {
  local title=$1 profile=$2 script=$3 expected=$4; shift 4
  mkdir -p "$run/$profile"
  local args=(--headless --path "$game" --script "res://tools/$script.gd")
  if (($#)); then args+=(-- "$@"); fi
  XDG_DATA_HOME="$run/$profile" timeout 145 "$bin" "${args[@]}" > "$run/$title.log" 2>&1 || { cat "$run/$title.log"; return 1; }
  if grep -E 'SCRIPT ERROR|^ERROR:|BLACKBOX_FAIL|EQUIPMENT_API_FAIL|failures=[1-9]' "$run/$title.log"; then return 1; fi
  grep -E "$expected" "$run/$title.log"
}
run_case items items weapon_step1_smoke '^WEAPON_STEP1_OK .*resources=5'
run_case starter starter weapon_step1_smoke '^WEAPON_STEP1_DEMO_OK' demo
export TP_GEAR_QA_ROOT="$run/.qa_userdata"
run_case economy .qa_userdata equipment_economy_native '^EQUIPMENT_ECONOMY_NATIVE .*failures=0'
run_case economy_restart .qa_userdata equipment_economy_native '^EQUIPMENT_ECONOMY_FRESH_PROCESS .*failures=0' --reload
unset TP_GEAR_QA_ROOT
run_case play play equipment_integrated_blackbox '^EQUIPMENT_INTEGRATED_BLACKBOX_OK .*native_godot=true'
run_case restart play equipment_integrated_blackbox '^EQUIPMENT_INTEGRATED_BLACKBOX_OK .*native_godot=true' restart
run_case api api equipment_public_api_blackbox '^EQUIPMENT_PUBLIC_API_OK .*authentic_boot=true'
run_case autosave autosave equipment_autosave_blackbox '^EQUIPMENT_INTEGRATED_BLACKBOX_OK .*native_godot=true'
run_case areas areas equipment_active_layout_blackbox '^EQUIPMENT_ACTIVE_LAYOUT poses=16 all_icons=6 min_gap='
run_case empty_street empty_street equipment_empty_street_blackbox '^EQUIPMENT_INTEGRATED_BLACKBOX_OK .*native_godot=true'
run_case storefront storefront weapon_storefront_native '^EQUIPMENT_INTEGRATED_BLACKBOX_OK .*native_godot=true'
run_case storefront_restart storefront weapon_storefront_native '^EQUIPMENT_INTEGRATED_BLACKBOX_OK .*native_godot=true' restart
run_case city_conflict city_conflict city_conflict_native '^CITY_CONFLICT_QA_OK checks=14 '
run_case city_conflict_leave city_conflict_leave city_conflict_native '^CITY_CONFLICT_QA_OK checks=9 ' leave
run_case city_conflict_fx city_conflict_fx city_conflict_fx_native '^CITY_CONFLICT_QA_OK checks=18 '
echo EQUIPMENT_ALL_GATES_OK
