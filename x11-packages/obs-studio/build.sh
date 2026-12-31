TERMUX_PKG_HOMEPAGE=https://obsproject.com
TERMUX_PKG_DESCRIPTION="Free and open source software for live streaming and screen recording"
TERMUX_PKG_LICENSE="GPL-2.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_API_LEVEL=26
TERMUX_PKG_VERSION=(
	"33.1.0"
	"5.7.6"
)
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL=(
	"https://github.com/obsproject/obs-studio/archive/refs/tags/${TERMUX_PKG_VERSION[0]}.tar.gz"
	"https://github.com/obsproject/obs-websocket/archive/refs/tags/${TERMUX_PKG_VERSION[1]}.tar.gz"
)
TERMUX_PKG_SHA256=(
	a61419aec0b26f0663819e89ffd3ccb52f6db38640e6fb9d02a74d95ef4b3543
	15a8287ddb4833821e44b0c3db5b2f0acf3d2b5f0c1efe1fbd821c2bf9aa7d44
)
TERMUX_PKG_DEPENDS="ffmpeg, libcurl, libdatachannel, libfdk-aac, libjansson, luajit, mesa, pulseaudio, qt6-qtbase, qt6-qtsvg, mbedtls, qrcodegen, librnnoise, libx11, libxcb, libxkbcommon, zlib, glib, libuuid, fontconfig, freetype, libx264, vulkan-loader, libxext, libxfixes, libxcomposite, libxinerama, libxrandr, libxrender, libxcursor, libxdamage, libandroid-glob, libandroid-spawn"
TERMUX_PKG_BUILD_DEPENDS="extra-cmake-modules, swig, glslang, pkg-config, nlohmann-json, websocketpp, simde, uthash, libasio, libwayland, vlc-qt, python,libdatachannel, libfdk-aac, speexdsp, librnnoise, mbedtls-static, libandroid-stub, libandroid-shmem"
TERMUX_PKG_SUGGESTS="vlc-qt, python,libdatachannel, librnnoise, libfdk-aac, speexdsp"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DOBS_VERSION_OVERRIDE=${TERMUX_PKG_VERSION[0]}
-DENABLE_BROWSER=OFF
-DENABLE_AJA=OFF
-DENABLE_DECKLINK=OFF
-DENABLE_JACK=OFF
-DENABLE_SNDIO=OFF
-DENABLE_V4L2=OFF
-DENABLE_VST=OFF
-DENABLE_VST3=OFF
-DENABLE_ALSA=OFF
-DENABLE_PIPEWIRE=OFF
-DENABLE_WAYLAND=ON
-DENABLE_UI=ON
-DENABLE_WEBRTC=ON
-DENABLE_WEBSOCKET=ON
-DENABLE_LIBFDK=ON
-DENABLE_RNNOISE=ON
-DENABLE_SCRIPTING_PYTHON=ON
-DENABLE_FREETYPE=ON
-DENABLE_NEW_MPEGTS_OUTPUT=OFF
-DENABLE_FFMPEG_NVENC=OFF
-DENABLE_TEST_INPUT=OFF
-DENABLE_RELOCATABLE=OFF
-DENABLE_PORTABLE_CONFIG=OFF
-DOBS_COMPILE_DEPRECATION_AS_WARNING=OFF
-DCMAKE_INSTALL_BINDIR=bin
-DCMAKE_INSTALL_LIBDIR=lib
-DCMAKE_INSTALL_INCLUDEDIR=include
-DCMAKE_INSTALL_DATAROOTDIR=share
-DCMAKE_PLATFORM_NO_VERSIONED_SONAME=OFF
-Dqrcodegencpp_DIR=$TERMUX_PREFIX/lib/cmake/qrcodegencpp
-Dwebsocketpp_DIR=$TERMUX_PREFIX/lib/cmake/websocketpp
-DUUID_INCLUDE_DIR=$TERMUX_PREFIX/include
-DUUID_LIBRARY=$TERMUX_PREFIX/lib/libuuid.so
"

termux_step_post_get_source() {
	# Remove the empty placeholder folders
	rm -rf plugins/obs-websocket

	# Move the extracted GitHub folders into their respective locations
	mv "obs-websocket-${TERMUX_PKG_VERSION[1]}" plugins/obs-websocket
}

termux_step_pre_configure() {
	export LDFLAGS+=" -lm -landroid-glob -landroid-spawn"
}

termux_step_create_debscripts() {
	cat <<- EOF > ./postinst
	#!$TERMUX_PREFIX/bin/sh
	set -e

	REL="\$(getprop ro.build.version.release 2>/dev/null)"
	SDK="\$(getprop ro.build.version.sdk 2>/dev/null)"

	if [ "\$SDK" = "24" ] || [ "\$SDK" = "25" ] || [ "\${REL%%.*}" = "7" ]; then
		printf "\033[1;33m[!] WARNING: obs-studio is not supported on Android 7 and may not run properly.\033[0m\n"
	fi

	exit 0
	EOF
}
