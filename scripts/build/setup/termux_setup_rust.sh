# shellcheck shell=bash disable=SC1091 disable=SC2086 disable=SC2155
termux_setup_rust() {
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]]; then
		if [[ -z "$(command -v rustc)" ]]; then
			cat <<- EOL
			Package 'rust' is not installed.
			You can install it with

			pkg install rust

			pacman -S rust
			EOL
			exit 1
		fi
		local RUSTC_VERSION="$(rustc --version | awk '{ print $2 }')"
		if [[ -n "${TERMUX_RUST_VERSION-}" && "${TERMUX_RUST_VERSION-}" != "${RUSTC_VERSION}" ]]; then
			cat <<- EOL >&2
			WARN: On device build with old rust version is not possible!
			TERMUX_RUST_VERSION = ${TERMUX_RUST_VERSION}
			RUSTC_VERSION       = ${RUSTC_VERSION}
			EOL
		fi
		termux_setup_cargo_auditable
		write_cargo_wrapper "${TERMUX_PREFIX}/bin/sh" "${TERMUX_PREFIX}/bin/cargo"
		return
	fi

	if [[ -z "${TERMUX_RUST_VERSION-}" ]]; then
		TERMUX_RUST_VERSION="$(. "${TERMUX_SCRIPTDIR}"/packages/rust/build.sh; echo "${TERMUX_PKG_VERSION}")"
	fi
	if [[ "${TERMUX_RUST_VERSION}" == *"~beta"* ]]; then
		TERMUX_RUST_VERSION="beta"
	fi

	curl https://sh.rustup.rs -sSfo "${TERMUX_PKG_TMPDIR}"/rustup.sh
	sh "${TERMUX_PKG_TMPDIR}"/rustup.sh -y --default-toolchain "${TERMUX_RUST_VERSION}"

	export PATH="${HOME}/.cargo/bin:${PATH}"

	if [[ -n "${CARGO_TARGET_NAME-}" ]]; then
		# Specific version toolchain
		rustup target add "${CARGO_TARGET_NAME}" --toolchain "${TERMUX_RUST_VERSION}"
		# Default / Stable / rust-toolchain.toml toolchain
		rustup target add "${CARGO_TARGET_NAME}"
	fi

	termux_setup_cargo_auditable
	write_cargo_wrapper "/bin/sh" "${HOME}/.cargo/bin/cargo"
}

# "cargo auditable" affects packages that uses cargo, exceptions are:
# firefox, thunderbird - uses mach
# mesa - uses meson
# rust - bootstraps from own multi stages cargo
# https://github.com/rust-secure-code/cargo-auditable/blob/master/REPLACING_CARGO.md
write_cargo_wrapper() {
	local SH="$1"
	local REAL_CARGO="$2"

	rm -fr "${TERMUX_PKG_TMPDIR}/cargo"
	mkdir -p "${TERMUX_PKG_TMPDIR}"

	if [[ "${TERMUX_CARGO_AUDITABLE}" == "true" ]]; then
		cat << EOL > "${TERMUX_PKG_TMPDIR}/cargo"
#!${SH}
REAL_CARGO="${REAL_CARGO}"
case "\$1" in
+*)
	toolchain="\$1"
	shift
	exec "\$REAL_CARGO" "\$toolchain" auditable "\$@"
	;;
*)
	exec "\$REAL_CARGO" auditable "\$@"
	;;
esac
EOL
	else
		ln -fs "${REAL_CARGO}" "${TERMUX_PKG_TMPDIR}/cargo"
	fi

	chmod +x "${TERMUX_PKG_TMPDIR}/cargo"
	export PATH="${TERMUX_PKG_TMPDIR}:${PATH}"
}
