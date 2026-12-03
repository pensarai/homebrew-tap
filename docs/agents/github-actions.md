# GitHub Actions

**When this applies:** changing anything under `.github/` (the workflows and `.github/renovate.json5`), or reviewing a Renovate PR.

## GitHub Actions — pinned to a commit SHA

- **Actions are pinned to a full commit SHA with the full version in a comment**: `uses: owner/repo@<40-character SHA> # v4.4.0`, GitHub's own `actions/*` included. Find the SHA with `gh api repos/<owner>/<repo>/git/ref/tags/<tag> --jq .object` (follow a `tag` object to its commit).
- **Permissions start empty.** Every workflow sets `permissions: {}`, and each job lists only what it uses. A write, `id-token` or non-`contents` grant carries a comment saying what needs it.
- **Checkouts set `persist-credentials: false`.**
- **Expressions never go inside a script.** Pass `${{ … }}` values to `run:` steps through `env:` and quote them.
- **Never disable an audit or add a zizmor ignore to get a check green.** An ignore says why the finding is safe, and needs a review.
- **No `# renovate:` comment on zizmor-action's `version:`.** `zizmor-action` installs only the zizmor versions its commit bundles a hash lock for, so its `version:` is `latest`, which resolves to that bundled lock, and zizmor moves with the action SHA. A `# renovate:` comment there would propose a zizmor release the pinned action cannot install.
- **Check locally** with `GH_TOKEN=$(gh auth token) zizmor --pedantic .`.

## Upgrades — Renovate

The Renovate bot opens a PR for every action pin it can update. Its config is in two places:

- **The shared preset, [`pensarai/renovate-config`](https://github.com/pensarai/renovate-config) (`default.json5`), is the policy for every Pensar repo**: the release-age wait, no auto-merge, exact pins and digests, security fixes and the dependency dashboard. **Change policy there, in a PR to that repo.** The repo is public, so it holds no secrets and nothing specific to one repo.
- **[`.github/renovate.json5`](../../.github/renovate.json5) is this repo's own**: it extends the preset as `github>pensarai/renovate-config:default.json5` and adds only what is specific to this repo. It turns off Renovate's `homebrew` manager, because `Formula/apex.rb` is written by apex's release workflow, never by a PR here.

An upgrade is a reviewed change of its own, so a stale pin is fixed through the bot, not alongside unrelated work.

- **Do not hand-bump a pin inside an unrelated PR.** If a change needs a newer action, land the upgrade first in its own PR (Renovate's, or a hand-written one held to the same release-age wait), then build on it.
- **The release-age wait**: no branch or PR exists until a release is 7 days old, 14 for a major. Security fixes (`vulnerabilityAlerts`) skip the wait and open at once; a human still merges them. Do not shorten or bypass it (`minimumReleaseAge`, `internalChecksFilter`, a package rule, or ticking a pending update on the dependency dashboard issue).
- **Nothing auto-merges.** A human reviews and merges every bot PR, security fixes included. Do not set `automerge` or merge a bot PR yourself.
- **Reviewing a bot PR**: read the release notes it links for breaking changes, and check that CI is green.
- **After changing `renovate.json5`**, run `renovate-config-validator --strict --no-global .github/renovate.json5` (from the `renovate/renovate` image; without `--no-global` it checks the file as self-hosted global config) and a lookup dry run (`RENOVATE_PLATFORM=local`, `RENOVATE_DRY_RUN=lookup`, and `GITHUB_COM_TOKEN` set, or the action lookups are skipped) to check that Renovate finds the pins you expect. The dry run reads the preset from its `main`; to try a preset branch, add `#<branch>` to the `extends` entry in a scratch copy, never in a commit.
