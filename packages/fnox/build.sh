TERMUX_PKG_HOMEPAGE=https://fnox.jdx.dev/
TERMUX_PKG_DESCRIPTION="A flexible secret management tool supporting multiple providers and encryption methods"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Jules Amonith <examosa@fastmail.com>"
TERMUX_PKG_VERSION="1.52.0"
TERMUX_PKG_SRCURL="https://github.com/jdx/fnox/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=bb922291f9251b915623d51b8b147ff18e238aceda4466be3a5f7ea496344891
TERMUX_PKG_DEPENDS="openssl"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--no-default-features
--features aws,azure,enpass,gcp,keeper,kubernetes
"

termux_step_pre_configure() {
	termux_setup_cmake
	termux_setup_rust

	local -u env_host="${CARGO_TARGET_NAME//-/_}"
	local libgcc
	libgcc=$("${CC}" -print-libgcc-file-name)
	# jitterentropy needs -O0, which -Oz in CFLAGS overrides
	export \
		OPENSSL_NO_VENDOR=1 \
		AWS_LC_SYS_NO_JITTER_ENTROPY=1 \
		CARGO_TARGET_"${env_host}"_RUSTFLAGS+=" -C link-arg=${libgcc}"

	cargo vendor
	local dir keep remove=()
	printf -v keep '|%s' \
		arboard \
		aws-lc-sys \
		cc \
		rustls-platform-verifier \
		x11rb-protocol
	keep="^vendor/(${keep:1})/$"
	for dir in vendor/*/; do
		[[ ${dir} =~ ${keep} ]] || remove+=("${dir}")
	done
	((${#remove[@]} > 0)) && rm -rf "${remove[@]}"

	patch -p1 -d vendor/cc \
		<"${TERMUX_PKG_BUILDER_DIR}/rust-cc-do-not-concatenate-all-the-CFLAGS.diff"
	patch -p1 -d vendor/aws-lc-sys \
		<"${TERMUX_PKG_BUILDER_DIR}/aws-lc-sys-fix-getentropy.diff"

	find vendor/rustls-platform-verifier -type f -exec sed -i \
		-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
		-e 's|ANDROID|DISABLING_THIS_BECAUSE_IT_IS_FOR_BUILDING_AN_APK|g' \
		-e 's|"linux"|"android"|g' \
		{} +

	find vendor/{arboard,x11rb-protocol} -type f -exec sed -i \
		-e 's|android|disabling_this_because_it_is_for_building_an_apk|g' \
		-e "s|/tmp|${TERMUX__PREFIX__TMP_DIR}|g" \
		{} +

	cat >>Cargo.toml <<-'EOF'

		[patch.crates-io]
		arboard.path = "./vendor/arboard"
		aws-lc-sys.path = "./vendor/aws-lc-sys"
		cc.path = "./vendor/cc"
		rustls-platform-verifier.path = "./vendor/rustls-platform-verifier"
		x11rb-protocol.path = "./vendor/x11rb-protocol"
	EOF

	cargo metadata --offline --format-version=1 >/dev/null
}

termux_step_post_make_install() {
	local -A completions=(
		[bash]="bash-completion/completions/${TERMUX_PKG_NAME}"
		[elvish]="elvish/lib/${TERMUX_PKG_NAME}.elv"
		[fish]="fish/vendor_completions.d/${TERMUX_PKG_NAME}.fish"
		[nu]="nushell/vendor/autoload/${TERMUX_PKG_NAME}.nu"
		[zsh]="zsh/site-functions/_${TERMUX_PKG_NAME}"
	)

	local -u env_host="${CARGO_TARGET_NAME//-/_}"
	local path shell
	for shell in "${!completions[@]}"; do
		path="${TERMUX__PREFIX__SHARE_DIR}/${completions[${shell}]}"
		mkdir -p "${path%/*}"
		if [[ ${TERMUX_ON_DEVICE_BUILD} == "true" ]]; then
			"${TERMUX__PREFIX__BIN_DIR}/${TERMUX_PKG_NAME}" \
				completion "${shell}" >"${path}"
		else
			(
				unset \
					CC CXX CFLAGS CXXFLAGS CPPFLAGS LDFLAGS \
					AR AS CPP LD RANLIB READELF STRIP \
					OPENSSL_NO_VENDOR AWS_LC_SYS_NO_JITTER_ENTROPY \
					PKG_CONFIG_LIBDIR PKG_CONFIG_PATH \
					"CARGO_TARGET_${env_host}_RUSTFLAGS"
				cargo run --no-default-features \
					--bin "${TERMUX_PKG_NAME}" -- \
					completion "${shell}" >"${path}"
			)
		fi
	done
}
