#!/bin/bash
# Build the kernel, device trees and modules: kernel/build.sh OUT_DIR [cpufreq]
# "cpufreq" adds kernel/cpufreq.config, which is not tested on the tablet yet.
# Needs gcc-arm-linux-gnueabihf bc flex bison libssl-dev make xz-utils curl patch.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd); mkdir -p "$1"; out=$(cd "$1" && pwd)
. "$here/SOURCE"
fragments=("$here/android.config")
case ${2:-} in
"") ;;
cpufreq) fragments+=("$here/cpufreq.config") ;;
*) echo "unknown option: $2" >&2; exit 1 ;;
esac
export ARCH=arm CROSS_COMPILE=${CROSS_COMPILE:-arm-linux-gnueabihf-} LOCALVERSION= KBUILD_BUILD_USER=xoom KBUILD_BUILD_HOST=builder
src=$out/linux-$VERSION
if [ ! -d "$src" ]; then
	tar=$out/linux-$VERSION.tar.xz new=$(mktemp -d "$out/source.XXXXXX")
	curl -fsS "https://cdn.kernel.org/pub/linux/kernel/v${VERSION%%.*}.x/linux-$VERSION.tar.xz" -o "$tar"
	echo "$SHA256  $tar" | sha256sum -c -
	tar xf "$tar" --strip-components=1 -C "$new"
	cd "$new"
	for p in "$here"/patches/*.patch; do echo "${p##*/}"; patch -s -p1 < "$p"; done
	mv "$new" "$src"
fi
[ ! -e "$out/modules" ] || { echo "$out/modules is from an earlier build: move it away first" >&2; exit 1; }
cd "$src"
cat "$here/config" "${fragments[@]}" > .config
make -s olddefconfig
# Anything asked for that the kernel silently dropped is an error.
missing=0
while IFS= read -r line; do
	case $line in
	CONFIG_*=*) grep -qxF "$line" .config || { echo "not set: $line" >&2; missing=1; } ;;
	"# CONFIG_"*" is not set") name=${line#\# }; name=${name%% *}; ! grep -q "^$name=" .config || { echo "still on: $name" >&2; missing=1; } ;;
	esac
done < <(cat "${fragments[@]}")
[ $missing = 0 ] || exit 1
make -j"$(nproc)" zImage modules nvidia/tegra20-motorola-mz605{,-hdmi,-usbhost}.dtb
make -s INSTALL_MOD_PATH="$out/modules" INSTALL_MOD_STRIP=1 modules_install
rm -f "$out"/modules/lib/modules/*/build
cp arch/arm/boot/zImage "$out/"
cp arch/arm/boot/dts/nvidia/tegra20-motorola-mz605.dtb "$out/xoom.dtb"
for v in hdmi usbhost; do cp "arch/arm/boot/dts/nvidia/tegra20-motorola-mz605-$v.dtb" "$out/xoom-$v.dtb"; done
echo "kernel $(cat include/config/kernel.release) is in $out"
