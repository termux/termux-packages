# shellcheck shell=bash
termux_setup_cargo_auditable() {
	local TERMUX_CARGO_AUDITABLE_VERSION=0.7.8
	local TERMUX_CARGO_AUDITABLE_SHA256=6de0005fc0d414551da45d679bca258565d521ff8ee51c9da10ceed6b957a033
	local TERMUX_CARGO_AUDITABLE_TARNAME="cargo-auditable-x86_64-unknown-linux-musl.tar.xz"
	local TERMUX_CARGO_AUDITABLE_URL="https://github.com/rust-secure-code/cargo-auditable/releases/download/v${TERMUX_CARGO_AUDITABLE_VERSION}/${TERMUX_CARGO_AUDITABLE_TARNAME}"
	local TERMUX_CARGO_AUDITABLE_TARFILE="${TERMUX_PKG_TMPDIR}/${TERMUX_CARGO_AUDITABLE_TARNAME}"
	local TERMUX_CARGO_AUDITABLE_FOLDER="${TERMUX_COMMON_CACHEDIR}/cargo-auditable-${TERMUX_CARGO_AUDITABLE_VERSION}"
	if [[ "${TERMUX_PACKAGES_OFFLINE-false}" == "true" ]]; then
		TERMUX_CARGO_AUDITABLE_FOLDER="${TERMUX_SCRIPTDIR}/build-tools/cargo-auditable-${TERMUX_CARGO_AUDITABLE_VERSION}"
	fi

	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]]; then
		if [[ -z "$(command -v cargo-auditable)" ]]; then
			cat <<- EOL
			Package 'cargo-auditable' is not installed.
			You can install it with

			pkg install cargo-auditable

			pacman -S cargo-auditable
			EOL
			exit 1
		fi
		return
	fi

	if [[ ! -d "${TERMUX_CARGO_AUDITABLE_FOLDER}" ]]; then
		termux_download "${TERMUX_CARGO_AUDITABLE_URL}" \
			"${TERMUX_CARGO_AUDITABLE_TARFILE}" \
			"${TERMUX_CARGO_AUDITABLE_SHA256}"
		rm -Rf "${TERMUX_CARGO_AUDITABLE_FOLDER}"
		mkdir -p "${TERMUX_CARGO_AUDITABLE_FOLDER}"
		tar -xf "${TERMUX_CARGO_AUDITABLE_TARFILE}" -C "${TERMUX_CARGO_AUDITABLE_FOLDER}" --strip-components=1
	fi

	export PATH="${TERMUX_CARGO_AUDITABLE_FOLDER}:${PATH}"
}
