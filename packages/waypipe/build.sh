TERMUX_PKG_HOMEPAGE="https://gitlab.freedesktop.org/mstoeckl/waypipe"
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

termux_step_pre_configure() {
	termux_setup_rust

	cargo install --force --locked bindgen-cli
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "false" ]]; then
		export BINDGEN_EXTRA_CLANG_ARGS="--target=${CCTERMUX_HOST_PLATFORM} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -isystem ${TERMUX_STANDALONE_TOOLCHAIN}/sysroot/usr/include/${TERMUX_HOST_PLATFORM}"
	fi
}

termux_step_configure() {
	:
}

termux_step_make() {
	local version
	version="$(printf '%s\nfeatures:\n  lz4: true\n  zstd: true\n  dmabuf: false\n  video: false' "${TERMUX_PKG_VERSION}")"

	WAYPIPE_VERSION="${version}" cargo build \
		--jobs "${TERMUX_PKG_MAKE_PROCESSES}" \
		--target "${CARGO_TARGET_NAME}" \
		--release \
		--bin waypipe \
		--no-default-features \
		--features lz4,zstd

	scdoc < waypipe.scd > waypipe.1
}

termux_step_make_install() {
	install -Dm755 "target/${CARGO_TARGET_NAME}/release/waypipe" \
		"${TERMUX_PREFIX}/bin/waypipe"
	install -Dm644 waypipe.1 \
		"${TERMUX_PREFIX}/share/man/man1/waypipe.1"
}
