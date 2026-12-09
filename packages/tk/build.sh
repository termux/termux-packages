TERMUX_PKG_HOMEPAGE=https://tcl.sourceforge.net/
TERMUX_PKG_DESCRIPTION="A windowing toolkit for use with tcl"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="license.terms"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="9.1.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://downloads.sourceforge.net/sourceforge/tcl/tk${TERMUX_PKG_VERSION}-src.tar.gz"
TERMUX_PKG_SHA256=772ce7a97c07c2db4c957c93af7ab4dff4bd3037772836b6afbcd0974023b3d6
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="fontconfig, harfbuzz, libx11, libxft, libxss, tcl"
TERMUX_PKG_BUILD_DEPENDS="python"
TERMUX_PKG_NO_STATICSPLIT=true
TERMUX_PKG_MAKE_INSTALL_TARGET="install install-private-headers"

TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--mandir=$TERMUX_PREFIX/share/man
--enable-threads
--enable-64bit
--disable-zipfs
"

termux_step_pre_configure() {
	TERMUX_PKG_SRCDIR+="/unix"
}

termux_step_post_make_install() {
	ln -sfr "$TERMUX_PREFIX/bin/wish${TERMUX_PKG_VERSION:0:3}" \
		"$TERMUX_PREFIX"/bin/wish
	ln -sfr "$TERMUX_PREFIX/lib/libtk${TERMUX_PKG_VERSION:0:3}.so" \
		"$TERMUX_PREFIX"/lib/libtk.so

	cd "$TERMUX_PKG_SRCDIR"/../

	for dir in compat generic generic/ttk unix; do
		[[ -d "$dir" ]] || continue
		install -dm755 "$TERMUX_PREFIX/include/tk-private/$dir"
		install -m644 -t "$TERMUX_PREFIX/include/tk-private/$dir" "$dir"/*.h
	done

	# Building the tkinter-only variant of python
	(
		export TERMUX_PYTHON_TKINTER_ONLY=true
		TERMUX_PKG_BUILDER_DIR="$TERMUX_SCRIPTDIR/packages/python"
		TERMUX_PKG_BUILDDIR="$TERMUX_PKG_TMPDIR/python-build"
		TERMUX_PKG_SRCDIR="$TERMUX_PKG_TMPDIR/python-src"
		mkdir -p "$TERMUX_PKG_BUILDDIR" "$TERMUX_PKG_SRCDIR"
		# Sourcing another build script for nested build
		. "$TERMUX_PKG_BUILDER_DIR/build.sh"
		cd "$TERMUX_PKG_CACHEDIR"

		termux_step_get_source
		cd "$TERMUX_PKG_SRCDIR"
		termux_step_post_get_source
		termux_step_patch_package
		termux_step_pre_configure

		cd "$TERMUX_PKG_BUILDDIR"
		termux_step_configure

		local ext_suffix
		ext_suffix=$(sed -n 's/^EXT_SUFFIX=[[:space:]]*//p' Makefile)
		make -j "$TERMUX_PKG_MAKE_PROCESSES" "Modules/_tkinter${ext_suffix}" \
			BLDLIBRARY="-L$TERMUX_PREFIX/lib -lpython${_MAJOR_VERSION}"

		local python_lib="$TERMUX_PREFIX/lib/python${_MAJOR_VERSION}"
		install -Dm755 "Modules/_tkinter${ext_suffix}" "$python_lib/lib-dynload/_tkinter${ext_suffix}"
		cp -r "$TERMUX_PKG_SRCDIR"/Lib/{tkinter,idlelib,turtle.py,turtledemo} "$python_lib/"

		sed "s|/usr/bin/env python3|$TERMUX_PREFIX/bin/python${_MAJOR_VERSION}|" \
			"$TERMUX_PKG_SRCDIR/Tools/scripts/idle3" > "$TERMUX_PREFIX/bin/idle${_MAJOR_VERSION}"
		chmod 755 "$TERMUX_PREFIX/bin/idle${_MAJOR_VERSION}"
		ln -sf idle${_MAJOR_VERSION} "$TERMUX_PREFIX/bin/idle3"
		ln -sf idle${_MAJOR_VERSION} "$TERMUX_PREFIX/bin/idle"
	)
}
