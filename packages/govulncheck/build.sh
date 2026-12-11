TERMUX_PKG_HOMEPAGE="https://pkg.go.dev/golang.org/x/vuln/cmd/govulncheck"
TERMUX_PKG_DESCRIPTION="Reports known vulnerabilities affecting Go code"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Security"
TERMUX_PKG_LICENSE="BSD"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.11.0"
TERMUX_PKG_SRCURL="https://github.com/golang/vuln/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=1b9c3be90f4363400fa15f643a6af8b80df055e405e02faf976e5083a8792ac9
TERMUX_PKG_UPDATE_TAG_TYPE=newest-tag
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

# This repo (golang.org/x/vuln) contains the govulncheck CLI along with
# internal packages for the Go vulnerability database client; we only
# build and package the govulncheck subcommand out of it.
termux_step_make() {
	termux_setup_golang
	go build \
		-trimpath \
		-ldflags="-s -w" \
		-o govulncheck \
		./cmd/govulncheck
}

termux_step_make_install() {
	install -Dm755 govulncheck "$TERMUX_PREFIX/bin/govulncheck"
}
