# shellcheck shell=bash disable=SC1091 disable=SC2086 disable=SC2155

__termux_wrap_cargo_tool() {
	local _wrapper_dir="${TERMUX_PKG_TMPDIR}/cargo-bin" _template _tool _wrapper_bin
	_template=$(< "${TERMUX_SCRIPTDIR}/scripts/build/setup/cargo_tool_wrapper.sh.in")

	mkdir -p "${_wrapper_dir}"
	for _tool in "$@"; do
		[[ -x "${_tool}" && "${_tool}" != "${_wrapper_dir}/"* ]] || continue
		_wrapper_bin="${_wrapper_dir}/${_tool##*/}"
		printf '%s\n' "${_template//@CARGO_TOOL_BIN@/"${_tool@Q}"}" > "${_wrapper_bin}"
		chmod +x "${_wrapper_bin}"
	done

	[[ -x "${_wrapper_dir}/cargo" ]] && export CARGO="${_wrapper_dir}/cargo"
	[[ "${PATH}:" == "${_wrapper_dir}:"* ]] || export PATH="${_wrapper_dir}:${PATH}"
	hash -r
}

termux_setup_rust() {
	local _cargo
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]]; then
		if ! type -P rustc >/dev/null; then
			cat <<- EOL
			Package 'rust' is not installed.
			You can install it with

			pkg install rust

			pacman -S rust
			EOL
			exit 1
		fi
		local RUSTC_VERSION=$(rustc --version | awk '{ print $2 }')
		if [[ -n "${TERMUX_RUST_VERSION-}" && "${TERMUX_RUST_VERSION-}" != "${RUSTC_VERSION}" ]]; then
			cat <<- EOL >&2
			WARN: On device build with old rust version is not possible!
			TERMUX_RUST_VERSION = ${TERMUX_RUST_VERSION}
			RUSTC_VERSION       = ${RUSTC_VERSION}
			EOL
		fi
		if [[ -x "${TERMUX__PREFIX__BIN_DIR}/cargo" ]]; then
			_cargo="${TERMUX__PREFIX__BIN_DIR}/cargo"
		else
			_cargo=$(type -P cargo)
		fi
	else
		if [[ -z "${TERMUX_RUST_VERSION-}" ]]; then
			TERMUX_RUST_VERSION=$(. "${TERMUX_SCRIPTDIR}"/packages/rust/build.sh; echo ${TERMUX_PKG_VERSION})
		fi
		if [[ "${TERMUX_RUST_VERSION}" == *"~beta"* ]]; then
			TERMUX_RUST_VERSION="beta"
		fi

		curl https://sh.rustup.rs -sSfo "${TERMUX_PKG_TMPDIR}"/rustup.sh
		sh "${TERMUX_PKG_TMPDIR}"/rustup.sh -y --default-toolchain "${TERMUX_RUST_VERSION}"

		local _cargo_bin_dir="${CARGO_HOME:-${HOME}/.cargo}/bin"
		export PATH="${_cargo_bin_dir}:${PATH}"
		_cargo="${_cargo_bin_dir}/cargo"

		if [[ -n "${CARGO_TARGET_NAME-}" ]]; then
			# Specific version toolchain
			rustup target add "${CARGO_TARGET_NAME}" --toolchain "${TERMUX_RUST_VERSION}"
			# Default / Stable / rust-toolchain.toml toolchain
			rustup target add "${CARGO_TARGET_NAME}"
		fi
	fi

	__termux_wrap_cargo_tool "${_cargo}"
}
