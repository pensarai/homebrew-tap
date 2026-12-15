# GitHub Actions

**When this applies:** changing anything under `.github/` (the workflows and `.github/renovate.json5`) or `scripts/shellcheck.sh`, or reviewing a Renovate PR.

## GitHub Actions — pinned to a commit SHA

- **Actions are pinned to a full commit SHA with the full version in a comment**: `uses: owner/repo@<40-character SHA> # v4.4.0`, GitHub's own `actions/*` included. Find the SHA with `gh api repos/<owner>/<repo>/git/ref/tags/<tag> --jq .object` (follow a `tag` object to its commit).
- **Permissions start empty.** Every workflow sets `permissions: {}`, and each job lists only what it uses. A write, `id-token` or non-`contents` grant carries a comment saying what needs it.
- **Checkouts set `persist-credentials: false`.**
- **Expressions never go inside a script.** Pass `${{ … }}` values to `run:` steps through `env:` and quote them.
- **Workflows and shell scripts are linted for correctness** by the `shell-and-workflow-lint` job in `ci.yml`: actionlint on every workflow (including the scripts in `run:` steps), and shellcheck at warning severity on every tracked shell script (`scripts/shellcheck.sh`: each `*.sh`, and any file with a shell shebang). Both are release binaries pinned in the job and checked against their SHA-256 before they run; Renovate moves them. Run both locally with `actionlint` and `scripts/shellcheck.sh`, at the versions pinned there. zizmor covers workflow security; this job covers correctness.
- **Never disable an audit or add a zizmor ignore to get a check green.** An ignore says why the finding is safe, and needs a review.
- **No `# renovate:` comment on zizmor-action's `version:`.** `zizmor-action` installs only the zizmor versions its commit bundles a hash lock for, so its `version:` is `latest`, which resolves to that bundled lock, and zizmor moves with the action SHA. A `# renovate:` comment there would propose a zizmor release the pinned action cannot install.
- **Check locally** with `GH_TOKEN=$(gh auth token) zizmor --pedantic .`.

## Advisories in what is already merged — the daily scan

A pinned action that was clean when it merged can get an advisory later. PRs run zizmor offline, so `.github/workflows/security-daily.yml` audits every workflow every morning (cron `52 13 * * *`: 8:52am EST, 9:52am EDT), and on `workflow_dispatch`. This repo has no lockfile, so there is no OSV scan.

- **What it runs**: zizmor with its online audits (a pinned action with a known advisory, an impostor commit, a version comment that does not match its SHA), from the release binary pinned in the workflow and checked against its SHA-256.
- **PRs stay offline.** `ci.yml` sets `online-audits: false`, so a new advisory on a pinned action does not turn every PR red.
- **The run is the record; nothing is posted anywhere.** It fails on any zizmor finding, or when the audit did not complete (zizmor errored, timed out, was cancelled or never started); the `report` job says which.
- **This repo is public, so the run is redacted.** Its logs and summary show only pass or fail and a count, and it keeps no findings artifact. **Never write a finding into an issue, a PR, a commit message or a log.**
- **The detail, locally**: `GH_TOKEN=$(gh auth token) zizmor --pedantic .` (`--format json` for JSON) runs the same audit in a checkout, with zizmor at the version pinned in `security-daily.yml`.
- **It blocks nothing**: not PRs, not the formula.
- **Fixing a finding**: a flagged action is fixed by opening its update from Renovate's dependency dashboard, since SHA-pinned actions get no security fast-track; any other finding by fixing the workflow as the audit describes. An ignore follows the rule above: it says why the finding is safe, and needs a review.

## Upgrades — Renovate

The Renovate bot opens a PR for every action pin it can update. Its config is in two places:

- **The shared preset, [`pensarai/renovate-config`](https://github.com/pensarai/renovate-config) (`default.json5`), is the policy for every Pensar repo**: the release-age wait, no auto-merge, exact pins and digests, security fixes and the dependency dashboard. **Change policy there, in a PR to that repo.** The repo is public, so it holds no secrets and nothing specific to one repo.
- **This repo is public, so it also extends `public.json5`**, after `default.json5`. Security PRs still open at once with their `[SECURITY]` title, branch and release notes, but their body carries no copied advisory text. The preset forces the settings under `vulnerabilityAlerts`, so a repo-level `prBodyNotes` would not show on security PRs.
- **[`.github/renovate.json5`](../../.github/renovate.json5) is this repo's own**: it extends the presets as `github>pensarai/renovate-config:default.json5` then `github>pensarai/renovate-config:public.json5`, in that order, and adds only what is specific to this repo. It turns off Renovate's `homebrew` manager, because `Formula/apex.rb` is written by apex's release workflow, never by a PR here.

An upgrade is a reviewed change of its own, so a stale pin is fixed through the bot, not alongside unrelated work.

- **Do not hand-bump a pin inside an unrelated PR.** If a change needs a newer action, land the upgrade first in its own PR (Renovate's, or a hand-written one held to the same release-age wait), then build on it.
- **The release-age wait**: no branch or PR exists until a release is 7 days old, 14 for a major. Security fixes (`vulnerabilityAlerts`) skip the wait and open at once; a human still merges them. Do not shorten or bypass it (`minimumReleaseAge`, `internalChecksFilter`, a package rule, or ticking a pending update on the dependency dashboard issue).
- **Nothing auto-merges.** A human reviews and merges every bot PR, security fixes included. Do not set `automerge` or merge a bot PR yourself.
- **Reviewing a bot PR**: read the release notes it links for breaking changes, and check that CI is green.
- **After changing `renovate.json5`**, run `renovate-config-validator --strict --no-global .github/renovate.json5` (from the `renovate/renovate` image; without `--no-global` it checks the file as self-hosted global config) and a lookup dry run (`RENOVATE_PLATFORM=local`, `RENOVATE_DRY_RUN=lookup`, and `GITHUB_COM_TOKEN` set, or the action lookups are skipped) to check that Renovate finds the pins you expect. The dry run reads the preset from its `main`; to try a preset branch, add `#<branch>` to the `extends` entry in a scratch copy, never in a commit.
