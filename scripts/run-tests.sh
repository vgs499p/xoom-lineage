#!/usr/bin/env bash
# Run the built C library, ART and our tests on an emulated Cortex-A9 without NEON and D16-D31.
#   run-tests.sh PRODUCT_OUT      (needs root, qemu-user-static and its binfmt entry)
set -euo pipefail
out=$1
export QEMU_CPU=cortex-a9,neon=off,vfp-d32=off

# The emulator has to refuse NEON, or a pass below means nothing.
check=$(mktemp -d)
echo 'int main(void) { __asm__ volatile(".fpu neon\n veor q0, q0, q0"); return 0; }' > "$check/neon.c"
echo 'int main(void) { __asm__ volatile(".fpu vfpv3\n vmov.f64 d16, d0"); return 0; }' > "$check/d16.c"
echo 'int main(void) { return 0; }' > "$check/plain.c"
for t in neon d16 plain; do arm-linux-gnueabihf-gcc -static -marm "$check/$t.c" -o "$check/$t"; done
qemu-arm-static "$check/plain"
for t in neon d16; do
  if qemu-arm-static "$check/$t" 2>/dev/null; then echo "the emulator accepts $t code" >&2; exit 1; fi
done
echo "The emulator refuses NEON and D16-D31"

root=$(mktemp -d)
mkdir -p "$root"/{apex,data/local/tmp,data/dalvik-cache,dev,proc,tmp}
cp -a "$out/system" "$root/system"
cp -a "$out"/system/apex/com.android.* "$root/apex/"
mount -t proc proc "$root/proc"; mount --bind /dev "$root/dev"
trap 'umount "$root/proc" "$root/dev"' EXIT

art=/apex/com.android.art i18n=/apex/com.android.i18n
run() {
  /usr/bin/env -i PATH=/system/bin:$art/bin QEMU_CPU="$QEMU_CPU" \
    ANDROID_ROOT=/system ANDROID_DATA=/data ANDROID_ART_ROOT=$art ANDROID_I18N_ROOT=$i18n \
    ANDROID_TZDATA_ROOT=/apex/com.android.tzdata ANDROID_LOG_TAGS='*:w' \
    LD_LIBRARY_PATH=$art/lib:/apex/com.android.runtime/lib/bionic:$i18n/lib:/apex/com.android.conscrypt/lib:/system/lib \
    /usr/bin/timeout 1800 /usr/sbin/chroot "$root" "$@"
}
boot=$art/javalib/core-oj.jar:$art/javalib/core-libart.jar:$art/javalib/okhttp.jar:$art/javalib/bouncycastle.jar:$art/javalib/apache-xml.jar:$i18n/javalib/core-icu4j.jar
vm() { run $art/bin/dalvikvm "-Xbootclasspath:$boot" "-Xbootclasspath-locations:$boot" "$@" -cp /system/framework/xoom-nosimd-test.jar NoSimdTest; }

status=0
check() { echo "== $1"; shift; if "$@"; then echo "ok"; else echo "FAILED ($?)"; status=1; fi; }
check "C library, compiler runtime, unwinder" run /system/bin/xoom-native-test
check "ART, interpreter only" vm -Xint
check "ART, compiling everything" vm -Xusejit:true -Xjitthreshold:0
exit $status
