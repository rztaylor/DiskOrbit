# Release facts

- Maturity: pre-release, with no compatibility promise before v1.0.0.
- Licence: MIT; canonical text: `LICENSE`.
- Versioning: Semantic Versioning; tags use `vMAJOR.MINOR.PATCH`.
- Changelog: `CHANGELOG.md`; release governance:
  `docs/dev/ops/release-governance.md`.
- Release notes are curated from the matching changelog section, not raw commit
  history.
- Intended artifacts: Windows, macOS, and Linux for amd64 and arm64, with both
  a terminal archive and an additive desktop-launch package for each target.
  Terminal names use `diskorbit_<version>_<os>_<arch>`; Windows uses `.zip`,
  while macOS and Linux use `.tar.gz`. Desktop names add `_desktop.zip` for an
  icon-bearing Windows GUI executable and macOS `.app`; Linux uses `.AppImage`.
  A single `SHA256SUMS` covers all twelve downloads.
- Publisher signing and notarisation are optional future enhancements and are not build
  requirements. Checksums provide integrity but not publisher identity. The
  macOS application is ad-hoc signed on macOS runners for bundle validity only.
- Hosted workflow: `.github/workflows/release.yml`, triggered by `v*` tags. It
  validates policy and a real browser, builds on six native GitHub-hosted
  runners, embeds the Windows icon on Windows, assembles and ad-hoc signs the
  application on macOS, packages all downloads on Ubuntu, verifies checksums, and
  publishes with the workflow token. Packaging tools and AppImage runtimes are
  version-pinned and checksum-verified. Ordinary validation requires no
  credentials.
- Public GitHub repository and `origin`:
  `https://github.com/rztaylor/DiskOrbit`.
- Releases are tag-driven only after all declared checks pass. Failed or partial
  uploads must be corrected with a new candidate rather than silently reused.
- Before the first public release, curate the initial changelog version, run
  the complete local and real-browser gates, and create its matching tag.
