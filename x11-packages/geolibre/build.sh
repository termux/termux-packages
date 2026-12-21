TERMUX_PKG_HOMEPAGE="https://geolibre.app"
TERMUX_PKG_DESCRIPTION="Lightweight and cloud-native GIS platform"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="3.15.0"
TERMUX_PKG_SRCURL="https://github.com/opengeos/GeoLibre/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=b7b1c02f90ba5a24ba9fc319c560f0866cc6c5766bef82d7eb55d5bf8ffdf30d
TERMUX_PKG_AUTO_UPDATE=true

termux_step_pre_configure() {
	# termux_setup_nodejs
	# termux_setup_rust
	termux_error_exit "Work in progress. Will exit without building for now."
}
