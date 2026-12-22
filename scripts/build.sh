#!/usr/bin/env bash
set -euo pipefail
repo="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
patch="$repo/patches/fingerprint.patch"
work="${RUNNER_TEMP:?RUNNER_TEMP must be set}/phosh"
output="$repo/artifacts"
upstream=https://gitlab.gnome.org/World/Phosh/phosh.git
first=f8b5f5a202bd74f4bcb1e2ae5c826ac5bf078929

case "${1:-}" in
prepare)
    test "$(dpkg --print-architecture)" = arm64
    test ! -e "$work"
    test "$(grep -c '^Subject: \[PATCH [1-5]/5\]' "$patch")" = 5
    git init "$work"
    cd "$work"
    git remote add origin "$upstream"
    if [[ -n ${SOURCE_REF:-} ]]; then
        git fetch --no-tags --depth=1 origin "$SOURCE_REF"
        git checkout --detach FETCH_HEAD
    else
        # Recover the base of the supplied series, not an unrelated moving main.
        if ! git fetch --no-tags --depth=2 origin "$first"; then
            git fetch --no-tags --depth=100 origin refs/merge-requests/2026/head
        fi
        if ! base="$(git rev-parse --verify "$first^")"; then
            echo "The original patch base is unavailable; rerun with a known compatible source_ref." >&2
            exit 1
        fi
        git checkout --detach "$base"
    fi
    base="$(git rev-parse HEAD)"
    printf 'Source base: %s\n' "$base"
    git -c user.name='Phosh ARM64 CI' -c user.email='ci@example.invalid' am "$patch"
    test "$(git rev-list --count "$base..HEAD")" = 5
    git log --oneline "$base..HEAD"
    case "${PANEL_STYLE:-material}" in
        material)
            git apply --check "$repo/patches/material3-expressive.patch"
            git apply "$repo/patches/material3-expressive.patch"
            git diff --check
            grep -q 'material-panel-network' src/ui/top-panel.ui
            grep -q 'material-panel-sliders' src/stylesheet/common.css
            style_suffix=".material3"
            ;;
        stock)
            style_suffix=""
            ;;
        *)
            echo "Unknown panel style: ${PANEL_STYLE}" >&2
            exit 1
            ;;
    esac
    git submodule update --init --recursive
    grep -q '^Package: phosh-fingerprint$' debian/control
    grep -q '^usr/libexec/phosh-fingerprint-worker$' debian/phosh-fingerprint.install
    grep -q 'pam_fprintd.so' data/pam/phosh-fingerprint
    # fprintd daemon alone does not guarantee the PAM module is installed.
    python3 - <<'PY'
from pathlib import Path
p = Path("debian/control")
text = p.read_text()
old = "Package: phosh-fingerprint\nArchitecture: any\nDepends:\n fprintd,\n"
assert text.count(old) == 1, "Unexpected fingerprint packaging stanza"
p.write_text(text.replace(old, old + " libpam-fprintd,\n", 1))
PY
    # Retain the base version while distinguishing the CI packages.
    old_version="$(dpkg-parsechangelog -SVersion)"
    DEBFULLNAME='Phosh ARM64 CI' DEBEMAIL='ci@example.invalid' \
        dch --distribution unstable --newversion "${old_version}+fingerprint${GITHUB_RUN_NUMBER:-1}${style_suffix}" \
        "Build Phosh with fingerprint unlock and ${PANEL_STYLE:-material} panel style."
    ;;
build)
    cd "$work"
    export DEB_BUILD_OPTIONS="noautodbgsym parallel=$(nproc)"
    if [[ ${SKIP_TESTS:-false} == true ]]; then
        export DEB_BUILD_OPTIONS="$DEB_BUILD_OPTIONS nocheck"
    fi
    dpkg-checkbuilddeps
    dpkg-buildpackage -b -us -uc
    ;;
collect)
    mkdir -p "$output"
    shopt -s nullglob
    got_phosh=0
    got_fingerprint=0
    for deb in "$(dirname "$work")"/*.deb; do
        pkg="$(dpkg-deb -f "$deb" Package)"
        case "$pkg" in
            *-dbgsym|*-dbg) continue ;;
        esac
        arch="$(dpkg-deb -f "$deb" Architecture)"
        [[ "$arch" == arm64 || "$arch" == all ]] || {
            echo "Unexpected package architecture: $pkg $arch" >&2; exit 1;
        }
        case "$pkg" in
            phosh)
                test "$arch" = arm64
                got_phosh=1 ;;
            phosh-fingerprint)
                test "$arch" = arm64
                dpkg-deb -c "$deb" > "$output/fingerprint-contents.txt"
                grep -F './usr/libexec/phosh-fingerprint-worker' "$output/fingerprint-contents.txt"
                grep -F './etc/pam.d/phosh-fingerprint' "$output/fingerprint-contents.txt"
                dpkg-deb -f "$deb" Depends | grep -F 'libpam-fprintd'
                got_fingerprint=1 ;;
        esac
        cp "$deb" "$output/"
        dpkg-deb -f "$deb" Package Version Architecture
    done
    test "$got_phosh" = 1
    test "$got_fingerprint" = 1
    (
        cd "$output"
        sha256sum ./*.deb > SHA256SUMS
        sha256sum -c SHA256SUMS
    )
    ;;
*)
    echo "Usage: $0 {prepare|build|collect}" >&2
    exit 2
    ;;
esac
