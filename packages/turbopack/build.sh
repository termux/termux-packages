TERMUX_PKG_HOMEPAGE=https://nextjs.org/
TERMUX_PKG_DESCRIPTION="Rust-based incremental compilation engine and bundler for Next.js"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_VERSION="16.5.1"
TERMUX_PKG_SRCURL="https://github.com/vercel/next.js/archive/refs/tags/v${TERMUX_PKG_VERSION//\~/-}.tar.gz"
TERMUX_PKG_SHA256=3226cbe04376901d2e128d9841afa9e89a7244c4d289ebc932b2ac6916a40831
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_DEPENDS="ca-certificates"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE=latest-release-tag

termux_step_pre_configure() {
	export ANDROID_NDK_LATEST_HOME="${TERMUX_STANDALONE_TOOLCHAIN}"
}

termux_step_make() {
	export RUSTC_BOOTSTRAP=1
	termux_setup_rust
	termux_setup_nodejs
	export RUSTFLAGS="--cfg tokio_unstable"
	local ENV_PREFIX=$(echo "$CARGO_TARGET_NAME" | tr '[:lower:]-' '[:upper:]_')
	if [ "$TERMUX_ARCH" == "aarch64" ]; then
		export RUSTFLAGS+=" -Zshare-generics=y -Csymbol-mangling-version=v0"
	else
		export "CARGO_TARGET_${ENV_PREFIX}_LINKER"="$CC"
		export "CC_${CARGO_TARGET_NAME//-/_}"="$CC"
	fi

	cargo vendor
	find ./vendor \
		-mindepth 1 -maxdepth 1 -type d \
		! -wholename ./vendor/stacker \
		-exec rm -rf '{}' \;
	patch -p1 -d vendor/stacker < "$TERMUX_PKG_BUILDER_DIR/stacker-android-stack-limit.diff"
	sed -i '/^\[patch\.crates-io\]/a stacker = { path = "./vendor/stacker" }' Cargo.toml

	local NAPI_DIR="$TERMUX_PKG_TMPDIR/napi"
	mkdir -p "$NAPI_DIR"
	npm install --prefix "$NAPI_DIR" "@napi-rs/cli@3.4.1"
	export PATH="$NAPI_DIR/node_modules/.bin:$PATH"
	cd packages/next-swc
	node "$NAPI_DIR/node_modules/@napi-rs/cli/dist/cli.js" build --platform -p next-napi-bindings --manifest-path ../../Cargo.toml --release --features tracing/release_max_level_trace --no-js -o native --target "$CARGO_TARGET_NAME"
}

termux_step_make_install() {
	cd packages/next-swc
	ls -l native
	local NAPI_ARCH
	case "$TERMUX_ARCH" in
	aarch64) NAPI_ARCH="arm64" ;;
	x86_64) NAPI_ARCH="x64" ;;
	esac
	local PACKAGE_NAME="@next/swc-android-${NAPI_ARCH}"
	local INSTALL_DIR="$TERMUX_PREFIX/lib/node_modules/${PACKAGE_NAME}"
	local FALLBACK_PACKAGE_NAME="next/next-swc-fallback/${PACKAGE_NAME}"
	local FALLBACK_INSTALL_DIR="$TERMUX_PREFIX/lib/node_modules/${FALLBACK_PACKAGE_NAME}"
	local BINARY_NAME="next-swc.android-${NAPI_ARCH}.node"
	mkdir -p "$INSTALL_DIR" "$FALLBACK_INSTALL_DIR"
	install -Dm755 "native/${BINARY_NAME}" "$INSTALL_DIR/${BINARY_NAME}"
	ln -sf "$INSTALL_DIR/${BINARY_NAME}" "$FALLBACK_INSTALL_DIR/${BINARY_NAME}"
	cat >"$INSTALL_DIR/package.json" <<-EOF
		{
			"name": "${PACKAGE_NAME}",
			"version": "$TERMUX_PKG_VERSION",
			"os": ["android"],
			"cpu": ["${NAPI_ARCH}"],
			"main": "${BINARY_NAME}"
		}
	EOF
	# this fixes 'Error: turbo.createProject is not supported by the wasm bindings' and 'Failed to load SWC binary for android/arm64' in the 'npm run dev -- --turbo' command
	mkdir -p "$TERMUX_PREFIX/etc/profile.d/"
	cat >"$TERMUX_PREFIX/etc/profile.d/turbopack.sh" <<-EOF
		export NEXT_TEST_WASM_DIR=/dev/null
		export NEXT_TEST_NATIVE_DIR=$TERMUX_PREFIX/lib/node_modules/@next/swc-android-arm64
	EOF
	chmod 0755 "$TERMUX_PREFIX/etc/profile.d/turbopack.sh"
}

termux_step_create_debscripts() {
	cat >./postinst <<-EOF
		#!$TERMUX_PREFIX/bin/sh
		echo "You must explicitly use 'npx create-next-app@v${TERMUX_PKG_VERSION//\~/-}' to avoid the error of Missing field 'isPersistentCachingEnabled'"
	EOF
}
