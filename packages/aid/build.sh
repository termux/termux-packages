TERMUX_PKG_HOMEPAGE=https://github.com/tab-gl/aid-cli
TERMUX_PKG_DESCRIPTION="Ace ID CLI: sign in and manage Ace ID sessions from the terminal"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Ace Yash <aceyash-dev@proton.me>"
TERMUX_PKG_VERSION="2.2.1"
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
		aarch64) _AID_SHA256=ec5670e5d6c7b47ce99c023b2b11abbe7a5e21f8adbb4236b0d9459741977b50 ;;
		arm) _AID_SHA256=fcd38290b78f5d69f8ee1bbe48768e9585c607b4eae626babd70a4f05a7ef2f1 ;;
		x86_64) _AID_SHA256=26082d7cee46ee283a66868e765088effe7cbfe1961ef5d650f607ccb2f5f198 ;;
	esac
	termux_download \
		"https://dl.ace-base.cc/aid/v${TERMUX_PKG_VERSION}/${_AID_ASSET}" \
		"$TERMUX_PKG_CACHEDIR/${_AID_ASSET}" \
		"$_AID_SHA256"
}

termux_step_make_install() {
	install -Dm755 "$TERMUX_PKG_CACHEDIR/${_AID_ASSET}" "$TERMUX_PREFIX/bin/aid"
}
