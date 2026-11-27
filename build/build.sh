#!/usr/bin/env bash
set -e

# 1. Install Debian build dependencies (including gcc-12 for Debian 13 compatibility)
sudo apt update --fix-missing && sudo apt install -y build-essential clang flex bison g++ gawk \
gcc-12 g++-12 gettext git libncurses-dev libssl-dev libreadline-dev libsqlite3-dev \
libbz2-dev zlib1g-dev rsync unzip file wget curl autoconf-archive

# 2. Install pyenv and Python 2.7.18
if [ ! -d "$HOME/.pyenv" ]; then
  curl -fsSL https://pyenv.run | bash
fi
export PYENV_ROOT="$HOME/.pyenv"
export PATH="$PYENV_ROOT/shims:$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init -)"
pyenv install -s 2.7.18

# 3. Clone OpenWrt v19.07.9 and apply the TL-WR841N v14 patch
if [ ! -d "./openwrt/.git" ]; then
  git clone https://github.com/openwrt/openwrt --branch v19.07.9
fi
cd "./openwrt"
pyenv local 2.7.18

if [ ! -f "19.07-wr841nv14-wr840nv6.2.patch" ]; then
  wget https://openwrt.org/_media/media/tplink/tl-wr841/19.07-wr841nv14-wr840nv62.zip
  unzip -o 19.07-wr841nv14-wr840nv62.zip
  git apply 19.07-wr841nv14-wr840nv6.2.patch
fi

# 4. Update and install package feeds
./scripts/feeds update -a
./scripts/feeds install -a

cat << 'EOF' > .config
CONFIG_TARGET_ramips=y
CONFIG_TARGET_ramips_mt76x8=y
CONFIG_TARGET_ramips_mt76x8_DEVICE_tplink_tl-wr841n-v14=y
# CONFIG_KERNEL_CC_OPTIMIZE_FOR_PERFORMANCE is not set
CONFIG_KERNEL_CC_OPTIMIZE_FOR_SIZE=y
# CONFIG_KERNEL_CRASHLOG is not set
# CONFIG_KERNEL_DEBUG_FS is not set
# CONFIG_KERNEL_DEBUG_INFO is not set
# CONFIG_KERNEL_DEBUG_KERNEL is not set
# CONFIG_KERNEL_ELF_CORE is not set
# CONFIG_KERNEL_IP_MROUTE is not set
# CONFIG_KERNEL_KALLSYMS is not set
# CONFIG_KERNEL_MAGIC_SYSRQ is not set
CONFIG_KERNEL_SQUASHFS_FRAGMENT_CACHE_SIZE=2
# CONFIG_KERNEL_SWAP is not set
CONFIG_LUCI_SRCDIET=y
# CONFIG_PACKAGE_MAC80211_DEBUGFS is not set
# CONFIG_PACKAGE_MAC80211_MESH is not set
CONFIG_PACKAGE_cgi-io=y
# CONFIG_PACKAGE_kmod-lib-crc-ccitt is not set
# CONFIG_PACKAGE_kmod-ppp is not set
CONFIG_PACKAGE_libiwinfo-lua=y
CONFIG_PACKAGE_liblua=y
CONFIG_PACKAGE_liblucihttp=y
CONFIG_PACKAGE_liblucihttp-lua=y
# CONFIG_PACKAGE_libpthread is not set
CONFIG_PACKAGE_libubus-lua=y
CONFIG_PACKAGE_lua=y
CONFIG_PACKAGE_luci-app-firewall=y
CONFIG_PACKAGE_luci-base=y
CONFIG_PACKAGE_luci-lib-ip=y
CONFIG_PACKAGE_luci-lib-jsonc=y
CONFIG_PACKAGE_luci-lib-nixio=y
CONFIG_PACKAGE_luci-mod-admin-full=y
CONFIG_PACKAGE_luci-mod-network=y
CONFIG_PACKAGE_luci-mod-status=y
CONFIG_PACKAGE_luci-mod-system=y
CONFIG_PACKAGE_luci-theme-bootstrap=y
# CONFIG_PACKAGE_openwrt-keyring is not set
# CONFIG_PACKAGE_opkg is not set
# CONFIG_PACKAGE_ppp is not set
CONFIG_PACKAGE_rpcd=y
CONFIG_PACKAGE_rpcd-mod-file=y
CONFIG_PACKAGE_rpcd-mod-iwinfo=y
CONFIG_PACKAGE_rpcd-mod-luci=y
CONFIG_PACKAGE_uhttpd=y
CONFIG_PACKAGE_uhttpd-mod-ubus=y
# CONFIG_PACKAGE_usign is not set
CONFIG_PACKAGE_wpad-basic=y
# CONFIG_PACKAGE_wpad-mini is not set
# CONFIG_SIGNATURE_CHECK is not set
# CONFIG_SIGNED_PACKAGES is not set
CONFIG_STRIP_KERNEL_EXPORTS=y
CONFIG_USE_MKLIBS=y
EOF
make defconfig

# 6. Link Python 2.7.18 into OpenWrt's host staging directory
mkdir -p staging_dir/host/bin
ln -sf "$HOME/.pyenv/versions/2.7.18/bin/python2.7" staging_dir/host/bin/python
ln -sf "$HOME/.pyenv/versions/2.7.18/bin/python2.7" staging_dir/host/bin/python2

# 7. Verify target symbol stuck and compile using gcc-12/g++-12
export CC="gcc-12"
export CXX="g++-12"
export CXXFLAGS="-O2"
grep "841n-v14=y" .config && make -j$(nproc) BUILD_LOG=1 HOSTCC="gcc-12" HOSTCXX="g++-12" HOSTCXXFLAGS="-O2"
