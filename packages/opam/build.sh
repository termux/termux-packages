TERMUX_PKG_HOMEPAGE="https://opam.ocaml.org/"
TERMUX_PKG_DESCRIPTION="A source-based package manager for OCaml"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_MAINTAINER="@SjnExe"
TERMUX_PKG_VERSION="2.6.1"
TERMUX_PKG_SRCURL="https://github.com/ocaml/opam/releases/download/${TERMUX_PKG_VERSION}/opam-full-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ebbaffa4192e69d612d2c1a5fc5a15b32730322d7e34bc4456ad4076bb987007
TERMUX_PKG_DEPENDS="libc++, ocaml, unzip"
TERMUX_PKG_RECOMMENDS="bzip2, curl, git, m4, make, patch, rsync, tar, xz-utils"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--with-vendored-deps
--disable-static
MAKE=make
"

termux_step_pre_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" != "true" ]]; then
		termux_setup_ocaml
	fi
}

termux_step_make() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		make -j"$TERMUX_PKG_MAKE_PROCESSES"
		return
	fi

	make -C src_ext dune-local.stamp
	make src_ext/dune-local/_boot/dune.exe -j"$TERMUX_PKG_MAKE_PROCESSES"

	export OCAMLFIND_CONF="$TERMUX_OCAML_FINDLIB_CONF"
	src_ext/dune-local/_boot/dune.exe build \
		--profile=release \
		--root . \
		-x android \
		-j "$TERMUX_PKG_MAKE_PROCESSES" \
		-- _build/default.android/src/client/opamMain.exe _build/default.android/src/tools/opam_installer.exe
}

termux_step_make_install() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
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
