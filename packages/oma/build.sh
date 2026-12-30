TERMUX_PKG_HOMEPAGE=https://aosc.io/oma
TERMUX_PKG_DESCRIPTION="oma is an attempt at reworking APT's interface"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.28.4"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/AOSC-Dev/oma/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=0d1ecfe86e58e125672373f5b568e0b74fed6c387ed8e2d60e8e0b30b9c7b3c5
TERMUX_PKG_DEPENDS="libnettle, apt (>= 3.0.0)"
TERMUX_PKG_RECOMMENDS="ripgrep"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="v\d+\.\d+\.\d+(?!-)"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--no-default-features
--features nice-setup
"

termux_step_pre_configure() {
	termux_setup_rust

	cargo vendor
	find ./vendor \
		-mindepth 1 -maxdepth 1 -type d \
		! -wholename ./vendor/rustls-platform-verifier \
		-exec rm -rf '{}' \;

	find vendor/rustls-platform-verifier -type f -print0 | \
		xargs -0 sed -i \
		-e 's|"android"|"disabling_this_because_it_is_for_building_an_apk"|g' \
		-e "s|ANDROID|DISABLING_THIS_BECAUSE_IT_IS_FOR_BUILDING_AN_APK|g" \
		-e 's|"linux"|"android"|g'

	echo "" >> Cargo.toml
	echo '[patch.crates-io]' >> Cargo.toml
	echo 'rustls-platform-verifier = { path = "./vendor/rustls-platform-verifier" }' >> Cargo.toml

	# hardcoded upstream both /data/data/com.termux/files/usr and /data/data/com.termux/cache
	local original_name_component_one="com."
	local original_name_component_two="termux"
	local original_name="${original_name_component_one}${original_name_component_two}"
	if [[ "${original_name}" != "${TERMUX_APP__PACKAGE_NAME}" ]]; then
		find "$TERMUX_PKG_SRCDIR" -type f | \
			xargs -n 1 sed -i -e "s%${original_name}%${TERMUX_APP__PACKAGE_NAME}%g"
	fi

	# error: function-like macro '__GLIBC_USE' is not defined
	export BINDGEN_EXTRA_CLANG_ARGS="--sysroot ${TERMUX_STANDALONE_TOOLCHAIN}/sysroot"
	case "${TERMUX_ARCH}" in
	arm) BINDGEN_EXTRA_CLANG_ARGS+=" --target=arm-linux-androideabi${TERMUX_PKG_API_LEVEL}" ;;
	*) BINDGEN_EXTRA_CLANG_ARGS+=" --target=${TERMUX_ARCH}-linux-android${TERMUX_PKG_API_LEVEL}" ;;
	esac
	CXXFLAGS+=" $CPPFLAGS"
}

termux_step_make() {
	cargo build --jobs $TERMUX_PKG_MAKE_PROCESSES --target $CARGO_TARGET_NAME --release $TERMUX_PKG_EXTRA_CONFIGURE_ARGS
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "target/${CARGO_TARGET_NAME}/release/oma"

	install -Dm644 "$TERMUX_PKG_SRCDIR/README.md" "$TERMUX_PREFIX/share/doc/oma/README"
	install -Dm644 "$TERMUX_PKG_SRCDIR/data/apt.conf.d/50oma-debian.conf" "$TERMUX_PREFIX/etc/apt/apt.conf.d/50oma.conf"
	install -Dm644 "$TERMUX_PKG_SRCDIR/data/config/oma-debian.toml" "$TERMUX_PREFIX/etc/oma.toml"

	install -Dm644 /dev/null "${TERMUX_PREFIX}/share/bash-completion/completions/oma.bash"
	install -Dm644 /dev/null "${TERMUX_PREFIX}/share/zsh/site-functions/_oma"
	install -Dm644 /dev/null "${TERMUX_PREFIX}/share/fish/vendor_completions.d/oma.fish"
}

termux_step_create_debscripts() {
	cat <<-EOF >./postinst
		#!${TERMUX_PREFIX}/bin/sh
		COMPLETE=bash oma > ${TERMUX_PREFIX}/share/bash-completion/completions/oma.bash
		COMPLETE=zsh oma > ${TERMUX_PREFIX}/share/zsh/site-functions/_oma
		COMPLETE=fish oma > ${TERMUX_PREFIX}/share/fish/vendor_completions.d/oma.fish
		LOCALE=\$(/system/bin/getprop persist.sys.locale 2>/dev/null || echo "C")
		case "\$LOCALE" in
		zh-CN) LANG=zh_CN.UTF-8 oma generate-manpages --path $TERMUX_PREFIX/share/man/man1/ ;;
		zh-TW) LANG=zh_TW.UTF-8 oma generate-manpages --path $TERMUX_PREFIX/share/man/man1/ ;;
		*) LANG=C oma generate-manpages --path $TERMUX_PREFIX/share/man/man1/ ;;
		esac
	EOF
}
