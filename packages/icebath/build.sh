TERMUX_PKG_HOMEPAGE=https://icebath.app
TERMUX_PKG_DESCRIPTION="A tiling agentic harness and netrunner toolkit"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@nickheyer"
TERMUX_PKG_VERSION="2.0.3"
TERMUX_PKG_SRCURL=git+https://github.com/nickheyer/icebath
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="resolv-conf"
TERMUX_PKG_RECOMMENDS="git, termux-api"
TERMUX_PKG_SUGGESTS="termux-services"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	termux_setup_golang

	local commit committed
	commit="$(git -C "$TERMUX_PKG_SRCDIR" rev-parse HEAD)"
	committed="$(git -C "$TERMUX_PKG_SRCDIR" log -1 --format=%cI)"

	# The version, the commit and the commit's time are given as install.built takes them, each followed by its comma, and Go leaves
	# its own stamp of the source's repository out, so the program is the build of the release whatever the builder did to the tree
	go build \
		-trimpath \
		-buildvcs=false \
		-mod=readonly \
		-modcacherw \
		-tags goolm \
		-ldflags "-s -w \
		-X github.com/nickheyer/icebath/v2/internal/install.built=icebath-build,v${TERMUX_PKG_VERSION},${commit},${committed}, \
		" \
		-o icebath \
		./cmd/icebath
}

termux_step_make_install() {
	install -Dm700 icebath "$TERMUX_PREFIX/bin/icebath"
}
