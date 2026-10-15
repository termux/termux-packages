TERMUX_PKG_HOMEPAGE=https://opencode.ai
TERMUX_PKG_DESCRIPTION="The open source AI coding agent"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2.0.29"
TERMUX_PKG_SRCURL="https://github.com/anomalyco/opencode/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=3d88f662bce9bee4b0af1cf7528f752039dceb4062811c5eae046649ce1dec2d
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="bun, libc++, ripgrep"
TERMUX_PKG_RECOMMENDS="git"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_HAS_DEBUG=false
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

# Downloads a dependency whose version is pinned in opencode's package.json
# and unpacks it into $TERMUX_PKG_SRCDIR/<name>.
__fetch_dep() {
	local name="$1" repo="$2" version="$3"
	local tarball="$TERMUX_PKG_CACHEDIR/$name-$version.tar.gz"
	[[ -n "$version" && "$version" != null ]] ||
		termux_error_exit "Could not determine the version of $name from package.json"
	termux_download "https://github.com/$repo/archive/refs/tags/v$version.tar.gz" "$tarball"
	mkdir -p "$TERMUX_PKG_SRCDIR/$name"
	tar xf "$tarball" -C "$TERMUX_PKG_SRCDIR/$name" --strip-components=1
}

termux_step_post_get_source() {
	__fetch_dep opentui anomalyco/opentui \
		"$(jq -r '.workspaces.catalog["@opentui/core"]' package.json)"
	__fetch_dep opencode-pty anomalyco/opencode-pty \
		"$(jq -r '.dependencies["@opencode-ai/pty"]' packages/cli/package.json)"
	__fetch_dep bun-pty sursaone/bun-pty \
		"$(jq -r '.dependencies["bun-pty"]' packages/core/package.json)"

	rm -f "$TERMUX_PKG_SRCDIR/opencode-pty/rust-toolchain.toml"
}

termux_step_pre_configure() {
	# opentui's build.zig and libc file format target zig <= 0.16; zig 0.17 renamed
	# std.builtin.OptimizeMode fields and libc file keys, so pin the older toolchain.
	TERMUX_ZIG_VERSION=0.16.0

	case "$TERMUX_ARCH" in
		aarch64) _ARCH=arm64; _PTY_LIB=librust_pty_arm64.so ;;
		x86_64) _ARCH=x64; _PTY_LIB=librust_pty.so ;;
		*) termux_error_exit "Unsupported architecture: $TERMUX_ARCH" ;;
	esac
	_INSTALL_DIR="$TERMUX_PREFIX/lib/opencode"
	_ZIG_LIBC_FILE="$TERMUX_PKG_TMPDIR/android-libc.txt"
}

__build_libopentui() {
	termux_setup_zig

	local src="$TERMUX_PKG_SRCDIR/opentui/packages/native"
	local sysroot="$NDK/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
	local crt="$sysroot/usr/lib/$TERMUX_HOST_PLATFORM/$TERMUX_PKG_API_LEVEL"

	[[ -f "$crt/crtbegin_dynamic.o" ]] || termux_error_exit "No NDK crt files in $crt"

	cd "$src"
	sh scripts/prepare-zig-deps.sh

	cat > "$_ZIG_LIBC_FILE" <<-EOF
		include_dir=$sysroot/usr/include
		sys_include_dir=$sysroot/usr/include/$TERMUX_HOST_PLATFORM
		crt_dir=$crt
		msvc_lib_dir=
		kernel32_lib_dir=
		gcc_dir=
	EOF

	# The API level in the target selects emulated TLS (API < 29) and makes
	# zig cc define __ANDROID_MIN_SDK_VERSION__.
	ANDROID_NDK_HOME="$NDK" \
		zig build --libc "$_ZIG_LIBC_FILE" \
		-Dlibrary-target="$TERMUX_HOST_PLATFORM.$TERMUX_PKG_API_LEVEL" \
		-Doptimize=ReleaseSafe

	_LIBOPENTUI="$(find "$src/lib" -name libopentui.so | head -n 1)"
	[[ -n "$_LIBOPENTUI" ]] || termux_error_exit "libopentui.so was not built"
}

__build_rust_natives() {
	termux_setup_zig
	termux_setup_rust

	: "${CARGO_HOME:=$HOME/.cargo}"
	export CARGO_HOME

	local pty="$TERMUX_PKG_SRCDIR/opencode-pty"
	local bun_pty="$TERMUX_PKG_SRCDIR/bun-pty/rust-pty"

	(
		export ANDROID_NDK_HOME="$NDK"
		# opencode-pty builds ghostty-vt with zig; see opencode-pty-android.patch.
		export ZIG_ANDROID_API_LEVEL="$TERMUX_PKG_API_LEVEL"
		export ZIG_LIBC_FILE="$_ZIG_LIBC_FILE"
		cd "$pty"
		cargo build --release --target "$CARGO_TARGET_NAME"
		cd "$bun_pty"
		cargo build --release --target "$CARGO_TARGET_NAME"
	)

	_PTY_BIN="$pty/target/$CARGO_TARGET_NAME/release/opencode-pty"
	_RUST_PTY_LIB="$bun_pty/target/$CARGO_TARGET_NAME/release/librust_pty.so"
	[[ -f "$_PTY_BIN" ]] || termux_error_exit "opencode-pty was not built"
	[[ -f "$_RUST_PTY_LIB" ]] || termux_error_exit "librust_pty.so was not built"
}

# Replaces the glibc/musl binary shipped in node_modules with the Android build.
__swap_native() {
	local pattern="$1" replacement="$2" found
	found="$(find node_modules/.bun -path "$pattern" -type f)"
	[[ "$(printf '%s\n' "$found" | wc -l)" == 1 && -n "$found" ]] ||
		termux_error_exit "Expected exactly one match for $pattern, got: $found"
	cp -f "$replacement" "$found"
}

termux_step_make() {
	__build_libopentui
	__build_rust_natives

	cd "$TERMUX_PKG_SRCDIR"
	termux_setup_bun

	export OPENCODE_VERSION="$TERMUX_PKG_VERSION"
	export OPENCODE_CHANNEL="latest"
	export OPENCODE_INSTALL_DIR="$_INSTALL_DIR"

	bun install \
		--filter '@opencode/cli' --filter '@opencode/app' \
		--os='*' --cpu='*' --ignore-scripts

	__swap_native "*/@opentui/core-linux-${_ARCH}-musl/libopentui.so" "$_LIBOPENTUI"
	__swap_native "*/@opencode-ai/pty-linux-${_ARCH}-musl/bin/opencode-pty" "$_PTY_BIN"
	__swap_native "*/bun-pty/rust-pty/target/release/${_PTY_LIB}" "$_RUST_PTY_LIB"

	local chunk
	chunk="$(grep -rl 'function getCurrentNodeAssetTarget' node_modules/.bun/@opentui+core@*/node_modules/@opentui/core/chunk-bun-*.js)"
	[[ "$(printf '%s\n' "$chunk" | wc -l)" == 1 ]] || termux_error_exit "Unexpected opentui loader chunks: $chunk"
	patch -p1 "$chunk" -i "$TERMUX_PKG_BUILDER_DIR/opentui-loader-android.diff"

	cd packages/cli
	bun run script/build.ts --target="opencode-linux-${_ARCH}-android" --skip-install
}

termux_step_make_install() {
	local out="$TERMUX_PKG_SRCDIR/packages/cli/dist/cli-linux-${_ARCH}-android/lib"
	[[ -f "$out/index.js" ]] || termux_error_exit "Bundle not found in $out"

	rm -rf "$_INSTALL_DIR"
	install -d "$_INSTALL_DIR"
	cp -a "$out/." "$_INSTALL_DIR/"
	find "$_INSTALL_DIR" -type f -name 'opencode-pty*' -exec chmod 0755 {} +
	: > "$_INSTALL_DIR/bunfig.toml"

	# Empty bunfig and --no-env-file keep the project's bunfig/.env out of the CLI.
	cat > "$TERMUX_PREFIX/bin/opencode" <<-SCRIPT
		#!$TERMUX_PREFIX/bin/sh
		export OPENCODE_DISABLE_AUTOUPDATE=1
		exec "$TERMUX_PREFIX/bin/bun" --smol --no-install --no-env-file --no-warnings \\
			--config="$_INSTALL_DIR/bunfig.toml" \\
			--user-agent="opencode/latest/$TERMUX_PKG_VERSION/cli" \\
			"$_INSTALL_DIR/index.js" "\$@"
	SCRIPT
	chmod 0755 "$TERMUX_PREFIX/bin/opencode"
}
