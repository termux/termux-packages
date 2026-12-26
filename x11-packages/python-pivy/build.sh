TERMUX_PKG_HOMEPAGE="https://github.com/coin3d/pivy"
TERMUX_PKG_DESCRIPTION="Python bindings for Coin3D"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Python"
TERMUX_PKG_LICENSE="ISC"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.6.12"
TERMUX_PKG_SRCURL="https://github.com/coin3d/pivy/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=1b1d7108cda96dd685c652eeb3c879b51ab0ec0d92ab061955c458e61863be6c
TERMUX_PKG_DEPENDS="coin3d, libc++, python"
TERMUX_PKG_SETUP_PYTHON=true
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="setuptools, wheel"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_cmake
	termux_setup_ninja
	# Bionic needs extension modules to link libpython explicitly
	LDFLAGS+=" -Wl,--no-as-needed,-lpython${TERMUX_PYTHON_VERSION},--as-needed"
}

# Upstream setup.py does the whole build, so skip the CMake steps
termux_step_configure() {
	:
}

termux_step_make() {
	:
}

termux_step_make_install() {
	CMAKE_PREFIX_PATH="$TERMUX_PREFIX" pip install . \
		--no-deps --no-build-isolation --prefix="$TERMUX_PREFIX"
}
