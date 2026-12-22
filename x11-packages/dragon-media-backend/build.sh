TERMUX_PKG_HOMEPAGE="https://invent.kde.org/libraries/dragon-media-backend"
TERMUX_PKG_DESCRIPTION="KDE audio playback library using SDL3, FFmpeg and kissfft"
TERMUX_PKG_LICENSE="LGPL-2.1, LGPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.91.0"
TERMUX_PKG_SRCURL="https://invent.kde.org/libraries/dragon-media-backend/-/archive/v${TERMUX_PKG_VERSION}/dragon-media-backend-v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=a92b1f497a3cdc17c1fcd7dc7920634a15f787b279736c5649415f0215da115f
TERMUX_PKG_DEPENDS="ffmpeg, kf6-kcoreaddons, kf6-ki18n, kf6-kio, kissfft, libc++, pulseaudio, qt6-qtbase, qt6-qtdeclarative, sdl3"
TERMUX_PKG_BUILD_DEPENDS="extra-cmake-modules, qcoro, qcoro-static"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
-DCMAKE_SYSTEM_NAME=Linux
-DKDE_INSTALL_QMLDIR=lib/qt6/qml
-DKDE_INSTALL_QTPLUGINDIR=lib/qt6/plugins
"

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DKF6_HOST_TOOLING=$TERMUX_PREFIX/opt/kf6/cross/lib/cmake/"
	fi
}
