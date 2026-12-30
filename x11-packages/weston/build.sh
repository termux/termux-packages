TERMUX_PKG_HOMEPAGE="https://gitlab.freedesktop.org/wayland/weston"
TERMUX_PKG_DESCRIPTION="A lightweight and functional Wayland compositor"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="16.0.2"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://gitlab.freedesktop.org/wayland/weston/-/archive/${TERMUX_PKG_VERSION}/weston-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=789d1254ccc6a7c04cd25be717eba1bdd7d14f14d43cff980a5536d60cdf25a5
TERMUX_PKG_DEPENDS="freerdp, libaml, libandroid-shmem, libcairo, libdisplay-info, libevdev, libglvnd, libinput, libneatvnc, libseat, libudev-zero, libwayland, libwebp, libxcb, libxcursor, libxkbcommon, littlecms, pango, xcb-util-cursor"
TERMUX_PKG_RECOMMENDS="mesa"
TERMUX_PKG_SUGGESTS="vulkan-loader"
TERMUX_PKG_BUILD_DEPENDS="libwayland-cross-scanner, libwayland-protocols, lua55, mesa, pipewire, vulkan-headers, vulkan-loader-generic"
TERMUX_PKG_AUTO_UPDATE=true
# Weston uses x.y.9z and x.9y.9z versions as unstable prereleases, do not update to them.
TERMUX_PKG_UPDATE_VERSION_REGEXP='^\d+(?:\.[0-8]?\d){2}$'
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dbackend-drm=true
-Drenderer-gl=true
-Drenderer-vulkan=true
-Dbackend-default=headless
-Dxwayland-path=$TERMUX_PREFIX/bin/Xwayland
-Dsystemd=false
-Dsimple-clients=damage,shm,touch
-Ddemo-clients=false
-Dtests=false
"

termux_step_pre_configure() {
	termux_setup_wayland_cross_pkg_config_wrapper

	export LDFLAGS+=" -landroid-shmem"
}
