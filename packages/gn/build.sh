TERMUX_PKG_HOMEPAGE=https://gn.googlesource.com/gn
TERMUX_PKG_DESCRIPTION="Meta-build system that generates build files for Ninja"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="Yaksh Bariya <thunder-coding@termux.dev>"
TERMUX_PKG_SRCURL="git+https://gn.googlesource.com/gn"
TERMUX_PKG_GIT_COMMIT=938087829fcbcc8fd87835ee301dd522c7637685
TERMUX_PKG_GIT_COMMIT_DATE=2026.10.22
TERMUX_PKG_VERSION=${TERMUX_PKG_GIT_COMMIT_DATE//./}
TERMUX_PKG_GIT_BRANCH=main
TERMUX_PKG_DEPENDS="libc++"
TERMUX_PKG_RECOMMENDS="ninja"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_get_source() {
	termux_setup_gn
}

termux_step_configure() {
	./build/gen.py --no-static-libstdc++
}

termux_step_make() {
	termux_setup_ninja
	ninja -C out/ gn
}

termux_step_make_install() {
	install -Dm755 -t $TERMUX_PREFIX/bin out/gn
}
