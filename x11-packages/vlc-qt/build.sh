TERMUX_PKG_HOMEPAGE="https://www.videolan.org/"
TERMUX_PKG_DESCRIPTION="Qt GUI plugin for VLC media player"
TERMUX_PKG_LICENSE="GPL-2.0, LGPL-2.1"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="3.0.24"
TERMUX_PKG_REVISION=3
TERMUX_PKG_SRCURL="https://download.videolan.org/pub/videolan/vlc/${TERMUX_PKG_VERSION}/vlc-${TERMUX_PKG_VERSION}.tar.xz"
TERMUX_PKG_SHA256=e7cab503d1d7d5849b89d2cf0e1ee60d0ef6d012407791b644b9cfc0cc225fdf
TERMUX_PKG_DEPENDS="libc++, qt5-qtbase, qt5-qtsvg, qt5-qtx11extras, vlc, xcb-util-keysyms"
TERMUX_PKG_BREAKS="vlc (<< 3.0.24-3)"
if [[ "$TERMUX_PACKAGE_FORMAT" == "debian" ]]; then
	TERMUX_PKG_REPLACES="vlc (<< 3.0.24-3)"
fi
TERMUX_PKG_BUILD_DEPENDS="libchromaprint, dbus, ffmpeg, fluidsynth, fontconfig, freetype, fribidi, glib, gst-plugins-base, gstreamer, harfbuzz, liba52, libandroid-shmem, libandroid-spawn, libaom, libarchive, libass, libbluray, libcaca, libcairo, libcddb, libdav1d, libdvbpsi, libdvdnav, libdvdread, libebml, libflac, libgcrypt, libgnutls, libgpg-error, libiconv, libidn, libjpeg-turbo, lua52, libmad, libmatroska, libmpeg2, libnfs, libogg, libopus, libpng, librist, librsvg, libsecret, libsoxr, libssh2, libtheora, libtwolame, libvorbis, libvpx, libx11, libx264, libx265, libxcb, libxml2, libmpg123, ncurses, opengl, pulseaudio, qt5-qtbase-cross-tools, samba, taglib, xorgproto, zlib"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_NO_STATICSPLIT=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="\d+\.\d+\.\d+"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--disable-static
--disable-live555
--disable-dc1394
--disable-dv1394
--disable-linsys
--disable-opencv
--disable-dsm
--disable-v4l2
--disable-decklink
--disable-vnc
--disable-freerdp
--disable-asdcp
--disable-gme
--disable-sid
--disable-shout
--disable-mod
--disable-mpc
--disable-shine
--disable-crystalhd
--disable-libva
--disable-dxva2
--disable-d3d11va
--disable-faad
--disable-dca
--disable-speex
--disable-spatialaudio
--disable-schroedinger
--disable-mfx
--disable-fluidlite
--disable-zvbi
--disable-aribsub
--disable-aribb25
--disable-kate
--disable-tiger
--disable-vdpau
--disable-sdl-image
--disable-kva
--disable-mmal
--disable-alsa
--disable-oss
--disable-sndio
--disable-wasapi
--disable-jack
--disable-samplerate
--disable-kai
--disable-chromecast
--disable-skins2
--disable-srt
--disable-goom
--disable-projectm
--disable-vsxu
--disable-avahi
--disable-udev
--disable-mtp
--disable-upnp
--disable-microdns
--disable-notify
--disable-libplacebo
--disable-postproc
ac_cv_func_ffsll=yes
ac_cv_func_swab=yes
ac_cv_prog_LUAC=luac5.2
"

termux_step_pre_configure() {
	autoreconf -fi

	CFLAGS+=" -fcommon -Wno-deprecated-declarations -Wno-unreachable-code-generic-assoc"
	LDFLAGS+=" -landroid-shmem -landroid-spawn -lm"
	LDFLAGS+=" -Wl,-rpath=$TERMUX_PREFIX/lib/vlc"

	local _libgcc="$($CC -print-libgcc-file-name)"
	LDFLAGS+=" -L$(dirname $_libgcc) -l:$(basename $_libgcc)"
}

termux_step_post_configure() {
	# Avoid overlinking
	sed -i 's/ -shared / -Wl,--as-needed\0/g' ./libtool
}

termux_step_post_massage() {
	# Keep only the Qt GUI plugin, qvlc wrapper, and desktop/icon/metainfo assets;
	# core binaries, libvlc, and other plugins are provided by `vlc`.
	local _keep_dir="${TERMUX_PKG_BUILDDIR}/_vlc_qt_keep"
	rm -rf "$_keep_dir"
	mkdir -p "$_keep_dir"
	local _prefix_rel="${TERMUX_PREFIX#/}"
	local _src_root="${TERMUX_PKG_MASSAGEDIR}/${_prefix_rel}"
	local _dst_root="${_keep_dir}/${_prefix_rel}"
	mkdir -p "$_dst_root/bin" "$_dst_root/lib/vlc/plugins/gui" "$_dst_root/share"

	cp -a "$_src_root/bin/qvlc" "$_dst_root/bin/"
	cp -a "$_src_root/lib/vlc/plugins/gui/libqt_plugin.so" "$_dst_root/lib/vlc/plugins/gui/"
	cp -a "$_src_root/share/applications" "$_src_root/share/icons" "$_src_root/share/metainfo" "$_dst_root/share/"

	rm -rf "${TERMUX_PKG_MASSAGEDIR:?}/${_prefix_rel}"
	mv "$_dst_root" "${TERMUX_PKG_MASSAGEDIR}/${_prefix_rel}"
	rm -rf "$_keep_dir"
}
