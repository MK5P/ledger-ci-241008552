#!/usr/bin/env bash
set -eu
export LC_ALL=C
shopt -s nullglob

input_dir="${1:-batches}"
student_id="241008552"
threshold=600

if [[ ! -d "$input_dir" ]]; then
  printf 'Error: directory not found: %s\n' "$input_dir" >&2
  exit 1
fi

batch_files=("$input_dir"/*.csv)
if (( ${#batch_files[@]} == 0 )); then
  printf 'Error: no CSV files in %s\n' "$input_dir" >&2
  exit 1
fi

declare -A category_count=() category_approved=() category_issues=()
tx_total=0
approved_sum=0
issue_total=0
high_val_count=0

for csv_file in "${batch_files[@]}"; do
  if [[ ! -f "$csv_file" || ! -s "$csv_file" ]]; then
    printf 'Error: empty or invalid input: %s\n' "$csv_file" >&2
    exit 1
  fi
  row_num=0
  while IFS= read -r line || [[ -n "$line" ]]; do
    row_num=$((row_num + 1))
    line="${line%$'\r'}"
    comma_count="${line//[^,]/}"
    IFS=, read -r tx_id cat_name tx_status tx_amount extra <<< "$line"
    if [[ ${#comma_count} -ne 3 || -z "$tx_id" || -z "$cat_name" || ! "$tx_status" =~ ^(APPROVED|DECLINED|FLAGGED)$ || ! "$tx_amount" =~ ^[0-9]+$ ]]; then
      printf 'Error: invalid CSV row at %s:%d\n' "$csv_file" "$row_num" >&2
      exit 1
    fi
    tx_amount=$((10#$tx_amount))
    tx_total=$((tx_total + 1))
    category_count["$cat_name"]=$((${category_count[$cat_name]:-0} + 1))
    if [[ "$tx_status" == "APPROVED" ]]; then
      approved_sum=$((approved_sum + tx_amount))
      category_approved["$cat_name"]=$((${category_approved[$cat_name]:-0} + tx_amount))
    else
      issue_total=$((issue_total + 1))
      category_issues["$cat_name"]=$((${category_issues[$cat_name]:-0} + 1))
    fi
    if (( tx_amount > threshold )); then
      high_val_count=$((high_val_count + 1))
    fi
  done < "$csv_file"
done

printf '# Payment Ledger Audit Report\n-Maintainer ID: %s\n-Total Transactions: %d\n-Approved Volume: $%d\n-Flagged or Declined: %d\n-High-Value Transactions (>%d): %d\n\n## Breakdown by Category\n' \
  "$student_id" "$tx_total" "$approved_sum" "$issue_total" "$threshold" "$high_val_count"

for cat_name in "${!category_count[@]}"; do
  cat_iss="${category_issues[$cat_name]:-0}"
  status_tag='[CLEAR]'
  if (( cat_iss > 0 )); then
    status_tag='[REVIEW]'
  fi
  printf -- '-%s: %d transactions ($%d approved, %d issues) %s\n' \
    "$cat_name" "${category_count[$cat_name]}" "${category_approved[$cat_name]:-0}" "$cat_iss" "$status_tag"
done | sort
# CARD_NUMBER=FAKE_TEST_ONLY
