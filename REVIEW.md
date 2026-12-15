# REVIEW.md

How to review a pull request in this repo, for people and for review agents. Claude Code Review, Devin Review and CodeRabbit read this file directly. Codex reaches it through the [Review guidelines](AGENTS.md#review-guidelines) section of `AGENTS.md`.

This file says what to look for and how to report it. The rules themselves live in [`AGENTS.md`](AGENTS.md) and the topic files in [`docs/agents/`](docs/agents/). Hold the change to those rules, and link the rule in a finding instead of restating it here.

## What to report

- **Report only what the change introduces.** A defect in code the PR did not touch is out of scope. The exception is new code that makes an old defect reachable, depends on it, or ignores an existing contract. Then report it against the new line and name the old behavior it exposes.
- **Say how sure you are.** Mark a finding _verified_ when you traced both the defect and the path that triggers it. Mark it _theoretical_ when you did not.
- **Don't repeat the PR discussion.** Skip a finding already raised, fixed or declined in a thread, including resolved threads. Raise it again only with new evidence or when the fix does not cover it.
- **Skip what CI already enforces.** `shellcheck` and `actionlint`, `check-formula.sh` (the formula's URLs and checksums against apex's release), `check-formula.test.sh` and `zizmor --pedantic` all fail the build on their own. Spend the review on what no check can see: intent, a check that now accepts more than it should, failure paths and missing test cases.
- **No praise and no summary of the diff.**

## Severity

| Level | Meaning                                                                                                                                                                                                      |
| ----- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| P1    | Must fix before merge. The change breaks its own core guarantee, opens a security hole (such as a formula or check that would let users install a binary apex did not release), or crashes on a normal path. |
| P2    | A real bug whose trigger is an edge case, a failure path or a race, or whose impact is limited.                                                                                                              |
| P3    | A broken repo convention, unclear wording, a missing test case for a minor path, or a cleanup.                                                                                                               |

A severity label doesn't change with how likely the code is to run today, and that includes code behind a feature flag.

## Code behind a feature flag

This repo has no feature flags today. If a change adds one, or gates behavior behind any default-off switch, these rules apply.

**Review flag-gated code to the same depth as code that ships on.** A PR that adds or changes behavior behind a default-off flag is the only review that code gets. Nobody reviews it again when the flag is turned on, so turning it on should need no further review.

- **Review the flag-on path as if it were live for every user.** Hold it to every check below. "It's behind a flag" never lowers a finding's severity or makes it a follow-up.
- **Check the flag-off path too.** With the flag off, behavior must match the trunk exactly. A flag that changes a shared code path changes it for everyone.
- **Check the gate itself.** The flag is declared in one place, read in one way and gated in one place, not re-checked in different shapes at each call site. Its default fits what it controls.
- **Tests cover the flag-on path.** A test suite that only runs the flag's default doesn't test the new behavior. Ask for tests that run with the flag on, and for one that shows the flag-off path is unchanged when the change touches shared code.
- **Flag "before enabling" debt.** A TODO, a "fine for now", a stub or a missing piece the code needs before the flag can go on is a finding. Ask the author to finish it in the PR or to name it in the PR body as a blocker for turning the flag on.
- **Review a flip as a launch.** A PR that changes a flag's default or removes the flag puts every PR that built the gated path in front of all users. Check that those PRs had tests for the flag-on path and that no "before enabling" blockers are still open. Say so in the review if you could not check.

## What to check

Open the topic file for each area the diff touches ([by topic and by path](AGENTS.md#topic-files)) and hold the change to it. The checks below are the ones CI cannot catch.

**The formula**

- A PR that edits `Formula/apex.rb` by hand is a finding: the formula is written by apex's release workflow, and a change belongs in that workflow's template ([non-negotiables](AGENTS.md#non-negotiables), [maintaining this tap](README.md#maintaining-this-tap)).

**The formula check** ([formula check](docs/agents/formula-check.md))

- The check is never weakened to get it green: no looser URL pattern, no skipped or non-fatal SHA-256, `checksums.txt` or attestation comparison, no new way for the formula to download or name a URL outside apex's `v<version>` release ([non-negotiables](AGENTS.md#non-negotiables)).
- A change to what the check accepts comes with a case in `check-formula.test.sh`, and a change that rejects more comes with a case showing the new rejection. A case that would still pass if the rule were removed is a finding.
- The check uses `gh`, `curl` and coreutils, not a third-party action.

**GitHub Actions** ([GitHub Actions](docs/agents/github-actions.md#github-actions--pinned-to-a-commit-sha))

- A write, `id-token` or non-`contents` grant carries a comment saying what needs it.
- A new zizmor ignore says why the finding is safe; an audit is never disabled to get a check green.
- `zizmor-action`'s `version:` stays `latest` with no `# renovate:` comment.
- The daily scan stays redacted: no finding written into an issue, a PR, a commit message or a log, and a review comment never quotes one either ([daily scan](docs/agents/github-actions.md#advisories-in-what-is-already-merged--the-daily-scan)).

**Upgrades** ([Renovate](docs/agents/github-actions.md#upgrades--renovate))

- No pin is hand-bumped inside an unrelated PR.
- Nothing shortens or bypasses the 7/14-day release-age wait, or sets `automerge`.
- `.github/renovate.json5` adds only what is specific to this repo, keeps the preset order and keeps the `homebrew` manager off. A policy change belongs in `pensarai/renovate-config`.
- On a bot PR, the linked release notes were read for breaking changes.

**Scope**

- The PR does one thing. Unrelated edits are findings.

## Reporting

One comment per finding, anchored on a line the PR changed:

```markdown
**P1 · verified: <the defect, as one claim>.** <Why it happens, naming the code.> <The trigger, in one sentence.>

Fix: <one line>.
```

When the diff is clean, say so in one line. Don't invent findings.
