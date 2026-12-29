TERMUX_PKG_HOMEPAGE=https://github.com/dofuuz/python-soxr
TERMUX_PKG_DESCRIPTION="Fast and high quality sample-rate conversion library for Python"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_MAINTAINER="DevGitPit <106362593+DevGitPit@users.noreply.github.com>"
TERMUX_PKG_VERSION=1.2.0
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/dofuuz/python-soxr/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=7de91defa4f9a2b3fdc5b06a0c1aa8d3feef1baf0593de4468f1c7d656006514
TERMUX_PKG_DEPENDS="python, python-numpy, python-pip, libc++, libsoxr"
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="wheel, nanobind"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_configure() {
	termux_setup_cmake
	export SETUPTOOLS_SCM_PRETEND_VERSION="${TERMUX_PKG_VERSION}"
	export SKBUILD_CMAKE_DEFINE="USE_SYSTEM_LIBSOXR=ON;SOXR_LIBRARY=$TERMUX_PREFIX/lib/libsoxr.so;SOXR_INCLUDE_DIR=$TERMUX_PREFIX/include;PYSOXR_STUB_GEN=OFF"

	# Android/bionic doesn't implicitly export host-process symbols to
	# dlopen'd extensions the way glibc does with -rdynamic, so the compiled
	# extension can't resolve core CPython C-API symbols (e.g.
	# PyExc_ImportError) at runtime without an explicit libpython link.
	LDFLAGS+=" -Wl,--no-as-needed -lpython${TERMUX_PYTHON_VERSION}"
}
