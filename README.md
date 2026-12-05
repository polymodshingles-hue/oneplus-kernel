# OnePlus 7 Pro NetHunter kernel (LineageOS 23.2)

Reproducible build of the Kali NetHunter kernel for the OnePlus 7 Pro (`guacamole`, SM8150) running LineageOS 23.2 nightlies from September 2026 onward.

## Why this exists

The official prebuilt NetHunter kernel (`4.14.357-v0lk3n-SM8150_OP7Serie-LOS_23.2+`, built 2026-06-27) does not boot on current LineageOS 23.2. The device drops back to fastboot about 10 seconds after `fastboot boot`.

On 2026-08-30 LineageOS changed its sm8150 kernel and boot image:

- `init: Add CONFIG_INITRAMFS_IGNORE_SKIP_FLAG`
- `fs: proc: Add PROC_CMDLINE_APPEND_ANDROID_FORCE_NORMAL_BOOT`
- `arm64: dts: oplus: Remove fstab entries` (early mount now comes from the ramdisk)
- Boot ramdisk compressed as `lz4_legacy`

The June kernel has none of these options (`CONFIG_RD_LZ4` is also off), so it skips the ramdisk, finds no fstab in the device tree, and never mounts system.

## The fix

Build from V0lk3n's current source (`nethunter-lineage-23.2`, commit `d5dee6f`, 2026-09-12, which includes the LineageOS changes) with `nethunter/nethunter_defconfig` plus:

```
CONFIG_INITRAMFS_IGNORE_SKIP_FLAG=y
CONFIG_PROC_CMDLINE_APPEND_ANDROID_FORCE_NORMAL_BOOT=y
CONFIG_RD_LZ4=y
CONFIG_EROFS_FS=y
CONFIG_QCA_CLD_WLAN=y   # built in, so a vendor wlan.ko version mismatch does not matter
```

## Two ways to build

1. **On the phone itself** (native arm64, inside the NetHunter Kali chroot): `scripts/build-on-device.sh`
2. **GitHub Actions** (x86 cross-compile, Google clang r563880c): `.github/workflows/build.yml`. Every push builds and publishes `Image`, `.config` and modules as a release.

## Install

The `Image` is swapped into the device's own (Magisk-patched) LineageOS boot image with `magiskboot`, keeping LineageOS's ramdisk and dtb:

```
magiskboot unpack boot.img
cp Image kernel
magiskboot repack boot.img new-boot.img
fastboot boot new-boot.img      # test first, nothing is flashed
fastboot flash boot_b new-boot.img
```

Always keep a known-good boot image to restore.

## Credits

Kernel source and NetHunter patches: [V0lk3n](https://github.com/V0lk3n/nethunter_kernel_oneplus_sm8150), LineageOS, Kali NetHunter. This repo only holds build scripts and notes. The kernel is GPL-2.0.
