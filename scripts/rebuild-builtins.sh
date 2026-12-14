#!/usr/bin/env bash
# The prebuilt compiler runtime (libclang_rt.builtins-arm-android.a) that gets linked into
# every library is built with NEON and D16-D31. Build the same functions again for the
# Tegra 2 and put them in its place.
#
#   rebuild-builtins.sh ARCHIVE COMPILER_RT_SOURCE CLANG AR BIONIC_LIBC
set -euo pipefail
archive=$1 rt=$2/lib/builtins clang=$3 ar=$4 libc=$5
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT

flags=(--target=armv7a-linux-androideabi29 -march=armv7-a -mfpu=vfpv3-d16 -mfloat-abi=softfp -mthumb
  -O2 -fPIC -ffunction-sections -fdata-sections -fvisibility=hidden -fno-builtin -fomit-frame-pointer
  -DVISIBILITY_HIDDEN -DCOMPILER_RT_HAS_ATOMICS=1 -nostdlibinc -I"$rt"
  -isystem "$libc/include" -isystem "$libc/kernel/uapi" -isystem "$libc/kernel/uapi/asm-arm"
  -isystem "$libc/kernel/android/uapi")

objects=()
while read -r member; do
  case $member in *.o) ;; *) continue ;; esac
  name=${member%.o}
  if [[ -f $rt/arm/$name ]]; then src=$rt/arm/$name
  elif [[ -f $rt/$name ]]; then src=$rt/$name
  else echo "no source for $member" >&2; exit 1; fi
  "$clang" "${flags[@]}" -c "$src" -o "$work/$member"
  objects+=("$work/$member")
done < <("$ar" t "$archive")

rm -f "$work/new.a"
"$ar" rcs "$work/new.a" "${objects[@]}"
cp "$work/new.a" "$archive"
echo "rebuilt ${#objects[@]} objects: $archive"
