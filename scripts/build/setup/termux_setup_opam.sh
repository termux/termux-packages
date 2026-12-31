# shellcheck shell=bash

termux_setup_opam() {
	local TERMUX_OPAM_VERSION=2.6.1
	local TERMUX_OPAM_SHA256=b533d393a6967150d6ef41cb3d71e147e93ecbabeb59e921aa412c0ae79ebe3d
	export TERMUX_OPAM_VERSION
	TERMUX_OPAM_DIR="${TERMUX_COMMON_CACHEDIR}/opam-${TERMUX_OPAM_VERSION}"
	export TERMUX_OPAM_DIR

	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]]; then
		local opam_install_command=""
		case "$TERMUX_APP_PACKAGE_MANAGER" in
			"apt")
				if [[ "$(dpkg-query -W -f '${db:Status-Status}\n' opam 2>/dev/null)" != "installed" ]]; then
					opam_install_command="apt update && apt install opam"
				fi
				;;
			"pacman")
				if ! pacman -Q opam 2>/dev/null; then
					opam_install_command="pacman -Syu opam"
				fi
				;;
		esac
		if (( ${#opam_install_command} )); then
			echo "Package 'opam' is not installed."
			echo "You can install it with"
			echo
			echo "  pkg install opam"
			echo
			echo "  $opam_install_command"
			echo
			exit 1
		fi
		return
	fi

	local opam_bin_name="opam-${TERMUX_OPAM_VERSION}-x86_64-linux"
	local opam_url="https://github.com/ocaml/opam/releases/download/${TERMUX_OPAM_VERSION}/${opam_bin_name}"

	if [[ ! -x "${TERMUX_OPAM_DIR}/opam" ]]; then
		echo "termux_setup_opam: installing opam ${TERMUX_OPAM_VERSION}"
		termux_download "${opam_url}" "${TERMUX_PKG_TMPDIR}/${opam_bin_name}" "${TERMUX_OPAM_SHA256}"
		install -v -Dm700 "${TERMUX_PKG_TMPDIR}/${opam_bin_name}" "${TERMUX_OPAM_DIR}/opam"
	else
		echo "termux_setup_opam: opam ${TERMUX_OPAM_VERSION} is already installed"
	fi

	export PATH="${TERMUX_OPAM_DIR}:${PATH}"

	OPAMROOT="${OPAMROOT:-${TERMUX_COMMON_CACHEDIR}/opam-root}"
	export OPAMROOT
	if [[ ! -f "${OPAMROOT}/config" ]]; then
		echo "termux_setup_opam: initializing OPAMROOT at ${OPAMROOT}"
		opam init --disable-sandboxing --bare --no-setup --yes
	fi
}
