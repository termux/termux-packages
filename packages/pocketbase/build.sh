TERMUX_PKG_HOMEPAGE=https://pocketbase.io
TERMUX_PKG_DESCRIPTION="An open source Go backend"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.44.0"
TERMUX_PKG_SRCURL="git+https://ganigeorgiev.com/git/pocketbase/pocketbase"
TERMUX_PKG_SHA256=6c68676200059b4617de2137659c0bd74712a9eb67d41ca2eaf0a4f20d487e16
TERMUX_PKG_DEPENDS="resolv-conf"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_golang

	mkdir ./gopath
	export GOPATH="$PWD/gopath"

	go mod vendor
	patch -p1 < "$TERMUX_PKG_BUILDER_DIR/modernc-libc-statx.diff"

	cd "$TERMUX_PKG_SRCDIR/examples/base"

	export GOBUILD=CGO_ENABLED=0

	go build \
		-trimpath \
		-ldflags "-X ganigeorgiev.com/pocketbase/pocketbase.Version=$TERMUX_PKG_VERSION" \
		-o "pocketbase.bin" \
		main.go
}

termux_step_make_install() {
	install -m700 examples/base/pocketbase.bin "${TERMUX_PREFIX}"/bin/pocketbase
}
