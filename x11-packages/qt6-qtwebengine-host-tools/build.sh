TERMUX_PKG_HOMEPAGE=https://www.qt.io/
TERMUX_PKG_DESCRIPTION="Qt 6 WebEngine Library (Host Tools)"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@licy183"
TERMUX_PKG_VERSION="6.140.0"
_QT_VERSION="6.12.1"
TERMUX_PKG_SRCURL="https://download.qt.io/official_releases/qtwebengine/${TERMUX_PKG_VERSION%.*}/${TERMUX_PKG_VERSION}/src/qtwebengine-everywhere-src-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=82352854a1d01dfe6abeefaf023554e4722c1d7df48ba3ce0078f6c0a9c7e1a3
TERMUX_PKG_BUILD_DEPENDS="dbus, fontconfig, libc++, libexpat, libjpeg-turbo, libminizip, libnspr, libnss, libopus, libpng, libsnappy, libvpx, libwebp, libx11, libxkbfile, mesa, pulseaudio, qt6-qtbase (>= ${_QT_VERSION}), qt6-qtbase-cross-tools, qt6-qtdeclarative (>= ${_QT_VERSION}), qt6-qtdeclarative-cross-tools, qt6-qtwebchannel (>= ${_QT_VERSION}), zlib"
TERMUX_PKG_HOSTBUILD=true
TERMUX_PKG_NO_STRIP=true
TERMUX_PKG_NO_ELF_CLEANER=true
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
# Qt6-Webengine doesn't support cross-compile for i386.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_MESSAGE_LOG_LEVEL=STATUS
-DCMAKE_SYSTEM_NAME=Linux
-DTEST_glibc=ON
-DQT_GENERATE_SBOM=OFF
-DQT_FEATURE_webengine_system_alsa=OFF
-DQT_FEATURE_webengine_system_pulseaudio=ON
-DQT_FEATURE_webengine_proprietary_codecs=ON
"

TERMUX_PKG_GENERATE_REPOLOGY_METADATA=false

. "$TERMUX_SCRIPTDIR/x11-packages/qt6-qtwebengine-host-tools/common.sh"

# Keep in sync with the list in 2001-use-prebuilt-host-tools.patch of qt6-qtwebengine
_HOST_TOOLS=(
	host/{brotli,character_data_generator,cppgen_plugin,flatc,ipc_plugin,protoc,protoc-gen-js,protozero_plugin}
	host/{root_store_tool,top_domain_generator,transport_security_state_generator}
	v8/{bytecode_builtins_list_generator,gen-regexp-special-case,mksnapshot,torque}
)
if [ "$TERMUX_ARCH" = "x86_64" ]; then
	_HOST_TOOLS+=(host/nasm)
fi
_GN_OUT="src/core/Release/${TERMUX_ARCH/#arm/armv7-a}"

termux_step_post_get_source() {
	# Enable jumbo build for //components and //chrome
	python \
		"$TERMUX_PKG_BUILDER_DIR/../chromium-host-tools/scripts/rewrite_gn_jumbo.py" \
		"$TERMUX_PKG_SRCDIR/src/3rdparty/chromium" \
		--verbose \
		--subdirs chrome \
		--subdirs components
}

termux_step_make() {
	cmake --build "$TERMUX_PKG_BUILDDIR" --target run_core_NinjaReady
	ninja -C "$TERMUX_PKG_BUILDDIR/$_GN_OUT" -j $TERMUX_PKG_MAKE_PROCESSES "${_HOST_TOOLS[@]}"
}

termux_step_make_install() {
	local _tool
	for _tool in "${_HOST_TOOLS[@]}"; do
		install -Dm700 "$TERMUX_PKG_BUILDDIR/$_GN_OUT/$_tool" \
			"$TERMUX_PREFIX/opt/$TERMUX_PKG_NAME/$_tool"
	done
}
