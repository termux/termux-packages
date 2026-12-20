TERMUX_PKG_HOMEPAGE="https://git-cliff.org"
TERMUX_PKG_DESCRIPTION="A highly customizable changelog generator that follows Conventional Commit specifications"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2.14.2"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/orhun/git-cliff/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=fbbb1f8ade8e9affeaacd632bedc94ac898fb726516f2f5a86d1bfba947635f4
TERMUX_PKG_DEPENDS="libgit2, zlib"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust

	# system libraries link
	export LIBGIT2_NO_VENDOR=1
	export LIBZ_SYS_STATIC=0
}

termux_step_make() {
	cargo build \
		--jobs "$TERMUX_PKG_MAKE_PROCESSES" \
		--target "$CARGO_TARGET_NAME" \
		--release \
		--package git-cliff
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX/bin" "target/${CARGO_TARGET_NAME}/release/git-cliff"
}
