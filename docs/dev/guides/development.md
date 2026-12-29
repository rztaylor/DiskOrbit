# Development

## Prerequisites

- Go 1.26.12 or later in the 1.26 line.
- Node.js 22 or later and npm for frontend build-time tooling.

Install frontend dependencies once:

```sh
npm --prefix frontend ci
```

Run all repository checks:

```sh
scripts/check.sh
```

This installs the locked frontend dependencies, runs Biome lint, Vitest, the
strict TypeScript/Vite production build, Go formatting checks, package tests,
the race detector, `go vet`, and one native embedded build.

For the real-browser lifecycle and visual smoke check, install the workspace
browser once and run the separate gate:

```sh
PLAYWRIGHT_BROWSERS_PATH=$PWD/.cache/ms-playwright npm --prefix frontend exec playwright install chromium
PLAYWRIGHT_BROWSERS_PATH=$PWD/.cache/ms-playwright npm --prefix frontend run test:e2e
```

This starts the compiled DiskOrbit executable with automatic browser opening
disabled, consumes its short-lived bootstrap in headless Chromium, verifies the
connected, synthetic-scan, navigation, report, responsive, and Quit flows, and
writes ignored desktop/narrow screenshots under `.cache/playwright-screenshots/`.

Build the frontend and native executable directly:

```sh
npm --prefix frontend run build
GOCACHE=$PWD/.cache/go-build go build -o build/diskorbit ./cmd/diskorbit
```

The Node toolchain is required only to compile embedded assets. Running the
resulting executable requires no Node, Python, Java, browser extension, or
desktop webview runtime.

Release policy, native target runners, archive naming, and remaining owner
setup are documented in
[`../ops/release-governance.md`](../ops/release-governance.md). The release-note
extractor can be checked without publishing with
`scripts/release-notes.sh Unreleased`. `scripts/package-artifacts.sh` is the
Linux publishing helper that expects the six workflow binary directories and
the Windows GUI-executable and macOS application directories. It packages the
terminal archives, signed macOS bundles, and Linux AppImages after the workflow supplies
checksum-verified AppImage tools; it does not build Go binaries or upload
anything itself. `scripts/test-package-artifacts.sh` validates that contract
locally with inert fixture executables and a fake AppImage builder.
`scripts/build-macos-app.sh` assembles, ad-hoc signs, zips, and verifies
`DiskOrbit.app`; it needs macOS, so `scripts/test-build-macos-app.sh` skips on
other systems, including the Linux CI runner.
`scripts/verify-packaging-tools.sh` owns the pinned AppImage downloads and
digests used by the hosted publish job.
