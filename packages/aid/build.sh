TERMUX_PKG_HOMEPAGE=https://github.com/tab-gl/aid-cli
TERMUX_PKG_DESCRIPTION="Ace ID CLI: sign in and manage Ace ID sessions from the terminal"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Ace Yash <aceyash-dev@proton.me>"
TERMUX_PKG_VERSION="2.2.2"
TERMUX_PKG_SKIP_SRC_EXTRACT=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_AUTO_UPDATE=false

# The release publishes one prebuilt static binary per Android ABI; there is no
# source tarball to build, so pick the asset for $TERMUX_ARCH and verify it
# against the SHA-256 from the release's SHA256SUMS.
termux_step_pre_configure() {
	case "$TERMUX_ARCH" in
		aarch64) _AID_ASSET=aid-aarch64-linux-android ;;
		arm) _AID_ASSET=aid-armv7-linux-androideabi ;;
		x86_64) _AID_ASSET=aid-x86_64-linux-android ;;
		*) termux_error_exit "Unsupported architecture: $TERMUX_ARCH" ;;
	esac
	case "$TERMUX_ARCH" in
		aarch64) _AID_SHA256=cde0b9a1a8bd69076043f09aabedb6eca4a9d445cb858cfcfc6c2f044bb8a2fc ;;
		arm) _AID_SHA256=6ddabfb8d4f8a587a66773dec1da1b78ac025ccef3f2870615a2b49f152571b9 ;;
		x86_64) _AID_SHA256=8287e6beaabaf849dffb66f742feb0e5c9f7995cfe990c198f076e09e22da20e ;;
	esac
	termux_download \
		"https://dl.ace-base.cc/aid/v${TERMUX_PKG_VERSION}/${_AID_ASSET}" \
		"$TERMUX_PKG_CACHEDIR/${_AID_ASSET}" \
		"$_AID_SHA256"
}

termux_step_make_install() {
	install -Dm755 "$TERMUX_PKG_CACHEDIR/${_AID_ASSET}" "$TERMUX_PREFIX/bin/aid"
}
