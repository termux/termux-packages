TERMUX_PKG_HOMEPAGE=https://github.com/dvorka/hstr
TERMUX_PKG_DESCRIPTION="Shell history suggest box for bash and zsh"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="3.3"
TERMUX_PKG_SRCURL="https://github.com/dvorka/hstr/archive/refs/tags/v.${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=ca458520804b1494ac3af4cfaafe484468ff00978aa4528fc4ef0536e383374a
TERMUX_PKG_DEPENDS="ncurses, readline"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
ac_cv_file__tmp_hstr_ms_wsl=no
"

termux_step_pre_configure() {
	autoreconf -fi
}
