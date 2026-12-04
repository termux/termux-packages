TERMUX_PKG_HOMEPAGE="https://invent.kde.org/libraries/kirigami-app-components"
TERMUX_PKG_DESCRIPTION="Kirigami addons and modules necessary to do a full featured KDE application"
TERMUX_PKG_LICENSE="LGPL-2.1-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.1.1"
TERMUX_PKG_SRCURL="https://download.kde.org/stable/kirigami-app-components/kirigami-app-components-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=f68f4d082933213d82b805217f2fa0690f51df7d00214ddb873812a60a6b830b
TERMUX_PKG_DEPENDS="kf6-kconfig, kf6-kcoreaddons, kf6-kguiaddons, kf6-ki18n, kf6-kirigami, kf6-kitemmodels, libc++, qt6-qtbase, qt6-qtdeclarative"
TERMUX_PKG_BUILD_DEPENDS="extra-cmake-modules"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_TESTING=OFF
-DCMAKE_SYSTEM_NAME=Linux
-DKDE_INSTALL_QMLDIR=lib/qt6/qml
-DKDE_INSTALL_QTPLUGINDIR=lib/qt6/plugins
"
