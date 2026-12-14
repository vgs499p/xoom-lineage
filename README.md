# LineageOS 19.1 for the Motorola Xoom

Android 12L as a low-memory (Go) build for the Xoom MZ60x, on mainline Linux 7.3.8. Not bootable yet: this repository can only do the small test build.

The Xoom's Tegra 2 has no NEON and only 16 of the 32 double registers, and Android stopped supporting that after version 8. So:

* `patches/` changes ART, bionic, libjpeg-turbo and PFFFT to work without them, and gives the build system its plain `armv7-a` back.
* `scripts/rebuild-builtins.sh` and `scripts/rebuild-unwinder.sh` replace two prebuilt compiler libraries that contain NEON.
* `scripts/scan-simd.py` checks every built library for instructions the Tegra 2 does not have.
* `scripts/run-tests.sh` runs bionic and ART on an emulated Cortex-A9 without NEON.
* `kernel/` holds the kernel's patches, its config, and `android.config` with what Android needs on top.
* `device/` is the device tree.

The *Test build* workflow runs all of this. No Motorola or Nvidia files are in here.
