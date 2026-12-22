# Phosh fingerprint ARM64 builds

Build upstream [Phosh](https://gitlab.gnome.org/World/Phosh/phosh) for Debian Sid / Mobian on a native ARM64 GitHub Actions runner, in a Debian Sid container. No packages are installed on the phone by this workflow.

The original five-commit [MR !2026](https://gitlab.gnome.org/World/Phosh/phosh/-/merge_requests/2026) patch series by Guido Günther is preserved in `patches/fingerprint.patch`.

## Build

1. Push these files (including the hidden `.github` directory) to the `main` branch of your GitHub repository.
2. Actions → Build Phosh ARM64 → Run workflow. A push changing the build files also triggers a run.
3. Leave `source_ref` empty to use the parent of the first commit in the supplied patch. If that commit is no longer reachable upstream, supply a known compatible upstream branch, tag, or commit SHA.
4. Download the `phosh-fingerprint-arm64` artifact after a successful run.

The workflow checks that exactly five commits apply, uses upstream Debian packaging, adds an explicit dependency on the fingerprint PAM module, checks build dependencies, then builds binary packages. It checks that both `phosh` and `phosh-fingerprint` are ARM64, that the worker and PAM service are packaged, and provides a SHA256SUMS file. Architecture-independent packages are included; debug packages are excluded.

The workflow does not bypass failing patches or tests. A manual skip-tests option is available for troubleshooting only.

## On Mobian

The fingerprint integration uses PAM and fprintd. It does not provide a Poco F1 sensor driver, fingerprint enrollment or a functioning hardware backend. Those must work separately. Before installing experimental shell packages, keep a working SSH/TTY and the original packages available for recovery. Check the package versions and dependencies against your Mobian installation first.

## Verification status

The supplied patch was inspected locally and the workflow and shell script were statically validated; the package collection stage also passed a synthetic Debian package test (including debug exclusion). The upstream GitLab source could not be retrieved in this workspace; the actual patch application, package build and device authentication have not been verified. The workflow performs source and packaging checks on its first run.
