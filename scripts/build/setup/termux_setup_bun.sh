# shellcheck shell=bash

termux_setup_bun() {
	local TERMUX_BUN_VERSION="${TERMUX_BUN_VERSION:-1.5.0}"
	local TERMUX_BUN_SHA256="a88270d43012c3dd0bf41f1977af753851c383b179c889ae1dba822c43533b8e"

	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]]; then
		if ! command -v bun; then
			cat <<- EOL
			Package 'bun' is not installed.
			You can install it with

			pkg install bun
			EOL
			exit 1
		fi
		return
	fi

	local TERMUX_BUN_DIR="${TERMUX_COMMON_CACHEDIR}/bun-${TERMUX_BUN_VERSION}"
	if [[ "${TERMUX_PACKAGES_OFFLINE-false}" == "true" ]]; then
		TERMUX_BUN_DIR="${TERMUX_SCRIPTDIR}/build-tools/bun-${TERMUX_BUN_VERSION}"
	fi

	if [[ ! -x "${TERMUX_BUN_DIR}/bun" ]]; then
		mkdir -p "${TERMUX_BUN_DIR}"
		local TERMUX_BUN_ZIP="${TERMUX_PKG_TMPDIR}/bun-${TERMUX_BUN_VERSION}.zip"
		termux_download \
			"https://github.com/oven-sh/bun/releases/download/bun-v${TERMUX_BUN_VERSION}/bun-linux-x64.zip" \
			"${TERMUX_BUN_ZIP}" \
			"${TERMUX_BUN_SHA256}"

		unzip -oq "${TERMUX_BUN_ZIP}" -d "${TERMUX_PKG_TMPDIR}/bun-linux-x64-extracted"
		mv -f "${TERMUX_PKG_TMPDIR}/bun-linux-x64-extracted/bun-linux-x64/bun" "${TERMUX_BUN_DIR}/bun"
		rm -rf "${TERMUX_PKG_TMPDIR}/bun-linux-x64-extracted" "${TERMUX_BUN_ZIP}"

		chmod 755 "${TERMUX_BUN_DIR}/bun"
		ln -sf bun "${TERMUX_BUN_DIR}/bunx"
	fi

	export PATH="${TERMUX_BUN_DIR}:${PATH}"
}
