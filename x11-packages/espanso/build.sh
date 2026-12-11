TERMUX_PKG_HOMEPAGE="https://espanso.org"
TERMUX_PKG_DESCRIPTION="Cross-platform text expander written in Rust"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Utilities"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_LICENSE_FILE="../LICENSE"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2.4.1"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/espanso/espanso/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=3121627138be4b1f106b8dfd73fb4b7030ecb44c6a8f4e7628a1174b58e5cfe2
TERMUX_PKG_DEPENDS="gtk3, libc++, libx11, libxcb, libxkbcommon, libxtst, openssl, wxwidgets, xclip, xorg-setxkbmap"
TERMUX_PKG_BUILD_DEPENDS="xorgproto"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	export OPENSSL_INCLUDE_DIR="$TERMUX_PREFIX/include"
	export OPENSSL_LIB_DIR="$TERMUX_PREFIX/lib"
	export OPENSSL_NO_VENDOR=1
	# espanso-modulo runs this wx-config at build time to get flags
	export WX_CONFIG="$TERMUX_PREFIX/bin/wx-config"

	termux_setup_rust

	# Treat Android as Linux (X11/evdev backends, Linux-only crates and code
	# paths). These files are skipped on purpose and keep their Linux-only cfg:
	#   capabilities/mod.rs:   setcap based, the no-op fallback is wanted
	#   edition_check.rs:      needs loginctl, which Termux does not have
	#   cli/service/mod.rs:    selects the android service backend (patch)
	find "$TERMUX_PKG_SRCDIR" -type f \( -name "*.rs" -o -name "Cargo.toml" \) \
		! -path "$TERMUX_PKG_SRCDIR/espanso/src/capabilities/mod.rs" \
		! -path "$TERMUX_PKG_SRCDIR/espanso/src/cli/launcher/edition_check.rs" \
		! -path "$TERMUX_PKG_SRCDIR/espanso/src/cli/service/mod.rs" \
		-print0 | xargs -0 sed -i -E \
		-e 's|target_os ?= ?"linux"|any(target_os = "linux", target_os = "android")|g'

	# workspace root is a virtual manifest, install the espanso member
	TERMUX_PKG_SRCDIR+="/espanso"
	TERMUX_PKG_BUILDDIR="$TERMUX_PKG_SRCDIR"

	# https://github.com/termux/termux-packages/issues/8029
	if [[ "${TERMUX_ARCH}" == "x86_64" ]]; then
		local env_host=$(printf $CARGO_TARGET_NAME | tr a-z A-Z | sed s/-/_/g)
		export CARGO_TARGET_${env_host}_RUSTFLAGS+=" -C link-arg=$($CC -print-libgcc-file-name)"
	fi

	# cc-rs ignores CPPFLAGS, so pass $TERMUX_PREFIX/include (X11/XKBlib.h,
	# xkbcommon, ...) explicitly for the target C/C++ build.rs compilations
	local _cc_target="${CARGO_TARGET_NAME//-/_}"
	export "CFLAGS_${_cc_target}"="${CPPFLAGS} ${CFLAGS}"
	export "CXXFLAGS_${_cc_target}"="${CPPFLAGS} ${CXXFLAGS}"

	# clash with rust host build
	unset CFLAGS
}
