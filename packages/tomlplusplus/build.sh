TERMUX_PKG_HOMEPAGE=https://marzer.github.io/tomlplusplus/
TERMUX_PKG_DESCRIPTION="Header-only TOML config file parser and serializer for C++ 17"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="3.5.2"
TERMUX_PKG_SRCURL="https://github.com/marzer/tomlplusplus/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=d1fda591467cdf06f61ccf977cafca726c23a383445cbf3c41c1ba2457d6af17
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_SYSTEM_NAME=Linux
"
