TERMUX_PKG_HOMEPAGE=https://magicant.github.io/yash/
TERMUX_PKG_DESCRIPTION="Yet another shell, a POSIX-compliant command-line shell"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="Jules Amonith <examosa@fastmail.com>"
TERMUX_PKG_VERSION="2.61"
TERMUX_PKG_SRCURL="https://github.com/magicant/yash/releases/download/${TERMUX_PKG_VERSION}/yash-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=a214966f4ff8b293aa5521a4d3ef6e87d707579eee616aa2f8218edaa920d447
TERMUX_PKG_DEPENDS="libandroid-support, ncurses"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_configure() {
	# yash does *not* use GNU Autotools
	# https://github.com/magicant/yash/blob/refs/tags/2.61/configure
	YASH_GETCWD_AUTO_MALLOC=yes \
	./configure \
		--prefix="${TERMUX__PREFIX}" \
		--host="${TERMUX_HOST_PLATFORM}" \
		--disable-nls
}

termux_step_post_configure() {
	# On-device builds link against host libc (API >= 26), where configure's
	# manual prototypes bypass <pwd.h> availability guards.
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" && "${TERMUX_PKG_API_LEVEL}" -lt 26 ]]; then
		sed -i '/^#endif$/i #undef HAVE_GETPWENT' config.h
	fi
}
