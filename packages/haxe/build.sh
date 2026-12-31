TERMUX_PKG_HOMEPAGE="https://haxe.org"
TERMUX_PKG_DESCRIPTION="Open source high-level strictly-typed programming language with a fast optimizing cross-compiler"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="4.3.7"
TERMUX_PKG_GIT_BRANCH="${TERMUX_PKG_VERSION}"
# Has submodules. Must be cloned from Git.
TERMUX_PKG_SRCURL="git+https://github.com/HaxeFoundation/haxe"
TERMUX_PKG_AUTO_UPDATE=true
# OCaml is not supported for 32-bit architectures.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_DEPENDS="libuv, neko, openssl, pcre2, zlib"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_ocaml
	termux_setup_opam
	export OPAMROOT="$TERMUX_PKG_TMPDIR/opam"
	opam init --yes --disable-sandboxing --no-setup --compiler=ocaml-system
	eval "$(opam env)"
	cd "$TERMUX_PKG_SRCDIR" || exit 1
	opam pin add --yes haxe "$TERMUX_PKG_SRCDIR" --kind=path --no-action
	opam install --yes haxe --deps-only
}
