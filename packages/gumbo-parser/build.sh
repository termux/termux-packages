TERMUX_PKG_HOMEPAGE=https://codeberg.org/gumbo-parser/gumbo-parser
TERMUX_PKG_DESCRIPTION="An HTML5 parsing library"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
# Revbump revdeps after updating
TERMUX_PKG_VERSION="0.14.2"
TERMUX_PKG_SRCURL="https://codeberg.org/gumbo-parser/gumbo-parser/archive/$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=69a9b706da7f0f66b646d4a6e115d33bf99ae208c18ce12029eded6d44e19e65
TERMUX_PKG_AUTO_UPDATE=true

termux_step_post_get_source() {
	# Do not forget to bump revision of reverse dependencies and rebuild them
	# after SOVERSION is changed.
	local _SOVERSION=4

	local e=$(sed -En 's/^AC_SUBST\(gumbo_version_info,\s*\[([0-9]+):([0-9]+):([0-9]+)\]\).*/\1-\3/p' \
			configure.ac)
	if [ ! "${e}" ] || [ "${_SOVERSION}" != "$(( "${e}" ))" ]; then
		termux_error_exit "SOVERSION guard check failed."
	fi
}

termux_step_pre_configure() {
	./autogen.sh
}
