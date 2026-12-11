TERMUX_PKG_HOMEPAGE="https://github.com/akurdunkar/gomp"
TERMUX_PKG_DESCRIPTION="MPD client inspired by ncmpcpp with builtin cover-art view and LastFM integration"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_GIT_COMMIT=3887b24f1104805eb53af7b2e94c542d14c25f3f
TERMUX_PKG_VERSION=2024.07.01
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="git+https://github.com/aditya-K2/gomp"
TERMUX_PKG_SHA256=a2b34b83ffe003fb6033ef48486e6f5a7c671449c29281d3d05d3bac97c97a64
TERMUX_PKG_GIT_BRANCH=master
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_DEPENDS="mpd"
TERMUX_PKG_AUTO_UPDATE=false

termux_step_make() {
	termux_setup_golang
	export GOFLAGS="-buildmode=pie -trimpath -mod=readonly -modcacherw"
	go build -o gomp
}

termux_step_make_install() {
	install -Dm700 gomp $TERMUX_PREFIX/bin/
}
