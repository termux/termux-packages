TERMUX_PKG_HOMEPAGE=https://tombi-toml.github.io/tombi/
TERMUX_PKG_DESCRIPTION="TOML formatter, linter, and language server (LSP)"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Jules Amonith <examosa@fastmail.com>"
TERMUX_PKG_VERSION="1.12.0"
TERMUX_PKG_SRCURL="https://github.com/tombi-toml/tombi/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=01f3f94be00b4643fa2fa777da8b414424174c8ec2904dfca3aa7d4179a5ef1b
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_get_source() {
	# Upstream versions via git tags, so release archives carry the
	# 0.0.0-dev workspace placeholder, which tombi-cli's build.rs falls
	# back to when .git is absent. Substitute the real version so
	# `tombi --version` reports it correctly.
	# https://github.com/tombi-toml/tombi/blob/refs/tags/v1.12.0/rust/tombi-cli/build.rs
	sed -i "s/0\.0\.0-dev/${TERMUX_PKG_VERSION}/g" Cargo.{lock,toml}
}

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	cargo build \
		--jobs "${TERMUX_PKG_MAKE_PROCESSES}" \
		--locked \
		--package tombi-cli \
		--release \
		--target "${CARGO_TARGET_NAME}"
}

termux_step_make_install() {
	install -Dm755 -t "${TERMUX__PREFIX__BIN_DIR}" \
		"target/${CARGO_TARGET_NAME}/release/${TERMUX_PKG_NAME}"
}

termux_step_post_make_install() {
	local -Ar completions=(
		[bash]="bash-completion/completions/${TERMUX_PKG_NAME}"
		[elvish]="elvish/lib/${TERMUX_PKG_NAME}.elv"
		[fish]="fish/vendor_completions.d/${TERMUX_PKG_NAME}.fish"
		[zsh]="zsh/site-functions/_${TERMUX_PKG_NAME}"
	)

	local cmd path shell

	if [[ ${TERMUX_ON_DEVICE_BUILD} == "true" ]]; then
		cmd=("${TERMUX__PREFIX__BIN_DIR}/${TERMUX_PKG_NAME}")
	else
		# cc-rs appends CFLAGS to CFLAGS_<target>, so Android target
		# flags leak into host build scripts (ring) when cross-compiling.
		cmd=(
			env
			--unset={CC,CXX,CFLAGS,CXXFLAGS,CPPFLAGS,LDFLAGS}
			--unset={AR,AS,CPP,LD,RANLIB,READELF,STRIP}
			cargo run --locked --package tombi-cli --
		)
	fi

	for shell in "${!completions[@]}"; do
		path="${TERMUX__PREFIX__SHARE_DIR}/${completions[${shell}]}"
		mkdir -p "${path%/*}"
		"${cmd[@]}" completion "${shell}" >"${path}"
	done
}
