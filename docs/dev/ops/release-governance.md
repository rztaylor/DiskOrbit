# Release governance

DiskOrbit is pre-release and follows Semantic Versioning with
`vMAJOR.MINOR.PATCH` tags. Before v1.0, compatibility changes may be made when
they improve safety or architecture, but user-visible changes and known limits
must still be documented.

## Release blockers

A candidate is blocked by:

- a missing owner-selected `LICENSE`;
- a tag that is not valid Semantic Versioning or lacks a matching
  `CHANGELOG.md` section;
- frontend lint, unit test, production build, Go format/test/race/vet, embedded
  executable, or real-browser lifecycle failure;
- undocumented filesystem uncertainty or support limitations;
- a missing Windows, macOS, or Linux amd64/arm64 terminal executable or desktop
  launch package;
- packaging or SHA-256 verification failure;
- exposed credentials, private filesystem data, or a destructive behavior that
  is not explicitly intended and documented;
- an existing GitHub Release for the same tag.

Skipped validation is recorded as a blocker, not treated as passing evidence.
Publisher signing and notarisation are optional future enhancements and must
never be simulated or bypassed. The macOS application has an ad-hoc signature
only because macOS rejects an unsealed arm64 bundle; never present it as
publisher identity. Until they exist, release notes must retain the unsigned
binary warning: checksums establish integrity, not publisher identity.

## Candidate procedure

1. Move curated user-facing notes from `Unreleased` into a dated section named
   for the version, such as `## [0.1.0] - 2026-08-07`.
2. Run `scripts/check.sh`, then the Playwright command documented in
   `docs/dev/guides/development.md`.
3. Confirm the repository contains the selected `LICENSE` and no release
   blocker remains.
4. Create and push the matching `vMAJOR.MINOR.PATCH` tag. Do not invoke the
   hosted workflow through a branch or ad-hoc publish token.
5. `.github/workflows/release.yml` repeats validation, tests the real browser,
   and builds each target on a native GitHub-hosted runner:
   Windows amd64/arm64, macOS amd64/arm64, and Linux amd64/arm64. The Windows
   jobs also build an icon-bearing GUI-subsystem executable with a pinned
   resource compiler. The macOS jobs assemble, ad-hoc sign, zip, and verify the
   application bundle, and fail if its extracted signature is invalid.
6. The publish job packages the six terminal archives plus Windows desktop
   ZIPs, the signed macOS application ZIPs, and Linux AppImages. It downloads the
   pinned AppImage builder and architecture runtimes, verifies their SHA-256
   digests before execution, builds `SHA256SUMS` for all twelve downloads, and
   verifies every checksum.
7. The publish job derives release notes from the exact changelog section,
   appends the mandatory unsigned-download and checksum guidance, and creates
   the GitHub Release with the workflow token.

Terminal archive names are `diskorbit_<version>_<os>_<arch>`. Windows archives
are ZIP; macOS and Linux archives are tar+gzip. Desktop ZIP names append
`_desktop` for Windows and macOS, while Linux uses
`diskorbit_<version>_linux_<arch>.AppImage`. The macOS ZIP contains
`DiskOrbit.app`; the Windows ZIP contains `DiskOrbit.exe`; the AppImage embeds a
`Terminal=false` desktop entry. All three launch the existing browser-based
application and do not add a desktop webview runtime. Action dependencies are
pinned to commit SHAs and workflow permissions are read-only except for the
final publish job's `contents: write` grant.

## Failure, re-run, and rollback policy

Build artifacts are immutable and retained for seven days. A failure before
the publish job creates no GitHub Release and must be investigated before a new
candidate. A release is never overwritten or silently repaired: if publishing
partially succeeds or the Release already exists, correct the source and create
a new patch candidate and tag.

Removing a bad public Release or tag is an exceptional owner action and is not
automated by this repository. Document why it happened and direct users to the
replacement. DiskOrbit has no persistent schema or migration in the initial
release, but filesystem interpretation or API compatibility changes still
belong in release notes.

## Current owner setup

The archive convention, desktop packages, MIT licence, and public GitHub
repository are settled. The first public release still requires a dated
changelog version and matching tag after the complete local and real-browser
gates pass. The hosted policy job checks for `LICENSE` before it performs
expensive validation or publishes anything.
