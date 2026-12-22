# Phosh fingerprint + Material-inspired ARM64 builds

Build upstream [Phosh](https://gitlab.gnome.org/World/Phosh/phosh) for Debian Sid / Mobian on a native ARM64 GitHub Actions runner, in a Debian Sid container. No packages are installed on the phone by this workflow.

The original five-commit [MR !2026](https://gitlab.gnome.org/World/Phosh/phosh/-/merge_requests/2026) patch series by Guido Günther is preserved in `patches/fingerprint.patch`.

## Experimental panel (material3 branch)

This branch adds a separate, original Material-inspired panel patch on top of the unchanged fingerprint series. It updates only GTK templates and shell CSS: grouped status capsules, state-dependent tile corner radii, accent colors, and rounded brightness/volume controls. It preserves upstream widget sizing, spacing and typography to keep panel geometry compatible with integer Wayland output scales, as well as input actions, HighContrast theme color definitions and authentication logic. It does not replicate Android's proprietary System UI or implement wallpaper color extraction.

Select `material` (default) or `stock` via the `panel_style` workflow input. The stable `main` branch remains the fingerprint-only build. CI also uploads panel preview screenshots from the upstream screenshot tests when tests are enabled.

## Build

1. Use the `material3` branch for the experimental design.
2. Actions → Build Phosh ARM64 → Run workflow. A push changing the build files also triggers a run.
3. Leave `source_ref` empty to use the parent of the first commit in the supplied patch. If that commit is no longer reachable upstream, supply a known compatible upstream branch, tag, or commit SHA.
4. Download the `phosh-material3-fingerprint-arm64` artifact (or `phosh-fingerprint-arm64` for stock) after a successful run.

The workflow checks that exactly five commits apply, uses upstream Debian packaging, adds an explicit dependency on the fingerprint PAM module, checks build dependencies, then builds binary packages. It checks that both `phosh` and `phosh-fingerprint` are ARM64, that the worker and PAM service are packaged, and provides a SHA256SUMS file. Architecture-independent packages are included; debug packages are excluded.

The workflow does not bypass failing patches or tests. A manual skip-tests option is available for troubleshooting only.

## On Mobian

The fingerprint integration uses PAM and fprintd. It does not provide a Poco F1 sensor driver, fingerprint enrollment or a functioning hardware backend. Those must work separately. Before installing experimental shell packages, keep a working SSH/TTY and the original packages available for recovery. Check the package versions and dependencies against your Mobian installation first.

## Verification status

The fingerprint-only build passed all 82 upstream tests and produced ARM64 Debian packages. The first panel build passed 81 of 82 tests; the multi-monitor scale test exposed an odd-height Wayland buffer. The next revision restores upstream layout dimensions while retaining the new visual styles. This branch's panel styling is experimental; consult the latest Actions run for patch, test, packaging and screenshot results. Visual appearance and hardware interaction on a real Poco F1 still need device testing.
