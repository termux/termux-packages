TERMUX_PKG_HOMEPAGE="https://invent.kde.org/pim/akregator"
TERMUX_PKG_DESCRIPTION="A Feed Reader by KDE"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="26.12.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://download.kde.org/stable/release-service/${TERMUX_PKG_VERSION}/src/akregator-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=7993280bffb61381ca1e2c793be1ec4332d50e76a2f297febe55ec26fb4ae343
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="grantleetheme, kdepim-addons, kf6-kcmutils, kf6-kcodecs, kf6-kcolorscheme, kf6-kconfig, kf6-kconfigwidgets, kf6-kcoreaddons, kf6-kcrash, kf6-ki18n, kf6-kiconthemes, kf6-kio, kf6-knotifications, kf6-knotifyconfig, kf6-kparts, kf6-kstatusnotifieritem, kf6-ktexttemplate, kf6-kuserfeedback, kf6-kwidgetsaddons, kf6-kxmlgui, kf6-syndication, kontactinterface, ktextaddons, libc++, libkdepim, messagelib, pimcommon, qt6-qtbase, qt6-qtwebengine"
TERMUX_PKG_BUILD_DEPENDS="extra-cmake-modules, kf6-kdoctools"
# kdepim-addons depends on qt6-qtwebengine
# qt6-qtwebengine is not supported on the i686 architecture
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_SYSTEM_NAME=Linux
-DKDE_INSTALL_QMLDIR=lib/qt6/qml
-DKDE_INSTALL_QTPLUGINDIR=lib/qt6/plugins
"

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DKF6_HOST_TOOLING=$TERMUX_PREFIX/opt/kf6/cross/lib/cmake/"
	fi
}
