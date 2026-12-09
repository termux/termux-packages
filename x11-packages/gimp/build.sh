TERMUX_PKG_HOMEPAGE=https://www.gimp.org/
TERMUX_PKG_DESCRIPTION="GNU Image Manipulation Program"
TERMUX_PKG_LICENSE="GPL-3.0, LGPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="3.2.8"
TERMUX_PKG_REVISION=2
TERMUX_PKG_SRCURL="git+https://gitlab.gnome.org/GNOME/gimp"
TERMUX_PKG_GIT_BRANCH="GIMP_${TERMUX_PKG_VERSION//./_}"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="aalib, appstream, appstream-glib, atk, babl, fontconfig, freetype, gdk-pixbuf, gegl, gexiv2, ghostscript, gimp-data, glib, glib-networking, gtk3, harfbuzz, hicolor-icon-theme, imath, json-glib, libandroid-execinfo, libandroid-shmem, libbz2, libc++, libcairo, libheif, libjpeg-turbo, libjxl, libmypaint, libpng, librsvg, libtiff, libwebp, libxcursor, libxmu, libxpm, littlecms, mypaint-brushes, openexr, openjpeg, pango, poppler, poppler-data, pygobject, zlib"
TERMUX_PKG_BUILD_DEPENDS="aosp-libs, cfitsio"
TERMUX_PKG_SUGGESTS="cfitsio, gimp-resynthesizer"
TERMUX_PKG_VERSIONED_GIR=false
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-Dcheck-update=no
-Dvala=disabled
-Dcan-crosscompile-gir=true
-Dopenmp=disabled
-Dicc-directory=$TERMUX_PREFIX/share/color/icc
-Dlibunwind=false
-Dlibbacktrace=false
-Dmng=disabled
-Dwmf=disabled
-Dgi-docgen=disabled
-Djavascript=disabled
-Dlua=false
-Dbug-report-url=https://github.com/termux/termux-packages/issues/new?template=01-bug-report.yml
"
TERMUX_PKG_RM_AFTER_INSTALL="lib/locale"

termux_step_pre_configure() {
	termux_setup_gir
	termux_setup_glib_cross_pkg_config_wrapper
	termux_setup_proot
	CXXFLAGS+=" -Wno-error=register"
	LDFLAGS+=" -landroid-shmem -lm"
	export GLIB_COMPILE_RESOURCES=glib-compile-resources

	if [ "$TERMUX_ON_DEVICE_BUILD" = "false" ]; then
		local _native_rsvg_prefix="$TERMUX_PKG_TMPDIR/native-rsvg"
		mkdir -p "$_native_rsvg_prefix"
		DESTINATION="$_native_rsvg_prefix" termux_download_ubuntu_packages librsvg2-2 librsvg2-dev
		sed -i "s|^prefix=/usr$|prefix=$_native_rsvg_prefix/usr|" \
			"$_native_rsvg_prefix/usr/lib/x86_64-linux-gnu/pkgconfig/librsvg-2.0.pc"

		# Gimp requires using cross-compiled or prebuilt gimp during cross-compilation which is hard to achive here
		# gimp is required only to generate splash image, so it will be fine to use official appimage.
		termux_download https://download.gimp.org/gimp/v${TERMUX_PKG_VERSION%.*}/linux/GIMP-${TERMUX_PKG_VERSION}-x86_64.AppImage "$TERMUX_PKG_CACHEDIR/gimp.appimage" 8b43dc23e58a1b66ace9dd6d4d5f7e8532f3398e6109f95a1ec0b6ad036aa250
		chmod +x "$TERMUX_PKG_CACHEDIR/gimp.appimage"
		[ -d $TERMUX_PKG_CACHEDIR/squashfs-root ] || (cd "$TERMUX_PKG_CACHEDIR"; "$TERMUX_PKG_CACHEDIR/gimp.appimage" --appimage-extract)

		# For some reason gimp-console-3.0 always tries to open X11 display.
		# See https://gitlab.gnome.org/GNOME/gimp/-/issues/13537
		# sed -i 's/org.gimp.GIMP.Stable/gimp-console-3.0/g' "$TERMUX_PKG_CACHEDIR/squashfs-root/AppRun" ||:
		# "$TERMUX_PKG_CACHEDIR/squashfs-root/AppRun" -nidfs "$TERMUX_PKG_SRCDIR/gimp-data/images/gimp-splash.xcf.gz" \
		#	--batch-interpreter python-fu-eval -b - --quit < "$TERMUX_PKG_SRCDIR/gimp-data/images/export-splash.py" > "$TERMUX_PKG_SRCDIR/gimp-data/images/gimp-splash.png"

		# As a workaround we will simply extract splash from appimage.
		cp "$TERMUX_PKG_CACHEDIR/squashfs-root/usr/share/gimp/3.0/images/gimp-splash.png" "$TERMUX_PKG_SRCDIR/gimp-data/images/gimp-splash.png"

		mkdir -p "$TERMUX_PKG_TMPDIR/bin"
		# gtk-encode-symbolic-svg is required but not installed in our docker image.
		cat > "$TERMUX_PKG_TMPDIR/bin/gtk-encode-symbolic-svg" <<-HERE
			#!$(command -v bash)
			# proot will append its own LD_LIBRARY_PATH which is incompatible with bionic
			exec $(command -v termux-proot-run) env LD_PRELOAD= LD_LIBRARY_PATH= $TERMUX_PREFIX/bin/gtk-encode-symbolic-svg "\$@"
		HERE
		cat > "$TERMUX_PKG_TMPDIR/bin/gimp-console-3.0" <<-HERE
			#!$(command -v bash)
			unset GI_TYPELIB_PATH LD_LIBRARY_PATH
			exec $TERMUX_PKG_CACHEDIR/squashfs-root/AppRun "\$@"
		HERE
		# for some reason deb-elf-get-needed fails on x86_64
		cat > "$TERMUX_PKG_TMPDIR/bin/g-ir-scanner" <<-HERE
			#!$(command -v bash)
			exec $(unset PKG_CONFIG_DIR PKG_CONFIG_LIBDIR; /usr/bin/pkg-config --variable=g_ir_scanner gobject-introspection-1.0) "\$@" --use-ldd-wrapper=$(command -v ldd)
		HERE
		# meson cross-file already has pkg-config defined so termux's pkg-config wrapper will be used for cross-compilation.
		# but we must have regular pkg-config to allow meson linking `native: true` targets.
		# Also we should override host's g-ir-scanner
		cat > "$TERMUX_PKG_TMPDIR/bin/pkg-config" <<-HERE
			#!$(command -v bash)
			unset PKG_CONFIG_DIR PKG_CONFIG_LIBDIR
			export PKG_CONFIG_PATH="$_native_rsvg_prefix/usr/lib/x86_64-linux-gnu/pkgconfig\${PKG_CONFIG_PATH:+:\$PKG_CONFIG_PATH}"
			if [ "\$1" = "--variable=g_ir_scanner" ] && [ "\$2" = "gobject-introspection-1.0" ]; then
				echo "$TERMUX_PKG_TMPDIR/bin/g-ir-scanner"
				exit 0
			fi
			exec /usr/bin/pkg-config "\$@"
		HERE
		chmod +x "$TERMUX_PKG_TMPDIR/bin"/*
		PATH="$TERMUX_PKG_TMPDIR/bin:$PATH"
	fi
}

termux_step_post_configure() {
	sed -i 's/#define HAVE_OPENMP/#undef HAVE_OPENMP/g' "$TERMUX_PKG_BUILDDIR/config.h"
}
