TERMUX_PKG_HOMEPAGE="https://wiki.documentfoundation.org/DLP/Libraries/libzmf"
TERMUX_PKG_DESCRIPTION="a library for import of Zoner drawing and bitmap files"
TERMUX_PKG_LICENSE="MPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.0.3"
TERMUX_PKG_SRCURL="https://dev-www.libreoffice.org/src/libzmf/libzmf-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=bc1c07fc8187676717e5921134e266c8871165f42b0bb2c6c6e9e605a2f56d09
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="libicu, libpng, librevenge, zlib"
TERMUX_PKG_BUILD_DEPENDS="boost, cppunit"

termux_step_pre_configure() {
	local _libgcc_file="$($CC -print-libgcc-file-name)"
	local _libgcc_path="$(dirname $_libgcc_file)"
	local _libgcc_name="$(basename $_libgcc_file)"
	LDFLAGS+=" -L$_libgcc_path -l:$_libgcc_name"
}

termux_step_post_configure() {
	# Avoid overlinking
	sed -i 's/ -shared / -Wl,--as-needed\0/g' ./libtool
}

termux_step_post_massage() {
	# Do not forget to bump revision of reverse dependencies and rebuild them
	# after SOVERSION is changed.
	local _SOVERSION_GUARD_FILES="
lib/libzmf-0.0.so
"
	local f
	for f in ${_SOVERSION_GUARD_FILES}; do
		if [ ! -e "${f}" ]; then
			termux_error_exit "SOVERSION guard check failed."
		fi
	done
}
