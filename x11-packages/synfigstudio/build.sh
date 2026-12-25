TERMUX_PKG_HOMEPAGE=https://www.synfig.org/
TERMUX_PKG_DESCRIPTION="Open-source 2D vector and timeline-based animation software"
TERMUX_PKG_LICENSE="GPL-3.0-or-later"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.5.5"
TERMUX_PKG_SRCURL=https://github.com/synfig/synfig/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=bcf859b09bf6eeef5bce7246c00c09fbbe8cf43d9a79b408d83af09334499d4b
TERMUX_PKG_DEPENDS="at-spi2-core, ffmpeg, fftw, fontconfig, freetype, fribidi, gdk-pixbuf, gettext, glib, gtk3, gtkmm3, harfbuzz, imagemagick, imath, libatkmm-1.6, libc++, libcairo, libcairomm-1.0, libglibmm-2.4, libjpeg-turbo, libltdl, libpangomm-1.4, libpng, libsigc++-2.0, libxml++-2.6, libxml2, mlt, openexr, pango, zlib"
TERMUX_PKG_RECOMMENDS="python"
TERMUX_PKG_HOSTBUILD=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DENABLE_TESTS=OFF
-DWITH_MAGICKPP=ON
-DCMAKE_INSTALL_RPATH=$TERMUX_PREFIX/lib
-DSYNFIG_HOST_BUILD_DIR=$TERMUX_PKG_HOSTBUILD_DIR
"

termux_step_host_build() {
	termux_setup_cmake
	termux_setup_ninja
	(
		termux_download_ubuntu_packages \
			libsigc++-2.0-0v5 \
			libsigc++-2.0-dev \
			libglibmm-2.4-1t64 \
			libglibmm-2.4-dev \
			libxml++2.6-2v5 \
			libxml++2.6-dev \
			libfftw3-double3 \
			libfftw3-dev

		export CC=gcc CXX=g++ AR=ar RANLIB=ranlib STRIP=strip
		local HOST_USR="$TERMUX_PKG_HOSTBUILD_DIR/ubuntu_packages/usr"
		local HOST_LIBDIR="$HOST_USR/lib/x86_64-linux-gnu"
		local HOST_SRC="$TERMUX_PKG_HOSTBUILD_DIR/src"
		rm -rf "$HOST_SRC"

		# Point only the extracted .pc files at $HOST_USR so system deps keep using /usr
		sed -i \
			-e "s|^prefix=/usr$|prefix=${HOST_USR}|" \
			-e "s|^\(exec_prefix\|libdir\|includedir\)=/usr\(/\|$\)|\1=${HOST_USR}\2|" \
			"$HOST_LIBDIR/pkgconfig/"*.pc

		export PKG_CONFIG_PATH="$HOST_LIBDIR/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"

		# Native synfig CLI + minimal modules for .sif -> .png icon rasterization
		cp -a "$TERMUX_PKG_SRCDIR" "$HOST_SRC"
		sed -i 's|add_subdirectory(synfig-studio)|#add_subdirectory(synfig-studio)|' "$HOST_SRC/CMakeLists.txt"
		cat <<- 'EOF' > "$HOST_SRC/synfig-core/src/modules/CMakeLists.txt"
			set(CMAKE_ARCHIVE_OUTPUT_DIRECTORY ${SYNFIG_BUILD_ROOT}/lib/synfig/modules)
			set(CMAKE_LIBRARY_OUTPUT_DIRECTORY ${SYNFIG_BUILD_ROOT}/lib/synfig/modules)
			set(MODS_ENABLED lyr_std mod_filter mod_geometry mod_gradient mod_noise mod_png)
			set(SYNFIG_MODULES_CONTENT "")
			foreach(MOD IN ITEMS ${MODS_ENABLED})
				set(SYNFIG_MODULES_CONTENT "${SYNFIG_MODULES_CONTENT}\n${MOD}")
				add_subdirectory(${MOD})
				add_dependencies(synfig_bin ${MOD})
			endforeach()
			file(WRITE ${SYNFIG_BUILD_ROOT}/etc/synfig_modules.cfg ${SYNFIG_MODULES_CONTENT})
		EOF

		cmake "$HOST_SRC" \
			-GNinja \
			-DCMAKE_BUILD_TYPE=Release \
			-DCMAKE_PREFIX_PATH="$HOST_USR" \
			-DCMAKE_BUILD_RPATH="$HOST_LIBDIR" \
			-DCMAKE_EXE_LINKER_FLAGS="-Wl,--disable-new-dtags" \
			-DCMAKE_SHARED_LINKER_FLAGS="-Wl,--disable-new-dtags" \
			-DENABLE_TESTS=OFF
		ninja -j"$TERMUX_PKG_MAKE_PROCESSES" \
			synfig_bin lyr_std mod_filter mod_geometry mod_gradient mod_noise mod_png
	)
}

termux_step_pre_configure() {
	CXXFLAGS+=" -fno-strict-aliasing"
}
