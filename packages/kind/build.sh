TERMUX_PKG_HOMEPAGE="https://kind.sigs.k8s.io/"
TERMUX_PKG_DESCRIPTION="Tool for running local Kubernetes clusters using container nodes"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Cloud"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.33.0"
TERMUX_PKG_SRCURL="https://github.com/kubernetes-sigs/kind/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=8b00b127eb567f30b028cb032d236d990404e9fd83ce7798db7f9c7a305fab34
TERMUX_PKG_RECOMMENDS="docker-cli"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_golang

	go build -trimpath -ldflags="-s -w" -o kind .
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" kind
}
