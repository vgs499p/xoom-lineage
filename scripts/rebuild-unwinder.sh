#!/usr/bin/env bash
# The prebuilt unwinder (libunwind.a, linked into libc.so and others) is built with NEON too.
# Build it again for the Tegra 2. What stays: saveVFPv3 and restoreVFPv3, which only run for
# functions that use d16-d31, and nothing in this build does.
#
#   rebuild-unwinder.sh ARCHIVE LIBUNWIND_SOURCE CLANG AR BIONIC_LIBC
set -euo pipefail
archive=$1 src=$2 clang=$3 ar=$4 libc=$5
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

flags=(--target=armv7a-linux-androideabi29 -march=armv7-a -mfpu=vfpv3-d16 -mfloat-abi=softfp -mthumb
  -O2 -fPIC -funwind-tables -ffunction-sections -fdata-sections -fvisibility=hidden -DNDEBUG
  -D_LIBUNWIND_IS_NATIVE_ONLY -D_LIBUNWIND_HIDE_SYMBOLS -nostdlibinc -I"$src/include"
  -isystem "$libc/include" -isystem "$libc/kernel/uapi" -isystem "$libc/kernel/uapi/asm-arm"
  -isystem "$libc/kernel/android/uapi")

objects=()
while read -r member; do
  case $member in *.o) ;; *) continue ;; esac
  name=${member%.o}
  case $name in
    *.cpp) lang=(-std=c++11 -fno-exceptions -fno-rtti -nostdinc++) ;;
    *.c) lang=(-std=c99 -fexceptions) ;;
    *) lang=() ;;
  esac
  "$clang" "${flags[@]}" "${lang[@]}" -c "$src/src/$name" -o "$work/$member"
  objects+=("$work/$member")
done < <("$ar" t "$archive")

rm -f "$work/new.a"
"$ar" rcs "$work/new.a" "${objects[@]}"
cp "$work/new.a" "$archive"
echo "rebuilt ${#objects[@]} objects: $archive"
