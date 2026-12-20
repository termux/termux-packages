TERMUX_PKG_HOMEPAGE="https://www.freedesktop.org/wiki/Software/libinput/"
TERMUX_PKG_DESCRIPTION="Library to handle input devices in display servers and other applications"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Libraries"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="COPYING"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.33.1"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="git+https://gitlab.freedesktop.org/libinput/libinput"
TERMUX_PKG_GIT_BRANCH="${TERMUX_PKG_VERSION}"
TERMUX_PKG_DEPENDS="libevdev, libudev-zero, mtdev"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Ddebug-gui=false
-Ddocumentation=false
-Dlibwacom=false
-Dlua-plugins=disabled
-Dtests=false
-Dzshcompletiondir=no
"
# Android has no udev daemon, and the python helper tools need extra modules.
TERMUX_PKG_RM_AFTER_INSTALL="
lib/udev
libexec/libinput/libinput-analyze-*
libexec/libinput/libinput-list-kernel-devices
libexec/libinput/libinput-measure-*
libexec/libinput/libinput-replay
libexec/libinput/libinput-test
share/man/man1/libinput-analyze-*.1
share/man/man1/libinput-list-kernel-devices.1
share/man/man1/libinput-measure-*.1
share/man/man1/libinput-replay.1
share/man/man1/libinput-test.1
"

termux_step_pre_configure() {
	# libinput calls index()/rindex() without including <strings.h>, and
	# bionic no longer declares them for clang's C99 mode.
	CFLAGS+=" -Drindex=strrchr -Dindex=strchr"
}
