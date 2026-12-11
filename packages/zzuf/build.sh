TERMUX_PKG_HOMEPAGE=http://caca.zoy.org/wiki/zzuf
TERMUX_PKG_DESCRIPTION="A transparent application input fuzzer"
TERMUX_PKG_LICENSE="WTFPL"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_GIT_COMMIT=a7111e51eac3086264fcca0c7026de22b5ab55c7
TERMUX_PKG_VERSION=2022.05.29
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="git+https://github.com/samhocevar/zzuf"
TERMUX_PKG_SHA256=a49c6704adf58d39d90fd27503d5b9748a7481ba70d92a0f4b8f9c480e9fd6ce
TERMUX_PKG_GIT_BRANCH=master

termux_step_pre_configure() {
	autoreconf -fi

	CPPFLAGS+=" -D__USE_GNU"
}
