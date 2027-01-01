#!/bin/sh
set -eu

. "$(dirname "$0")/../luci-app-daeuniverse/root/usr/share/daeuniverse/release_asset.sh"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Serve the same two pages that GitHub returns, without network access.
curl() {
    while [ "$1" != -o ]; do shift; done
    case "$3" in
        */releases)
            for tag in $tags; do
                printf '<include-fragment src="https://github.com/Zakkaus/doona/releases/expanded_assets/%s">\n' "$tag"
            done > "$2" ;;
        */releases/expanded_assets/*)
            tag=${3##*/}
            for name in doona doona-lite doona-fonts doona-precompressed; do
                printf '<a href="/Zakkaus/doona/releases/download/%s/%s-%s.tar.gz">\n' "$tag" "$name" "${tag#v}"
            done > "$2" ;;
        *) return 1 ;;
    esac
}

check() {
    tags=$1 expected=$2 edition=${3:-doona} prefix=${4:-}
    url=$(doona_release_url "$edition" "$prefix" "$work")
    want="${prefix}https://github.com/Zakkaus/doona/releases/download/$expected/$edition-${expected#v}.tar.gz"
    [ "$url" = "$want" ] || { echo "Expected $want, got $url" >&2; exit 1; }
}

check "v0.1.0-rc.9 v0.1.0-rc.10 v0.1.0-rc.8" v0.1.0-rc.10
check "v0.1.0-rc.9 v0.1.0-rc.10" v0.1.0-rc.10 doona-lite https://ghproxy.net/
check "v0.1.0-rc.10 v0.1.0 v0.1.0-rc.11" v0.1.0
check "nightly v0.9.9 v0.10.0-beta.2 v0.10.0-rc.1" v0.10.0-rc.1
check "v1.0.10 v1.0.9 v0.99.0" v1.0.10
check "v1.0.0-rc.2 v1.0.0-rc.11+build.3 v1.0.0-rc" v1.0.0-rc.11+build.3
check "v1.0.0-rc.2 v1.0.0-rc.beta v1.0.0-rc.03" v1.0.0-rc.beta
tags="nightly latest invalid/tag"
if doona_release_url doona "" "$work" >/dev/null 2>&1; then
    echo "Expected invalid release tags to be rejected" >&2
    exit 1
fi
echo "Doona release selection tests passed"
