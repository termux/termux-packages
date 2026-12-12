TERMUX_PKG_HOMEPAGE="https://github.com/air-verse/air"
TERMUX_PKG_DESCRIPTION="Live reload for Go apps - rebuilds and restarts your binary on file change"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.67.5"
TERMUX_PKG_SRCURL="https://github.com/air-verse/air/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=c7d8fdd7e6c0e5f4ec0ca8dc25d7887656d4df64cef38b6b05b0ae958cfed9ba
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	termux_setup_golang

	go build \
		-trimpath \
		-ldflags="-s -w -X main.version=${TERMUX_PKG_VERSION}" \
		-o air \
		.
}

termux_step_make_install() {
	install -Dm755 air "$TERMUX_PREFIX/bin/air"
	install -Dm644 README.md "$TERMUX_PREFIX/share/doc/air/README.md"
}
