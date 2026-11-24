#!/bin/bash
# This script will downgrade Hyprland to the version specified for a given Hy3 release (https://github.com/outfoxxed/hy3/releases).
# Hyprland depends on libjxl which has increased from v12 to v13. Thus by holding back libjxl you may affect other packages from being able to run such as gimp or qutebrowser. Here we install libjxl-compat as a separate copy of version 12


# You can find which date applied to the arch linux release of the given Hyprland build at https://gitlab.archlinux.org/archlinux/packaging/packages/hyprland/-/commits/main
version="2026/11/03" # Version 57.0
packages=(
    hyprland
    hyprpm
    hyprcursor
    hyprgraphics
    hyprlang
    hyprpaper
    hyprtoolkit
    hyprutils
    hyprland-guiutils
    hyprland-protocols
    hyprwayland-scanner
    hyprwire
    xdg-desktop-portal-hyprland
    aquamarine
    hyprshot
)

set -euo pipefail
# Run as a normal user on x86_64 Arch Linux with base-devel installed.
if (( EUID == 0 )) || [[ $(uname -m) != x86_64 ]]; then
    echo "Run as a normal user on x86_64 Arch Linux." >&2
    exit 1
fi
for cmd in pacman pacman-key makepkg curl bsdtar vercmp sudo ldconfig; do
    if ! command -v "$cmd" &>/dev/null; then
        printf 'Missing required command: %s\n' "$cmd" >&2
        exit 1
    fi
done

# Keep the archived packages pinned, but let libjxl upgrade normally.
printf 'Add to [options] in /etc/pacman.conf (preserve existing pins):\n'
printf 'IgnorePkg = %s\n' "${packages[*]}"
read -rp 'Remove any libjxl pin, then press Enter to continue. '

work=$(mktemp -d)
trap 'sudo rm -rf -- "$work"' EXIT
chmod 755 "$work"
mkdir -p "$work/db" "$work/extracted"

# Query the archive without changing the system package databases.
cat > "$work/pacman.conf" <<CONF
[options]
Architecture = auto
SigLevel = Required DatabaseOptional

[core]
Server = https://archive.archlinux.org/repos/$version/\$repo/os/\$arch

[extra]
Server = https://archive.archlinux.org/repos/$version/\$repo/os/\$arch
CONF

archive=(pacman --config "$work/pacman.conf" --dbpath "$work/db")
url_format="https://archive.archlinux.org/repos/$version/%r/os/x86_64/%f"
sudo "${archive[@]}" -Sy
urls=$("${archive[@]}" -Spdd --print-format "$url_format" "${packages[@]}")
mapfile -t urls <<< "$urls"

# Download the signed legacy libjxl package from the same snapshot.
old_url=$("${archive[@]}" -Spdd --print-format "$url_format" libjxl)
old_version=$("${archive[@]}" -Spdd --print-format '%v' libjxl)
[[ $old_version == 0.12.* ]] || { echo 'Expected libjxl 0.12.x in the archive.' >&2; exit 1; }
curl -fsSL "$old_url" -o "$work/libjxl.pkg.tar.zst"
curl -fsSL "$old_url.sig" -o "$work/libjxl.pkg.tar.zst.sig"
sudo pacman-key --verify "$work/libjxl.pkg.tar.zst.sig"
bsdtar -xf "$work/libjxl.pkg.tar.zst" -C "$work/extracted"
for lib in libjxl libjxl_threads libjxl_cms; do
    test -f "$work/extracted/usr/lib/$lib.so.0.12"
done

# Repackage only versioned libraries; leave headers and unversioned links alone.
mapfile -t deps < <(sed -n 's/^depend = //p' "$work/extracted/.PKGINFO")
{
    printf 'pkgver=%s\n' "${old_version%-*}"
    printf 'depends=('
    printf ' %q' "${deps[@]}"
    printf ' )\n'
    cat <<'PKG'
pkgname=libjxl-compat
pkgrel=1
pkgdesc='Legacy JPEG XL 0.12 shared libraries'
arch=('x86_64')
license=('BSD-3-Clause')
provides=('libjxl.so=0.12-64' 'libjxl_threads.so=0.12-64' 'libjxl_cms.so=0.12-64')
options=('!strip' '!debug')

package() {
    install -dm755 "$pkgdir/usr/lib" "$pkgdir/usr/share/licenses/$pkgname"
    cp -a "$startdir"/extracted/usr/lib/libjxl*.so.0.12* "$pkgdir/usr/lib/"
    cp -a "$startdir"/extracted/usr/share/licenses/libjxl/. "$pkgdir/usr/share/licenses/$pkgname/"
}
PKG
} > "$work/PKGBUILD"

# Use the current repository candidate, without refreshing the live databases.
current=$(pacman -Spdd --print-format '%v %l' libjxl)
read -r current_version current_url <<< "$current"
[[ $(vercmp "$current_version" 0.13) -ge 0 ]] || { echo 'Current repository database must contain libjxl >= 0.13.' >&2; exit 1; }

# Build the compatibility package and install everything in one checked transaction.
cd "$work"
export PKGDEST="$work"
makepkg --nodeps --nosign
compat=$(makepkg --packagelist)
sudo pacman -U "$compat" "${urls[@]}" "$current_url"
sudo ldconfig

echo 'Stop Hyprland (or reboot) and run hyprpm update to rebuild hy3'

