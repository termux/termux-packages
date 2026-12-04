TERMUX_PKG_HOMEPAGE="https://invent.kde.org/utilities/kwi"
TERMUX_PKG_DESCRIPTION="Modern and fast terminal for KDE Plasma and other desktops"
TERMUX_PKG_LICENSE="GPL-2.0-only, GPL-3.0-only, LGPL-2.1-only, LGPL-3.0-only"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.1.0"
TERMUX_PKG_SRCURL="https://download.kde.org/stable/kwi/${TERMUX_PKG_VERSION}/kwi-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256="64296e3eff3b51b1c0fdcd0d25b2441b205372a17330f3ade7a7e613b49806a7"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="kf6-kcolorscheme, kf6-kconfig, kf6-kconfigwidgets, kf6-kcoreaddons, kf6-kdbusaddons, kf6-kguiaddons, kf6-ki18n, kf6-kiconthemes, kf6-kio, kf6-kirigami, kf6-kitemmodels, kf6-knotifications, kf6-kparts, kf6-kpty, kf6-kwidgetsaddons, kf6-kwindowsystem, kf6-kxmlgui, kf6-qqc2-desktop-style, kirigami-addons, kirigami-app-components, libc++, libghostty-vt, qt6-qtbase, qt6-qtdeclarative, qt6-qtsvg"
TERMUX_PKG_BUILD_DEPENDS="extra-cmake-modules, qt6-qtshadertools"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_SYSTEM_NAME=Linux
-DKDE_INSTALL_QMLDIR=lib/qt6/qml
-DKDE_INSTALL_QTPLUGINDIR=lib/qt6/plugins
"

termux_pkg_auto_update() {
	local latest
	latest="$(curl -fsSL https://download.kde.org/stable/kwi/ | grep -oP 'href="\K[0-9]+(\.[0-9]+)+(?=/")' | sort -rV | head -n1)"
	termux_pkg_upgrade_version "$latest"
}

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DKF6_HOST_TOOLING=$TERMUX_PREFIX/opt/kf6/cross/lib/cmake/"
	fi
}
