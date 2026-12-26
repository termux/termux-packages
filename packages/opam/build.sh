TERMUX_PKG_HOMEPAGE="https://opam.ocaml.org/"
TERMUX_PKG_DESCRIPTION="A source-based package manager for OCaml"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_MAINTAINER="@SjnExe"
TERMUX_PKG_VERSION="2.6.1"
TERMUX_PKG_SRCURL="https://github.com/ocaml/opam/releases/download/${TERMUX_PKG_VERSION}/opam-full-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ebbaffa4192e69d612d2c1a5fc5a15b32730322d7e34bc4456ad4076bb987007
TERMUX_PKG_DEPENDS="curl, git, libc++, ocaml, patch, tar, unzip"
TERMUX_PKG_RECOMMENDS="bzip2, m4, make, rsync, xz-utils"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_HOSTBUILD=true
TERMUX_PKG_BUILD_IN_SRC=true
_OCAML_VERSION="5.5.2"
_OCAML_SHA256="bb3ffef5e4fce4f04915b9f254f570663311e1f227fd669aa87a5ef7de9a1523"

termux_step_host_build() {
	if [ "$TERMUX_ON_DEVICE_BUILD" = true ]; then
		return
	fi

	local ocaml_tar="$TERMUX_PKG_CACHEDIR/ocaml-${_OCAML_VERSION}.tar.gz"
	termux_download \
		"https://github.com/ocaml/ocaml/releases/download/${_OCAML_VERSION}/ocaml-${_OCAML_VERSION}.tar.gz" \
		"$ocaml_tar" \
		"$_OCAML_SHA256"

	rm -rf "$TERMUX_PKG_HOSTBUILD_DIR/ocaml-src" "$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml"
	mkdir -p "$TERMUX_PKG_HOSTBUILD_DIR/ocaml-src"
	tar -xf "$ocaml_tar" -C "$TERMUX_PKG_HOSTBUILD_DIR/ocaml-src" --strip-components=1

	cd "$TERMUX_PKG_HOSTBUILD_DIR/ocaml-src"
	./configure \
		--prefix="$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml" \
		--disable-ocamldoc \
		--without-zstd
	make -j"$TERMUX_PKG_MAKE_PROCESSES"
	make install
}

termux_step_configure() {
	if [ "$TERMUX_ON_DEVICE_BUILD" = true ]; then
		"$TERMUX_PKG_SRCDIR/configure" \
			--prefix="$TERMUX_PREFIX" \
			--mandir="$TERMUX_PREFIX/share/man" \
			--with-vendored-deps \
			MAKE=make \
			--disable-static
		return
	fi

	export PATH="$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml/bin:$PATH"

	# Build cross-compiling OCaml tools for the target architecture
	rm -rf "$TERMUX_PKG_HOSTBUILD_DIR/cross-src" "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin"
	cp -a "$TERMUX_PKG_HOSTBUILD_DIR/ocaml-src" "$TERMUX_PKG_HOSTBUILD_DIR/cross-src"
	cd "$TERMUX_PKG_HOSTBUILD_DIR/cross-src"
	make distclean >/dev/null 2>&1 || true

	(
		export AS="$CC -c"
		export ASPP="$CC -c"
		export LDFLAGS="$LDFLAGS -lm"
		./configure \
			--prefix="$TERMUX_PREFIX" \
			--target="$TERMUX_HOST_PLATFORM" \
			TARGET_LIBDIR="$TERMUX_PREFIX/lib/ocaml" \
			--mandir="$TERMUX_PREFIX/share/man" \
			--disable-ocamldoc \
			--without-zstd \
			PARTIALLD="ld -r" \
			ac_cv_func_getentropy=no \
			ac_cv_func_getlogin_r=no
		make crossopt -j"$TERMUX_PKG_MAKE_PROCESSES"
	)

	mkdir -p "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin"
	local bin name
	for bin in ocamlc.opt ocamlopt.opt tools/ocamldep.opt tools/ocamlmklib tools/ocamlobjinfo.opt; do
		name="${bin##*/}"
		cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/$bin" "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/${name%.opt}"
	done
	for bin in ocaml ocamllex ocamlyacc ocamlrun; do
		ln -sf "$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml/bin/$bin" "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/$bin"
	done

	cat > "$TERMUX_PKG_HOSTBUILD_DIR/findlib.conf" <<-EOF
	ocamlc(android) = "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlc"
	ocamlopt(android) = "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlopt"
	ocamldep(android) = "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamldep"
	ocamlmklib(android) = "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlmklib"
	path(android) = "$TERMUX_PREFIX/lib/ocaml"
	destdir(android) = "$TERMUX_PREFIX/lib/ocaml"
	EOF

	cd "$TERMUX_PKG_SRCDIR"
	"$TERMUX_PKG_SRCDIR/configure" \
		--prefix="$TERMUX_PREFIX" \
		--host="$TERMUX_HOST_PLATFORM" \
		--mandir="$TERMUX_PREFIX/share/man" \
		--with-vendored-deps \
		MAKE=make
}

termux_step_make() {
	if [ "$TERMUX_ON_DEVICE_BUILD" = true ]; then
		make -j"$TERMUX_PKG_MAKE_PROCESSES"
		return
	fi

	export PATH="$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml/bin:$PATH"
	make -C src_ext dune-local.stamp
	make src_ext/dune-local/_boot/dune.exe -j"$TERMUX_PKG_MAKE_PROCESSES"

	export OCAMLFIND_CONF="$TERMUX_PKG_HOSTBUILD_DIR/findlib.conf"
	src_ext/dune-local/_boot/dune.exe build \
		--profile=release \
		--root . \
		-x android \
		-j "$TERMUX_PKG_MAKE_PROCESSES" \
		-- _build/default.android/src/client/opamMain.exe _build/default.android/src/tools/opam_installer.exe
}

termux_step_make_install() {
	if [ "$TERMUX_ON_DEVICE_BUILD" = true ]; then
		make install
		return
	fi

	install -Dm755 "_build/default.android/src/client/opamMain.exe" "$TERMUX_PREFIX/bin/opam"
	install -Dm755 "_build/default.android/src/tools/opam_installer.exe" "$TERMUX_PREFIX/bin/opam-installer"
}

termux_step_post_make_install() {
	mkdir -p "$TERMUX_PREFIX/etc/profile.d"
	cat <<-EOF > "$TERMUX_PREFIX/etc/profile.d/opam.sh"
	export DUNE_CONFIG__LANDLOCK="\${DUNE_CONFIG__LANDLOCK:-disabled}"
	export LUV_USE_SYSTEM_LIBUV="\${LUV_USE_SYSTEM_LIBUV:-yes}"
	export CAML_LD_LIBRARY_PATH="\${CAML_LD_LIBRARY_PATH:+\$CAML_LD_LIBRARY_PATH:}\${OPAM_SWITCH_PREFIX:-\$HOME/.opam/default}/lib/stublibs:$TERMUX_PREFIX/lib/ocaml/stublibs"
	EOF
}
