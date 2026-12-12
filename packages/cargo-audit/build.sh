TERMUX_PKG_HOMEPAGE="https://rustsec.org"
TERMUX_PKG_DESCRIPTION="Audit Cargo.lock for crates with security vulnerabilities reported to the RustSec Advisory Database"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Security"
TERMUX_PKG_LICENSE="MIT, Apache-2.0"
TERMUX_PKG_LICENSE_FILE="cargo-audit/LICENSE-MIT, cargo-audit/LICENSE-APACHE"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="0.23.0"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/rustsec/rustsec/archive/refs/tags/cargo-audit/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=9d3950c98058e14c3ee82d73632581dc12d2e0f655c270169ce95ab3bc9d0cc7
TERMUX_PKG_DEPENDS="ca-certificates"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="cargo-audit/v\K[0-9]+\.[0-9]+\.[0-9]+"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust

	cargo vendor --manifest-path cargo-audit/Cargo.toml

	find ./vendor \
		-mindepth 1 -maxdepth 1 -type d \
		! -wholename ./vendor/rustls-platform-verifier \
		-exec rm -rf '{}' \;

	find vendor/rustls-platform-verifier -type f -print0 | \
		xargs -0 sed -i \
		-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
		-e 's|ANDROID|DISABLING_THIS_BE_CAUSE_IT_IS_FOR_BUILDING_AN_APK|g' \
		-e 's|"linux"|"android"|g'

	find vendor/rustls-platform-verifier -type f -print0 | \
		xargs -0 sed -i \
		-e "s|/etc|$TERMUX_PREFIX/etc|g"

	sed -i '/^\[patch\.crates-io\]/a rustls-platform-verifier = { path = "./vendor/rustls-platform-verifier" }' Cargo.toml
}

termux_step_make() {
	termux_setup_rust

	cargo build \
		--release \
		--target "${CARGO_TARGET_NAME}" \
		--manifest-path cargo-audit/Cargo.toml
}

termux_step_make_install() {
	install -Dm755 \
		"target/${CARGO_TARGET_NAME}/release/cargo-audit" \
		"$TERMUX_PREFIX/bin/cargo-audit"
}
