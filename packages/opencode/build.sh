TERMUX_PKG_HOMEPAGE="https://opencode.ai"
TERMUX_PKG_DESCRIPTION="The open source AI coding agent"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="AI"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2.6.7"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/anomalyco/opencode/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=0f77d5d2b259c8149bc89bbb5ef4d18cc659f336c64bca553aa8f103f2ef1f1c
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="bun, libc++, ripgrep"
TERMUX_PKG_RECOMMENDS="git"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_HAS_DEBUG=false
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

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
	__fetch_dep bun-pty sursaone/bun-pty \
		"$(jq -r '.dependencies["bun-pty"]' packages/core/package.json)"

	rm -f "$TERMUX_PKG_SRCDIR/packages/process-daemon/rust-toolchain.toml"
	rm -f "$TERMUX_PKG_SRCDIR/packages/desktop/rust-toolchain.toml"
}

termux_step_pre_configure() {
	case "$TERMUX_ARCH" in
		aarch64) _ARCH=arm64; _PTY_LIB=librust_pty_arm64.so ;;
		x86_64) _ARCH=x64; _PTY_LIB=librust_pty.so ;;
		*) termux_error_exit "Unsupported architecture: $TERMUX_ARCH" ;;
	esac
	_INSTALL_DIR="$TERMUX_PREFIX/lib/opencode"
}

__write_libc_file() {
	local file="$1" zig_minor="$2"
	local sysroot="$NDK/toolchains/llvm/prebuilt/linux-x86_64/sysroot"
	local crt="$sysroot/usr/lib/$TERMUX_HOST_PLATFORM/$TERMUX_PKG_API_LEVEL"

	[[ -f "$crt/crtbegin_dynamic.o" ]] || termux_error_exit "No NDK crt files in $crt"

	{
		echo "include_dir=$sysroot/usr/include"
		echo "sys_include_dir=$sysroot/usr/include/$TERMUX_HOST_PLATFORM"
		echo "crt_dir=$crt"
		echo "msvc_lib_dir="
		echo "kernel32_lib_dir="
		if [[ "$zig_minor" == "0.17" ]]; then
			echo "cc_dir=$crt"
			echo "darwin_sdk_dir="
		else
			echo "gcc_dir="
		fi
	} > "$file"
}

__build_libopentui() {
	# opentui 0.9.x requires zig 0.17.1 (see minimum_zig_version in its build.zig.zon).
	TERMUX_ZIG_VERSION=0.17.1 termux_setup_zig

	local src="$TERMUX_PKG_SRCDIR/opentui/packages/native"
	local libc_file="$TERMUX_PKG_TMPDIR/android-libc-zig017.txt"

	__write_libc_file "$libc_file" 0.17

	cd "$src"
	sh scripts/prepare-zig-deps.sh

	# ReleaseFast: ReleaseSafe's active asserts crash stb_image_resize2 (SIGTRAP).
	# Keeps zig 0.17's translate-c from using the host's glibc headers.
	ZIG_LIBC="$libc_file" \
	NIX_CFLAGS_COMPILE=" " \
	ANDROID_NDK_HOME="$NDK" \
		zig build --libc "$libc_file" \
		-Dlibrary-target="$TERMUX_HOST_PLATFORM.$TERMUX_PKG_API_LEVEL" \
		-Doptimize=ReleaseFast

	_LIBOPENTUI="$(find "$src/lib" -name libopentui.so | head -n 1)"
	[[ -n "$_LIBOPENTUI" ]] || termux_error_exit "libopentui.so was not built"
}

__build_rust_natives() {
	# The pinned Ghostty revision that opencode-pty builds needs zig 0.16.
	TERMUX_ZIG_VERSION=0.16.0 termux_setup_zig
	termux_setup_rust

	local libc_file="$TERMUX_PKG_TMPDIR/android-libc-zig016.txt"
	__write_libc_file "$libc_file" 0.16

	: "${CARGO_HOME:=$HOME/.cargo}"
	export CARGO_HOME

	local pty="$TERMUX_PKG_SRCDIR/packages/process-daemon"
	local bun_pty="$TERMUX_PKG_SRCDIR/bun-pty/rust-pty"

	(
		export ANDROID_NDK_HOME="$NDK"
		export ZIG_ANDROID_API_LEVEL="$TERMUX_PKG_API_LEVEL"
		export ZIG_LIBC_FILE="$libc_file"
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

__swap_native() {
	local pattern="$1" replacement="$2" found
	found="$(find node_modules/.bun -path "$pattern" -type f)"
	[[ "$(printf '%s\n' "$found" | wc -l)" == 1 && -n "$found" ]] ||
		termux_error_exit "Expected exactly one match for $pattern, got: $found"
	cp -f "$replacement" "$found"
}

__build_web_ui() {
	local desktop="$TERMUX_PKG_SRCDIR/packages/desktop"
	local tools="$TERMUX_PKG_CACHEDIR/web-ui-tools"
	local pwsh_version=7.7.1
	local pwsh_tarball="$TERMUX_PKG_CACHEDIR/powershell-$pwsh_version-linux-x64.tar.gz"
	local wasm_bindgen_version
	wasm_bindgen_version="$(grep -A1 '^name = "wasm-bindgen"$' "$desktop/Cargo.lock" | sed -n 's/^version = "\(.*\)"$/\1/p')"
	[[ -n "$wasm_bindgen_version" ]] || termux_error_exit "Could not determine the wasm-bindgen version from Cargo.lock"

	termux_download \
		"https://github.com/PowerShell/PowerShell/releases/download/v$pwsh_version/powershell-$pwsh_version-linux-x64.tar.gz" \
		"$pwsh_tarball" \
		a65a8c81e51dbc4d4f492c737b0a0c635444107748bfb470b04819932dde79eb
	rm -rf "$tools/pwsh"
	mkdir -p "$tools/pwsh"
	tar xf "$pwsh_tarball" -C "$tools/pwsh"
	chmod 0755 "$tools/pwsh/pwsh"

	local host_env=(env -i HOME="$HOME"
		PATH="$HOME/.cargo/bin:$tools/bin:$tools/pwsh:$(dirname "$(command -v bun)"):/usr/bin:/bin")
	"${host_env[@]}" rustup target add wasm32-unknown-unknown
	"${host_env[@]}" cargo install wasm-bindgen-cli --version "$wasm_bindgen_version" --locked --root "$tools"

	(
		cd "$desktop"
		"${host_env[@]}" pwsh scripts/web.ps1 -NoServe
	)
	_WEB_DIR="$desktop/target/web"
	[[ -f "$_WEB_DIR/app_bg.wasm" ]] || termux_error_exit "Web UI was not built"
}

termux_step_make() {
	__build_libopentui
	__build_rust_natives

	cd "$TERMUX_PKG_SRCDIR"
	termux_setup_bun
	__build_web_ui

	export OPENCODE_VERSION="$TERMUX_PKG_VERSION"
	export OPENCODE_CHANNEL="latest"
	export OPENCODE_INSTALL_DIR="$_INSTALL_DIR"

	bun install \
		--filter '@opencode/cli' --filter '@opencode/app' \
		--os='*' --cpu='*' --libc='*' --ignore-scripts

	# Android's Scudo tags heap pointers above 2^53; @ff-labs/fff-bun reads
	# pointer fields with read.ptr() (JS Number), rounding them and crashing the
	# next FFI call. Backport the BigInt pointer fix (upstream fff#1052) and
	# resolve the packaged Android native library from the bundle directory.
	local fff_pkg
	fff_pkg="$(find node_modules/.bun -path '*/node_modules/@ff-labs/fff-bun' -type d)"
	[[ "$(printf '%s\n' "$fff_pkg" | wc -l)" == 1 && -n "$fff_pkg" ]] ||
		termux_error_exit "Expected exactly one @ff-labs/fff-bun package dir, got: $fff_pkg"
	patch -p1 -d "$fff_pkg" -i "$TERMUX_PKG_BUILDER_DIR/android-fff-pointers.diff"

	__swap_native "*/@opentui/core-linux-${_ARCH}-musl/libopentui.so" "$_LIBOPENTUI"
	__swap_native "*/@opencode/pty-linux-${_ARCH}-musl/bin/opencode-pty" "$_PTY_BIN"
	__swap_native "*/bun-pty/rust-pty/target/release/${_PTY_LIB}" "$_RUST_PTY_LIB"

	local chunk
	chunk="$(grep -rl 'function getCurrentNodeAssetTarget' node_modules/.bun/@opentui+core@*/node_modules/@opentui/core/chunk-bun-*.js)"
	[[ "$(printf '%s\n' "$chunk" | wc -l)" == 1 ]] || termux_error_exit "Unexpected opentui loader chunks: $chunk"
	patch -p1 "$chunk" -i "$TERMUX_PKG_BUILDER_DIR/opentui-loader-android.diff"
	patch -p1 "$chunk" -i "$TERMUX_PKG_BUILDER_DIR/opentui-android-tagged-pointers.diff"

	cd packages/cli
	OPENCODE_TARGET="linux-${_ARCH}-android" \
	OPENCODE_WEB_DIR="$_WEB_DIR" \
		bun run script/build.ts --skip-install --skip-ripgrep
}

termux_step_make_install() {
	local out="$TERMUX_PKG_SRCDIR/packages/cli/dist/cli-linux-${_ARCH}-android/lib"
	[[ -f "$out/index.js" ]] || termux_error_exit "Bundle not found in $out"

	# @ff-labs/fff-bun resolves the Android native library through the package
	# lookup from its bundle directory, so ship it alongside the bundle.
	local fff_android
	fff_android="$(find "$TERMUX_PKG_SRCDIR/node_modules/.bun" -path '*/node_modules/@ff-labs/fff-bin-android-arm64' -type d)"
	[[ "$(printf '%s\n' "$fff_android" | wc -l)" == 1 && -n "$fff_android" ]] ||
		termux_error_exit "Expected exactly one @ff-labs/fff-bin-android-arm64 dir, got: $fff_android"

	rm -rf "$_INSTALL_DIR"
	install -d "$_INSTALL_DIR/node_modules/@ff-labs"
	cp -a "$out/." "$_INSTALL_DIR/"
	cp -a "$fff_android" "$_INSTALL_DIR/node_modules/@ff-labs/"
	find "$_INSTALL_DIR" -type f -name 'opencode-pty*' -exec chmod 0755 {} +
	: > "$_INSTALL_DIR/bunfig.toml"

	# Empty bunfig and --no-env-file keep the project's bunfig/.env out of the CLI.
	cat > "$TERMUX_PREFIX/bin/opencode" <<-SCRIPT
		#!$TERMUX_PREFIX/bin/sh
		export OPENCODE_DISABLE_AUTOUPDATE=1
		export OPENCODE_PTY_SOCKET_DIR="\${OPENCODE_PTY_SOCKET_DIR:-\${TMPDIR:-$TERMUX_PREFIX/tmp}}"
		exec "$TERMUX_PREFIX/bin/bun" --smol --no-install --no-env-file --no-warnings \\
			--config="$_INSTALL_DIR/bunfig.toml" \\
			--user-agent="opencode/latest/$TERMUX_PKG_VERSION/cli" \\
			"$_INSTALL_DIR/index.js" "\$@"
	SCRIPT
	chmod 0755 "$TERMUX_PREFIX/bin/opencode"
}
