TERMUX_PKG_HOMEPAGE=https://grafana.com/
TERMUX_PKG_DESCRIPTION="The open-source platform for monitoring and observability"
TERMUX_PKG_LICENSE="AGPL-3.0-only"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1:13.4.0"
TERMUX_PKG_SRCURL="git+https://github.com/grafana/grafana"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_MAKE_ARGS="SPEC_TARGET= MERGED_SPEC_TARGET="
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_UPDATE_TAG_TYPE=latest-release-tag
TERMUX_PKG_UPDATE_VERSION_REGEXP="\d+\.\d+\.\d+"

termux_step_post_get_source() {
	termux_setup_golang
	go work vendor
}

termux_step_pre_configure() {
	termux_setup_nodejs

	local pnpm_dir="$TERMUX_PKG_TMPDIR/pnpm"
	npm install --prefix "$pnpm_dir" "$(node -p 'require("./package.json").packageManager')"
	export PATH="$pnpm_dir/node_modules/.bin:$PATH"

	NODE_OPTIONS+=" --max-old-space-size=6000"
	NODE_OPTIONS+=" --openssl-legacy-provider"
}

termux_step_make() {
	make "$TERMUX_PKG_EXTRA_MAKE_ARGS" build-go
	make "$TERMUX_PKG_EXTRA_MAKE_ARGS" deps-js
	make "$TERMUX_PKG_EXTRA_MAKE_ARGS" build-js
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX"/bin bin/*/*/grafana
	local c
	for c in server cli; do
		cat > "$TERMUX_PREFIX/bin/grafana-$c" <<-EOF
			#!$TERMUX_PREFIX/bin/sh
			echo "Deprecation warning: 'grafana-$c' is deprecated, use 'grafana $c' instead." >&2
			exec "$TERMUX_PREFIX/bin/grafana" $c "\$@"
		EOF
		chmod 0700 "$TERMUX_PREFIX/bin/grafana-$c"
	done
	local sharedir="$TERMUX_PREFIX/share/grafana"
	mkdir -p "$sharedir"
	for d in conf public; do
		cp -rT $d "$sharedir"/$d
	done
}
