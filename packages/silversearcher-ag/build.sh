TERMUX_PKG_HOMEPAGE=https://geoff.greer.fm/ag/
TERMUX_PKG_DESCRIPTION="Fast grep-like program, alternative to ack-grep"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=3.0.0
TERMUX_PKG_SRCURL="https://github.com/ggreer/the_silver_searcher/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=50febb843ebba736713e040a928089223dca49999d6b7bbbc9fecb90babac6ec
TERMUX_PKG_DEPENDS="pcre2, liblzma, zlib"

termux_step_pre_configure() {
	autoreconf -fi
}
