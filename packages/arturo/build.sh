TERMUX_PKG_HOMEPAGE=https://arturo-lang.io
TERMUX_PKG_DESCRIPTION="Simple, expressive & portable programming language for efficient scripting"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Komo @mbekkomo"
TERMUX_PKG_VERSION=0.11.1
TERMUX_PKG_SRCURL="https://github.com/arturo-lang/arturo/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=dbe6db93e58ae264e5b9636341a5674b27fba6ddf98925ab2a192d7744577d94
TERMUX_PKG_DEPENDS="libgmp, libmpfr, libsqlite, pcre"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	declare arch="${TERMUX_ARCH}"
	case "${arch}" in
		aarch64) arch=arm64;;
		x86_64)  arch=amd64;;
	esac
	cat <<-EOF >nim.cfg
		--os:android
		--cpu:${arch}
		--cc:clang
		--clang.path:"$TERMUX_STANDALONE_TOOLCHAIN/bin"
		--clang.exe:"${TERMUX_HOST_PLATFORM}-clang"
		--clang.linkerexe:"${TERMUX_HOST_PLATFORM}-clang"
		--passC:"$CPPFLAGS $CFLAGS  -Wno-incompatible-function-pointer-types"
		--passL:"$LDFLAGS"
		-d:SYSTEM_PCRE
		-d:NOWEBVIEW
		-d:NODIALOGS
		-d:NOCLIPBOARD
		-d:httpxSendServerDate=false
		-d:useFork
	EOF
}

termux_step_make() {
	termux_setup_nim
	nim build.nims build --gmp --log --release
}

termux_step_make_install() {
	install -Dm700 bin/arturo "${TERMUX_PREFIX}/bin/arturo"
}
