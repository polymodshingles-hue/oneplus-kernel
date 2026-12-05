#!/bin/bash
# Native on-device NetHunter kernel build for OnePlus 7 Pro (LineageOS 23.2)
# Run as root inside the NetHunter Kali chroot. Output: /root/work/kbuild/dist
set -e
mkdir -p /root/work/kbuild
exec > /root/work/kbuild/build.log 2>&1
export DEBIAN_FRONTEND=noninteractive
echo "[$(date)] deps"
apt-get update -qq
apt-get install -y -qq git make bc bison flex libssl-dev libelf-dev cpio python3 python-is-python3 clang lld llvm device-tree-compiler gcc-arm-linux-gnueabi kmod zstd
clang --version | head -1
cd /root/work/kbuild
if [ ! -d k ]; then
  echo "[$(date)] clone"
  git clone --depth 1 --recurse-submodules --shallow-submodules -b nethunter-lineage-23.2 https://github.com/V0lk3n/nethunter_kernel_oneplus_sm8150 k
fi
cd k
git log -1 --format="source commit %H %cd"
# qcacld-3.0 flattens headers into inc/ via symlinks; the frame-injection headers are missing there
for f in drivers/staging/qcacld-3.0/core/hdd/inc/wlan_hdd_frame_inject*.h drivers/staging/qcacld-3.0/core/wma/inc/wma_frame_inject.h; do ln -sf "../${f#drivers/staging/qcacld-3.0/}" "drivers/staging/qcacld-3.0/inc/$(basename $f)"; done
mkdir -p out
cp nethunter/nethunter_defconfig out/.config
# Options current LineageOS 23.2 boot images need (missing from the June prebuilt)
scripts/config --file out/.config -e INITRAMFS_IGNORE_SKIP_FLAG -e PROC_CMDLINE_APPEND_ANDROID_FORCE_NORMAL_BOOT -e RD_LZ4 -e EROFS_FS -e EROFS_FS_XATTR -e EROFS_FS_POSIX_ACL -e EROFS_FS_SECURITY -e EROFS_FS_ZIP -e QCA_CLD_WLAN
M="ARCH=arm64 O=out LLVM=1 LLVM_IAS=1 CROSS_COMPILE_ARM32=arm-linux-gnueabi- CROSS_COMPILE_32=arm-linux-gnueabi- KCFLAGS=-Wno-error"
make $M olddefconfig
echo "== verify"; grep -E "INITRAMFS_IGNORE_SKIP_FLAG|FORCE_NORMAL_BOOT|CONFIG_RD_LZ4|CONFIG_EROFS_FS=|QCA_CLD_WLAN=" out/.config
echo "[$(date)] build"
make $M -j8 Image modules
mkdir -p /root/work/kbuild/dist && rm -rf /root/work/kbuild/dist/*
cp out/arch/arm64/boot/Image out/.config /root/work/kbuild/dist/
make $M INSTALL_MOD_PATH=/root/work/kbuild/dist/mods INSTALL_MOD_STRIP=1 modules_install
strings out/arch/arm64/boot/Image | grep -m1 "Linux version"
echo "[$(date)] BUILD_OK"
