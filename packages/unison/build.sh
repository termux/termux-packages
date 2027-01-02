TERMUX_PKG_HOMEPAGE="https://www.cis.upenn.edu/~bcpierce/unison/"
TERMUX_PKG_DESCRIPTION="A file-synchronization tool for Unix and Windows"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@SjnExe"
TERMUX_PKG_VERSION="2.54.0"
TERMUX_PKG_SRCURL="https://github.com/bcpierce00/unison/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=0f14154611a2dfebb8c229be85ceda29a750eace4fb75d06e0d43fe5b58a6e87
TERMUX_PKG_SUGGESTS="openssh"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_HOSTBUILD=true
TERMUX_PKG_BUILD_IN_SRC=true
_OCAML_VERSION=5.5.2
_OCAML_SHA256=bb3ffef5e4fce4f04915b9f254f570663311e1f227fd669aa87a5ef7de9a1523

termux_step_host_build() {
	local ocaml_tarball="$TERMUX_PKG_CACHEDIR/ocaml-${_OCAML_VERSION}.tar.gz"
	termux_download \
		"https://github.com/ocaml/ocaml/releases/download/${_OCAML_VERSION}/ocaml-${_OCAML_VERSION}.tar.gz" \
		"$ocaml_tarball" \
		"$_OCAML_SHA256"

	mkdir -p "$TERMUX_PKG_HOSTBUILD_DIR/host-src"
	tar -xf "$ocaml_tarball" -C "$TERMUX_PKG_HOSTBUILD_DIR/host-src" --strip-components=1

	(
		cd "$TERMUX_PKG_HOSTBUILD_DIR/host-src"
		./configure \
			--prefix="$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml" \
			--disable-ocamldoc \
			--without-zstd
		make -j"$TERMUX_PKG_MAKE_PROCESSES"
		make install
	)
}

termux_step_configure() {
	if [ "$TERMUX_ON_DEVICE_BUILD" = true ]; then
		return
	fi

	local ocaml_tarball="$TERMUX_PKG_CACHEDIR/ocaml-${_OCAML_VERSION}.tar.gz"
	rm -rf "$TERMUX_PKG_HOSTBUILD_DIR/cross-src"
	mkdir -p "$TERMUX_PKG_HOSTBUILD_DIR/cross-src"
	tar -xf "$ocaml_tarball" -C "$TERMUX_PKG_HOSTBUILD_DIR/cross-src" --strip-components=1

	(
		cd "$TERMUX_PKG_HOSTBUILD_DIR/cross-src"
		export PATH="$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml/bin:$PATH"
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
	local bin
	for bin in ocamlc.opt ocamlopt.opt tools/ocamldep.opt; do
		cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/$bin" "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/${bin##*/}"
	done
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/tools/ocamlmklib" "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlmklib.bin"
	for bin in ocaml ocamllex ocamlyacc ocamlrun; do
		ln -sf "$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml/bin/$bin" "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/$bin"
	done

	mkdir -p "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/unix" \
		"$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/str" \
		"$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/caml"
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/stdlib/"*.{cmi,cma,cmxa,cmx,a,o} "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/"
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/runtime/"*.a "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/"
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/runtime/caml/"*.{h,tbl} "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/caml/"
	find "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/otherlibs" -name '*.h' -exec cp {} "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/caml/" \;
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/otherlibs/unix/"*.{cmi,cma,cmxa,cmx,a} "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/unix/"
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/otherlibs/str/"*.{cmi,cma,cmxa,cmx,a} "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/str/"
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/otherlibs/unix/"lib*.a "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/"
	cp "$TERMUX_PKG_HOSTBUILD_DIR/cross-src/otherlibs/str/"lib*.a "$TERMUX_PKG_HOSTBUILD_DIR/cross-lib/"

	for tool in ocamlc ocamlopt ocamldep; do
		cat > "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/$tool" <<-EOF
		#!/bin/sh
		OCAMLLIB="$TERMUX_PKG_HOSTBUILD_DIR/cross-lib" exec "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/${tool}.opt" "\$@"
		EOF
		chmod 755 "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/$tool"
	done
	cat > "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlmklib" <<-EOF
	#!/bin/sh
	OCAMLLIB="$TERMUX_PKG_HOSTBUILD_DIR/cross-lib" exec "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlmklib.bin" "\$@"
	EOF
	chmod 755 "$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlmklib"
}

termux_step_make() {
	if [ "$TERMUX_ON_DEVICE_BUILD" != true ]; then
		export PATH="$TERMUX_PKG_HOSTBUILD_DIR/cross-bin:$TERMUX_PKG_HOSTBUILD_DIR/host-ocaml/bin:$PATH"
		export OCAMLC="$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlc"
		export OCAMLOPT="$TERMUX_PKG_HOSTBUILD_DIR/cross-bin/ocamlopt"
	fi
	make -C src NATIVE=true tui fsmonitor -j"$TERMUX_PKG_MAKE_PROCESSES"
}

termux_step_make_install() {
	install -Dm755 src/unison "$TERMUX_PREFIX/bin/unison"
	install -Dm755 src/unison-fsmonitor "$TERMUX_PREFIX/bin/unison-fsmonitor"
}
