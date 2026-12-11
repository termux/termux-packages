TERMUX_PKG_HOMEPAGE="https://github.com/mop-tracker/mop"
TERMUX_PKG_DESCRIPTION="Stock market tracker"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_GIT_COMMIT=aec04cfc78c77b116ab4fe2f4ed5034c5c004f58
TERMUX_PKG_GIT_COMMIT_DATE=20251228
TERMUX_PKG_VERSION="2025.12.28"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="git+https://github.com/mop-tracker/mop"
TERMUX_PKG_SHA256=faf8d6c5119e4086976183ec2725ce9200fe9aa7fb130d2f921fe16a3afbe946
TERMUX_PKG_GIT_BRANCH=master
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=false

termux_step_make() {
	termux_setup_golang

	go mod init || :
	go mod tidy

	go build -o mop $TERMUX_PKG_SRCDIR/cmd/mop
}

termux_step_make_install() {
	install -Dm755 -t "${TERMUX_PREFIX}/bin" mop
}
