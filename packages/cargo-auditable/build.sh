TERMUX_PKG_HOMEPAGE="https://github.com/rust-secure-code/cargo-auditable"
TERMUX_PKG_DESCRIPTION="Make production Rust binaries auditable"
TERMUX_PKG_LICENSE="Apache-2.0, MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE-APACHE, LICENSE-MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.7.8"
TERMUX_PKG_SRCURL="https://github.com/rust-secure-code/cargo-auditable/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=42dc4181cccccac38b38d877febece32e324c3f72b2664c628113c1686926adc
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	local BINS=()
	BINS+=("cargo-auditable")
	BINS+=("rust-audit-info")

	local bin
	for bin in "${BINS[@]}"; do
		cargo build \
			--jobs "${TERMUX_PKG_MAKE_PROCESSES}" \
			--target "${CARGO_TARGET_NAME}" \
			--manifest-path "${bin}/Cargo.toml" \
			--target-dir target \
			--release
	done
}

termux_step_make_install() {
	install -Dm755 -t "${TERMUX_PREFIX}/bin" \
		"target/${CARGO_TARGET_NAME}/release/cargo-auditable" \
		"target/${CARGO_TARGET_NAME}/release/rust-audit-info"
}
