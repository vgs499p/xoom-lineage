#!/usr/bin/env bash
# Our changes on top of the synced source: device tree, patches, and the prebuilt
# compiler libraries built again without NEON. Runs before the mtimes are set.
set -euo pipefail
: "${SRC:?}" "${GITHUB_WORKSPACE:?}"
here=$GITHUB_WORKSPACE

mkdir -p "$SRC/device/motorola"
cp -R "$here/device/motorola/mz605" "$SRC/device/motorola/"

while read -r patch; do
  project=$(dirname "${patch#"$here"/patches/}")
  echo "Patching $project: $(basename "$patch")"
  patch -d "$SRC/$project" -p1 --fuzz=0 --no-backup-if-mismatch < "$patch"
done < <(find "$here/patches" -name '*.patch' | sort)

# The runtime sources of the LLVM release the prebuilt clang (12.0.7) is based on.
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
fetch() {  # fetch NAME SHA256
  curl -fsSL "https://github.com/llvm/llvm-project/releases/download/llvmorg-12.0.1/$1-12.0.1.src.tar.xz" -o "$work/$1.tar.xz"
  echo "$2  $work/$1.tar.xz" | sha256sum -c -
  mkdir "$work/$1"; tar xf "$work/$1.tar.xz" -C "$work/$1" --strip-components=1
}
fetch compiler-rt b4c8d5f2a802332987c1c0a95b5afb35b1a66a96fe44add4e4ed4792c4cba0a4
fetch libunwind 0bea6089518395ca65cf58b0a450716c5c99ce1f041079d3aa42d280ace15ca4

llvm=$SRC/prebuilts/clang/host/linux-x86/clang-r416183b1
linux=$llvm/lib64/clang/12.0.7/lib/linux
bash "$here/scripts/rebuild-builtins.sh" "$linux/libclang_rt.builtins-arm-android.a" \
  "$work/compiler-rt" "$llvm/bin/clang" "$llvm/bin/llvm-ar" "$SRC/bionic/libc"
bash "$here/scripts/rebuild-unwinder.sh" "$linux/arm/libunwind.a" \
  "$work/libunwind" "$llvm/bin/clang" "$llvm/bin/llvm-ar" "$SRC/bionic/libc"
