TERMUX_PKG_HOMEPAGE=https://gitlab.freedesktop.org/mstoeckl/waypipe
TERMUX_PKG_DESCRIPTION="A proxy for Wayland clients"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_LICENSE_FILE="LICENSE.GPLv3"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.11.4"
TERMUX_PKG_SRCURL="https://gitlab.freedesktop.org/mstoeckl/waypipe/-/archive/v${TERMUX_PKG_VERSION}/waypipe-v${TERMUX_PKG_VERSION}.tar.bz2"
TERMUX_PKG_SHA256=980dbb43defee6b8fa9e4771d88dca695b2152f26b78b4fce025c1a19d7ab558
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="liblz4, zstd"
TERMUX_PKG_BUILD_DEPENDS="scdoc"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--bin waypipe
--no-default-features
--features lz4,zstd
"

termux_step_pre_configure() {
	termux_setup_rust
	cargo install --force --locked bindgen-cli

	export BINDGEN_EXTRA_CLANG_ARGS="--target=${CCTERMUX_HOST_PLATFORM} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -I${TERMUX_PREFIX}/include"
	export WAYPIPE_VERSION="$(printf '%s\nfeatures:\n  lz4: true\n  zstd: true\n  dmabuf: false\n  video: false' "${TERMUX_PKG_VERSION}")"
}

termux_step_configure() {
	:
}

termux_step_post_make_install() {
	scdoc < waypipe.scd > waypipe.1
	install -Dm600 waypipe.1 "${TERMUX_PREFIX}/share/man/man1/waypipe.1"
}
