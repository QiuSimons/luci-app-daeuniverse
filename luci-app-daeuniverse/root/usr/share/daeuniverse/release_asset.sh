# GitHub may list rc.9 before rc.10. Compare SemVer identifiers without
# relying on GNU sort -V (not always available on OpenWrt).
doona_latest_tag() {
    LC_ALL=C awk '
        function newer(a, b,    x, y, nx, ny, i, xn, yn) {
            if (b == "") return 1
            nx = split(a, x, /[.]/)
            ny = split(b, y, /[.]/)
            for (i = 1; i <= nx && i <= ny; i++) {
                if ("x" x[i] == "x" y[i]) continue
                xn = (x[i] ~ /^[0-9]+$/)
                yn = (y[i] ~ /^[0-9]+$/)
                if (xn != yn) return yn
                if (xn && length(x[i]) != length(y[i])) return length(x[i]) > length(y[i])
                return ("x" x[i] > "x" y[i])
            }
            # A final release outranks its prereleases; otherwise longer wins.
            if (nx == 3 || ny == 3) return nx < ny
            return nx > ny
        }
        /^v?[0-9]+[.][0-9]+[.][0-9]+(-[0-9A-Za-z-]+([.][0-9A-Za-z-]+)*)?([+][0-9A-Za-z-]+([.][0-9A-Za-z-]+)*)?$/ {
            tag = $0
            sub(/^v/, "")
            sub(/[+].*$/, "")
            sub(/-/, ".")
            if (/(^|[.])0[0-9]+([.]|$)/) next
            if (newer($0, best)) { best = $0; result = tag }
        }
        END { print result }
    '
}

doona_release_url() (
    edition=$1
    prefix=$2
    workdir=$3
    case "$edition" in
        doona) asset_pattern='doona-' ;;
        doona_lite|doona-lite) asset_pattern='doona-lite-' ;;
        *) echo 'Invalid Doona edition' >&2; return 1 ;;
    esac
    case "$prefix" in ''|https://ghfast.top/|https://ghproxy.net/) ;; *) echo 'Invalid release mirror' >&2; return 1 ;; esac
    curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 \
        --connect-timeout 10 --max-time 30 -o "$workdir/release.html" \
        "${prefix}https://github.com/Zakkaus/doona/releases" || return 1
    tag=$(sed -n 's|.*src="https://github.com/Zakkaus/doona/releases/expanded_assets/\([^" ]*\)".*|\1|p' "$workdir/release.html" | doona_latest_tag)
    case "$tag" in ''|*[!A-Za-z0-9._+-]*) echo 'Release tag missing or invalid' >&2; return 1 ;; esac
    curl -fsSL --proto '=https' --proto-redir '=https' --retry 3 \
        --connect-timeout 10 --max-time 30 -o "$workdir/assets.html" \
        "${prefix}https://github.com/Zakkaus/doona/releases/expanded_assets/$tag" || return 1
    sed -n 's|.*href="\(/Zakkaus/doona/releases/download/[^" ]*\)".*|\1|p' "$workdir/assets.html" |
        sort -u | grep -E "/${asset_pattern}v?[0-9][A-Za-z0-9.+_-]*\.tar\.gz$" |
        grep -Ev 'fonts|precompressed' > "$workdir/assets" || true
    [ "$(wc -l < "$workdir/assets")" -eq 1 ] || { echo 'Expected one matching release asset' >&2; return 1; }
    printf '%shttps://github.com%s\n' "$prefix" "$(cat "$workdir/assets")"
)
