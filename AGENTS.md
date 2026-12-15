# AGENTS.md

**This is the root instruction file for every coding agent working in this repo.** `CLAUDE.md` is a symlink to it, so agents that look for one name or the other load the same rules. Rules for one area or one kind of change live in `docs/agents/`, listed under [Topic files](#topic-files). Add a rule once, in the file for its topic; never copy it into a second file.

What the tap is and how users install from it are in [`README.md`](README.md).

## Repo contract

The facts shared skills and agents read to work in this repo.

| Key        | Value                                                                                                                   |
| ---------- | ----------------------------------------------------------------------------------------------------------------------- |
| Trunk      | `main`, the default branch                                                                                              |
| Bootstrap  | None. The checks need `bash`, `curl`, `gh` (authenticated) and `sha256sum` or `shasum`                                  |
| Validation | As in CI: `scripts/check-formula.sh`, `scripts/check-formula.test.sh`, `scripts/shellcheck.sh`, `actionlint`, `zizmor --pedantic .` |
| Format     | None. No formatter is configured                                                                                        |
| Worktrees  | `../homebrew-tap-worktrees/<branch>` beside the main checkout, with each `/` in the branch name replaced by `-`          |
| Review     | [`REVIEW.md`](REVIEW.md): what reviewers and review agents check and how they report it                                  |

## Non-negotiables

|                                                                                                                                                                                                                          |                                                                                                  |
| ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------ |
| **`Formula/apex.rb` is written by apex's release workflow**, never by hand. To change the formula, change the template in the `homebrew` job of `pensarai/apex` `.github/workflows/release.yml`.                        | [README](README.md#maintaining-this-tap)                                                         |
| **The `check-formula` job must pass.** Every `url` is `https://github.com/pensarai/apex/releases/download/v<version>/<asset>`, each followed by its `sha256`, and nothing else in the formula downloads or names a URL. | [The formula check](docs/agents/formula-check.md)                                                |
| **Never weaken the check to get it green.** A failure means the formula does not match apex's release: fix the release or the formula's source, or ask.                                                                 | [The formula check](docs/agents/formula-check.md)                                                |
| **Actions pinned to a full commit SHA, jobs least-privilege**; `zizmor --pedantic` enforces it.                                                                                                                          | [GitHub Actions](docs/agents/github-actions.md#github-actions--pinned-to-a-commit-sha)           |
| **Upgrades come from Renovate**: no hand bumps in unrelated PRs, no bypassing the 7/14-day wait, a human merges every bot PR.                                                                                            | [Upgrades — Renovate](docs/agents/github-actions.md#upgrades--renovate)                          |
| **An advisory in merged code fails the daily scan's run**, which shows only pass or fail: this repo is public, so a finding is never written into an issue, a PR or a log.                                               | [Daily scan](docs/agents/github-actions.md#advisories-in-what-is-already-merged--the-daily-scan) |

## Topic files

Rules that apply to one area or one kind of change live in `docs/agents/<topic>.md`, one file per topic, and each file opens with a line saying when it applies. **Before you change an area, open its topic file and follow it.** Nothing loads these files for you, so this index is how you find them. The non-negotiables above stay in this file so they are always loaded; the topic file holds the detail. Look a change up by topic or by the paths it touches, and open every file that matches.

**By topic**

| Topic                                         | File                                                 |
| --------------------------------------------- | ---------------------------------------------------- |
| The formula check and its tests               | [`formula-check.md`](docs/agents/formula-check.md)   |
| GitHub Actions, Renovate upgrades and bot PRs | [`github-actions.md`](docs/agents/github-actions.md) |

**By path**

| Changing                                                    | Open                                                                                             |
| ----------------------------------------------------------- | ------------------------------------------------------------------------------------------------ |
| `scripts/check-formula.sh`, `scripts/check-formula.test.sh` | [`formula-check.md`](docs/agents/formula-check.md)                                               |
| `Formula/apex.rb`                                           | Nothing here: it is written by apex's release workflow (see [Non-negotiables](#non-negotiables)) |
| `.github/`, including `.github/renovate.json5`              | [`github-actions.md`](docs/agents/github-actions.md)                                             |
| `scripts/shellcheck.sh`                                     | [`github-actions.md`](docs/agents/github-actions.md)                                             |

## Review guidelines

When you review a pull request in this repo, or are asked to, follow [`REVIEW.md`](REVIEW.md): what to report, the P1–P3 severities, how to review code behind a feature flag, and the comment format. It applies to every reviewer, Codex included.
