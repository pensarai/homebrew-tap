# Homebrew Tap for Apex

This is the official Homebrew tap for [Apex](https://github.com/pensarai/apex), an AI-powered penetration testing CLI tool by Pensar.

## Installation

```bash
brew tap pensarai/tap
brew install apex
```

## Usage

```bash
# Launch the TUI
pensar

# Show help
pensar --help

# Show version
pensar --version
```

## Updating

```bash
brew update
brew upgrade apex
```

## Uninstalling

```bash
brew uninstall apex
brew untap pensarai/tap
```

## Maintaining this tap

`Formula/apex.rb` is written by the `homebrew` job of apex's [Release workflow](https://github.com/pensarai/apex/blob/canary/.github/workflows/release.yml) (`.github/workflows/release.yml`). On every Apex release it regenerates the formula from the release's assets, with each platform's URL and SHA-256 checksum, and commits it here. Do not edit the formula by hand: the next release overwrites any manual change. To change the formula, change the template in that workflow.

The `check-formula` job in [`.github/workflows/ci.yml`](.github/workflows/ci.yml) runs on every push to `main` and every pull request. It fails unless each URL in the formula is an asset of apex's `v<version>` release and each SHA-256 matches the downloaded file. For releases that publish `checksums.txt`, it also checks each SHA-256 against that file and verifies each asset's build provenance attestation with `gh attestation verify`. Run it locally with `scripts/check-formula.sh`.

## License

MIT
