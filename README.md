# Payment Ledger CI — Mark Peter Tharwat Shafik (241008552)

Run the validation gate and report generator in Git Bash from the repository root:

```bash
bash scripts/check_ledger.sh
bash scripts/generate_ledger.sh batches > REPORT.md
```

The high-value threshold is calculated from Student ID `241008552` (last digit `2`):
`500 + (2 × 50) = 600`.

The five-row sample fixture matches `tests/expected_output.txt` byte-for-byte:
5 transactions, $2,300 approved volume, 2 issues, and 4 transactions strictly above $600.
All CSV records are synthetic.

## GitHub Workflow Checklist

1. Create a public repository (`ledger-ci-241008552`) and push `main` first with the
   starter workflow so GitHub registers the `ledger-ci-gate` status check.
2. Enable a branch ruleset (`Protect Main`) on the default branch requiring pull
   requests (0 approvals), the `ledger-ci-gate` status check, and an up-to-date
   branch, with no bypass actors.
3. Push `feature/build-pipeline` and open PR #1 into `main`. Confirm the green check,
   Markdown Job Summary, and `payment-ledger-report` artifact, then merge.
4. Pull the updated `main` and create `feature/test-ci-gate`. Introduce the two
   fictional defects from the assignment brief, open PR #2, verify the red check
   blocks merging, and save the failing run URL.
5. Fix both defects, append the valid `TX2006` row, wait for the green check on PR #2,
   and merge. Verify the final `main` run summary and downloadable artifact.
