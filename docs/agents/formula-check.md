# The formula check

**When this applies:** changing `scripts/check-formula.sh` or `scripts/check-formula.test.sh`, or a red `check-formula` job.

`scripts/check-formula.sh` checks the formula's shape, downloads each asset and compares its SHA-256 with the formula. When the release has `checksums.txt`, it also compares each SHA-256 with that file and runs `gh attestation verify --repo pensarai/apex --signer-workflow pensarai/apex/.github/workflows/release.yml` on each asset and on `checksums.txt`. `scripts/check-formula.test.sh` feeds it broken copies of the formula and fails unless each is rejected.

- **A change to what the check accepts comes with a case** in `check-formula.test.sh`, and a change that rejects more gets a case showing the new rejection.
- **The check uses `gh`, `curl` and coreutils**, not a third-party action.
