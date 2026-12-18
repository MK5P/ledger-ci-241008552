#!/usr/bin/env bash
set -u
export LC_ALL=C
shopt -s nullglob
cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." || exit 1

error_count=0

report_fail() {
  printf '[FAIL] %s\n' "$1" >&2
  error_count=$((error_count + 1))
}

verify_structure() {
  local folder start_err=$error_count
  for folder in batches scripts tests/sample_batches; do
    [[ -d "$folder" ]] || report_fail "Missing required directory: $folder"
  done
  [[ -f tests/expected_output.txt ]] || report_fail 'Missing tests/expected_output.txt'
  if (( error_count == start_err )); then
    echo '[PASS] Structure'
  fi
}

verify_scripts() {
  local sh_file header start_err=$error_count
  local -a sh_files=(scripts/*.sh)
  if (( ${#sh_files[@]} == 0 )); then
    report_fail 'No Bash scripts found'
    return
  fi
  for sh_file in "${sh_files[@]}"; do
    header=''
    IFS= read -r header < "$sh_file" || :
    [[ "$header" == '#!/usr/bin/env bash' || "$header" == '#!/bin/bash' ]] || report_fail "Invalid shebang: $sh_file"
    [[ -x "$sh_file" ]] || report_fail "Not executable: $sh_file"
    bash -n "$sh_file" || report_fail "Bash syntax error: $sh_file"
  done
  if (( error_count == start_err )); then
    echo '[PASS] Bash hygiene and syntax'
  fi
}

verify_secrets() {
  local hits rc
  hits=$(grep -rnEo --exclude='check_ledger.sh' 'CARD_NUMBER=|CVV=|SECRET_KEY=' batches/ scripts/)
  rc=$?
  case "$rc" in
    0)
      report_fail 'Forbidden credential marker detected (values omitted)'
      printf '%s\n' "$hits" >&2
      ;;
    1) echo '[PASS] Secret scan' ;;
    *) report_fail 'Secret scan could not read the inputs' ;;
  esac
}

verify_batches() {
  local csv_path line tx_id cat_name tx_status tx_amount extra comma_count line_no start_err=$error_count
  local -a csv_list=(batches/*.csv)
  if (( ${#csv_list[@]} == 0 )); then
    report_fail 'No batch CSV files found'
    return
  fi
  for csv_path in "${csv_list[@]}"; do
    if [[ ! -f "$csv_path" || ! -s "$csv_path" ]]; then
      report_fail "Empty or invalid batch: $csv_path"
      continue
    fi
    line_no=0
    while IFS= read -r line || [[ -n "$line" ]]; do
      line_no=$((line_no + 1))
      line="${line%$'\r'}"
      comma_count="${line//[^,]/}"
      IFS=, read -r tx_id cat_name tx_status tx_amount extra <<< "$line"
      if [[ ${#comma_count} -ne 3 || -z "$tx_id" || -z "$cat_name" || ! "$tx_status" =~ ^(APPROVED|DECLINED|FLAGGED)$ || ! "$tx_amount" =~ ^[0-9]+$ ]]; then
        report_fail "Invalid CSV row: $csv_path:$line_no (expected four fields, valid status and integer amount)"
      fi
    done < "$csv_path"
  done
  if (( error_count == start_err )); then
    echo '[PASS] Batch CSV schema'
  fi
}

verify_functional_test() {
  local tmp_out
  tmp_out=$(mktemp) || { report_fail 'Could not create temporary report file'; return; }
  if bash scripts/generate_ledger.sh tests/sample_batches > "$tmp_out" && diff -u "$tmp_out" tests/expected_output.txt; then
    echo '[PASS] Functional test (exact report match)'
  else
    report_fail 'Sample report differs from expected output or could not be generated'
  fi
  rm -f -- "$tmp_out"
}

verify_structure
verify_scripts
verify_secrets
verify_batches
verify_functional_test

if (( error_count == 0 )); then
  echo 'RESULT: ALL CHECKS PASSED!'
  exit 0
fi
printf 'RESULT: %d CHECK(S) FAILED!\n' "$error_count" >&2
exit 1
