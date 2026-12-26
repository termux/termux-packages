TERMUX_PKG_HOMEPAGE=https://opentofu.org/
TERMUX_PKG_DESCRIPTION="Open source infrastructure as code tool"
TERMUX_PKG_LICENSE="MPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.13.13"
TERMUX_PKG_SRCURL="https://github.com/opentofu/opentofu/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=a2c28128e38dabc5f0bf9c3de4ae02128cc9cf9be47b041ecfcc77b1d48e35b7
TERMUX_PKG_SUGGESTS="git"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	termux_setup_golang

	export GOFLAGS="-buildmode=pie -trimpath -mod=readonly -modcacherw"

	local _ldflags="-X github.com/opentofu/opentofu/version.dev=no"
	go build -ldflags "${_ldflags}" -o tofu ./cmd/tofu
}

termux_step_make_install() {
	install -Dm700 -t "${TERMUX_PREFIX}/bin" tofu
}

termux_step_post_make_install() {
	# Shell completions (binary is invoked with COMP_LINE/COMP_POINT by the shell).
	mkdir -p "${TERMUX_PREFIX}/share/bash-completion/completions"
	mkdir -p "${TERMUX_PREFIX}/share/zsh/site-functions"

	echo "complete -C \"${TERMUX_PREFIX}/bin/tofu\" tofu" \
		> "${TERMUX_PREFIX}/share/bash-completion/completions/tofu"

	cat <<- EOF > "${TERMUX_PREFIX}/share/zsh/site-functions/_tofu"
		#compdef tofu
		autoload -U +X bashcompinit && bashcompinit
		complete -o nospace -C "${TERMUX_PREFIX}/bin/tofu" tofu
	EOF
}
