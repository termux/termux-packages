TERMUX_PKG_HOMEPAGE="https://doc.qt.io/qtforpython-6/"
TERMUX_PKG_DESCRIPTION="Official Python bindings for Qt6 (PySide6)"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Python"
TERMUX_PKG_LICENSE="LGPL-3.0, GPL-3.0"
TERMUX_PKG_LICENSE_FILE="LICENSES/LGPL-3.0-only.txt, LICENSES/GPL-3.0-only.txt"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="6.12.1"
TERMUX_PKG_SRCURL="https://github.com/pyside/pyside-setup/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=89b455f2c8b7d2172826bbc62f02e7c1d28232ba91f4cf3cd084c87ced052c22
TERMUX_PKG_DEPENDS="libc++, python, python-shiboken6, qt6-qtbase, qt6-qtsvg, qt6-qttools"
TERMUX_PKG_BUILD_DEPENDS="qt6-qtbase-cross-tools, qt6-qttools-cross-tools"
TERMUX_PKG_SETUP_PYTHON=true
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="setuptools, packaging, wheel"
TERMUX_PKG_HOSTBUILD=true

# The binding generator runs on the build machine
termux_step_host_build() {
	termux_setup_build_python
	termux_setup_cmake
	termux_setup_ninja

	# CI images lack libclang-dev, so overlay it on a copy of the host LLVM
	local _ver="$TERMUX_HOST_LLVM_MAJOR_VERSION" _llvm="$TERMUX_PKG_HOSTBUILD_DIR/llvm"
	termux_download_ubuntu_packages "libclang-$_ver-dev"
	mkdir -p "$_llvm"
	cp -as "$TERMUX_HOST_LLVM_BASE_DIR/." "$_llvm"
	# ClangConfig.cmake resolves symlinks, so the cmake files must be real copies
	rm -rf "$_llvm/lib/cmake"
	cp -rL "$TERMUX_HOST_LLVM_BASE_DIR/lib/cmake" "$_llvm/lib/cmake"
	cp -a --remove-destination "$TERMUX_PKG_HOSTBUILD_DIR/ubuntu_packages/usr/lib/llvm-$_ver/." "$_llvm"

	export LLVM_INSTALL_DIR="$_llvm"
	cmake -G Ninja -S "$TERMUX_PKG_SRCDIR/sources/shiboken6_generator" -B "$TERMUX_PKG_HOSTBUILD_DIR" \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_INSTALL_PREFIX="$TERMUX_PKG_HOSTBUILD_DIR/prefix" \
		-DCMAKE_PREFIX_PATH="$TERMUX_PREFIX/opt/qt6/cross/lib/cmake" \
		-DPython_EXECUTABLE="$TERMUX_BUILD_PYTHON_DIR/host-build-prefix/bin/python$TERMUX_PYTHON_VERSION" \
		-DBUILD_TESTS=OFF
	ninja -C "$TERMUX_PKG_HOSTBUILD_DIR" -j "$TERMUX_PKG_MAKE_PROCESSES" install
}

termux_step_pre_configure() {
	if $TERMUX_ON_DEVICE_BUILD; then
		termux_error_exit "Package '$TERMUX_PKG_NAME' is not available for on-device builds."
	fi
	export CLANG_INSTALL_DIR="$TERMUX_PKG_HOSTBUILD_DIR/llvm"
	# Bionic needs extension modules to link libpython explicitly
	LDFLAGS+=" -Wl,--no-as-needed,-lpython${TERMUX_PYTHON_VERSION},--as-needed"
}

termux_step_configure() {
	termux_setup_cmake
	termux_setup_ninja

	local _pyv="$TERMUX_PYTHON_VERSION"
	local _hostpy="$TERMUX_BUILD_PYTHON_DIR/host-build-prefix/bin/python$_pyv"
	local _args=(
		-G Ninja
		-DCMAKE_BUILD_TYPE=Release
		-DCMAKE_SYSTEM_NAME=Linux
		-DCMAKE_C_FLAGS="$CFLAGS $CPPFLAGS"
		-DCMAKE_CXX_FLAGS="$CXXFLAGS $CPPFLAGS"
		-DCMAKE_SYSTEM_PROCESSOR="$TERMUX_ARCH"
		-DCMAKE_INSTALL_PREFIX="$TERMUX_PREFIX"
		-DCMAKE_FIND_ROOT_PATH="$TERMUX_PREFIX"
		-DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER
		-DCMAKE_FIND_ROOT_PATH_MODE_LIBRARY=ONLY
		-DCMAKE_FIND_ROOT_PATH_MODE_INCLUDE=ONLY
		-DCMAKE_FIND_ROOT_PATH_MODE_PACKAGE=ONLY
		-DQT_HOST_PATH="$TERMUX_PREFIX/opt/qt6/cross"
		-DQFP_SHIBOKEN_HOST_PATH="$TERMUX_PKG_HOSTBUILD_DIR/prefix"
		-DQFP_PYTHON_TARGET_PATH="$TERMUX_PREFIX"
		-DQFP_PYTHON_HOST_PATH="$_hostpy"
		-DPython_EXECUTABLE="$_hostpy"
		-DCMAKE_ANDROID_ARCH_LLVM_TRIPLE="${CCTERMUX_HOST_PLATFORM%"$TERMUX_PKG_API_LEVEL"}"
		-DCMAKE_ANDROID_API="$TERMUX_PKG_API_LEVEL"
		-DQFP_PYTHON_SITE_PACKAGES="$TERMUX_PREFIX/lib/python$_pyv/site-packages"
		-DPython_INCLUDE_DIR="$TERMUX_PREFIX/include/python$_pyv"
		-DPython_LIBRARY="$TERMUX_PREFIX/lib/libpython$_pyv.so"
		-DPython_SOABI="cpython-${_pyv/./}-$TERMUX_HOST_PLATFORM"
		-DFORCE_LIMITED_API=OFF
		-DBUILD_TESTS=OFF
		-DNO_QT_TOOLS=yes
		# Skips the wheel-only rules that install duplicate libs and CMake files
		-Dis_pyside6_superproject_build=ON
	)

	cmake -S "$TERMUX_PKG_SRCDIR/sources/shiboken6" -B "$TERMUX_PKG_BUILDDIR/shiboken6" "${_args[@]}"
	ninja -C "$TERMUX_PKG_BUILDDIR/shiboken6" -j "$TERMUX_PKG_MAKE_PROCESSES" install

	cmake -S "$TERMUX_PKG_SRCDIR/sources/pyside6" -B "$TERMUX_PKG_BUILDDIR/pyside6" "${_args[@]}" \
		-DMODULES="Core;Gui;Widgets;Network;Concurrent;Xml;OpenGL;OpenGLWidgets;PrintSupport;Svg;SvgWidgets;UiTools"
}

termux_step_make() {
	ninja -C "$TERMUX_PKG_BUILDDIR/pyside6" -j "$TERMUX_PKG_MAKE_PROCESSES"
}

termux_step_make_install() {
	ninja -C "$TERMUX_PKG_BUILDDIR/pyside6" install
}

# Generate .dist-info with upstream setup.py; it probes Qt with host compilers
termux_step_post_make_install() {
	cd "$TERMUX_PKG_SRCDIR"
	local _target
	for _target in shiboken6 pyside6; do
		env -u CC -u CXX -u CPP -u CFLAGS -u CXXFLAGS -u CPPFLAGS -u LDFLAGS \
			build-python setup.py dist_info \
			--build-type="$_target" \
			--qtpaths="$TERMUX_PREFIX/opt/qt6/cross/lib/qt6/bin/qtpaths" \
			--output-dir="$TERMUX_PYTHON_HOME/site-packages"
	done
	# Apt provides shiboken6 and tomli is unused; either line makes postinst run pip
	sed -i '/^Requires-Dist: \(shiboken6\|tomli\)/d' \
		"$TERMUX_PYTHON_HOME"/site-packages/pyside6-*.dist-info/METADATA

	# The subpackage needs its own copy of the licenses
	local _doc="$TERMUX_PREFIX/share/doc/python-shiboken6"
	mkdir -p "$_doc"
	cp "$TERMUX_PKG_SRCDIR"/LICENSES/{LGPL,GPL}-3.0-only.txt "$_doc/"
}
