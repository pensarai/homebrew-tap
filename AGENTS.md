# AGENTS.md

Instructions for coding agents working in this repo. `CLAUDE.md` is a symlink to this file, so add a rule here once.

What the tap is and how users install from it are in [`README.md`](README.md).

## Repo contract

The facts shared skills and agents read to work in this repo.

| Key        | Value                                                                                                                       |
| ---------- | --------------------------------------------------------------------------------------------------------------------------- |
| Trunk      | `main`, the default branch                                                                                                  |
| Bootstrap  | None. The checks need `bash`, `curl`, `gh` (authenticated) and `sha256sum` or `shasum`                                      |
| Validation | As in CI: `scripts/check-formula.sh`, `scripts/check-formula.test.sh`, `shellcheck scripts/*.sh`, `zizmor --pedantic .`     |
| Worktrees  | `../homebrew-tap-worktrees/<branch>` beside the main checkout, with each `/` in the branch name replaced by `-`              |

## Non-negotiables

|                                                                                                                                                                                                                     |                                                    |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------- |
| **`Formula/apex.rb` is written by apex's release workflow**, never by hand. To change the formula, change the template in the `homebrew` job of `pensarai/apex` `.github/workflows/release.yml`.                   | [README](README.md#maintaining-this-tap)           |
| **The `check-formula` job must pass.** Every `url` is `https://github.com/pensarai/apex/releases/download/v<version>/<asset>`, each followed by its `sha256`, and nothing else in the formula downloads or names a URL. | [The formula check](#the-formula-check)            |
| **Never weaken the check to get it green.** A failure means the formula does not match apex's release: fix the release or the formula's source, or ask.                                                            | [The formula check](#the-formula-check)            |
| **Actions pinned to a full commit SHA, jobs least-privilege**; `zizmor --pedantic` enforces it.                                                                                                                     | [GitHub Actions](#github-actions)                  |

## The formula check

`scripts/check-formula.sh` checks the formula's shape, downloads each asset and compares its SHA-256 with the formula. When the release has `checksums.txt`, it also compares each SHA-256 with that file and runs `gh attestation verify --repo pensarai/apex --signer-workflow pensarai/apex/.github/workflows/release.yml` on each asset and on `checksums.txt`. `scripts/check-formula.test.sh` feeds it broken copies of the formula and fails unless each is rejected.

- **A change to what the check accepts comes with a case** in `check-formula.test.sh`, and a change that rejects more gets a case showing the new rejection.
- **The check uses `gh`, `curl` and coreutils**, not a third-party action.

## GitHub Actions

- **Actions are pinned to a full commit SHA with the full version in a comment**: `uses: owner/repo@<40-character SHA> # v4.4.0`, GitHub's own `actions/*` included. Find the SHA with `gh api repos/<owner>/<repo>/git/ref/tags/<tag> --jq .object` (follow a `tag` object to its commit).
- **Permissions start empty.** Every workflow sets `permissions: {}`, and each job lists only what it uses. A write, `id-token` or non-`contents` grant carries a comment saying what needs it.
- **Checkouts set `persist-credentials: false`.**
- **Expressions never go inside a script.** Pass `${{ … }}` values to `run:` steps through `env:` and quote them.
- **Never disable an audit or add a zizmor ignore to get a check green.** An ignore says why the finding is safe, and needs a review.
- **Check locally** with `GH_TOKEN=$(gh auth token) zizmor --pedantic .`.
