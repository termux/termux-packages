TERMUX_PKG_HOMEPAGE="https://tabby.sh"
TERMUX_PKG_DESCRIPTION="A highly configurable terminal emulator, SSH and serial client"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Terminal"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.0.238"
TERMUX_PKG_SRCURL="https://github.com/Eugeny/tabby/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=460dfd3d9fa105478aa89325e6e316fabe606228241165a25e521327e8df9396
TERMUX_PKG_DEPENDS="electron43, fontconfig-utils, libsecret, libx11, procps"
TERMUX_PKG_BUILD_DEPENDS="electron43-headers, pkg-config"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_post_get_source() {
	# The npm "russh" package has no android binary, so its Rust addon is built
	# from source. russh-napi has no tags, so use the oldest commit whose
	# package.json has the russh version that Tabby depends on.
	local _russh_src="$TERMUX_PKG_SRCDIR/russh-napi-src"
	local _russh_version _commit _russh_commit=""
	_russh_version="$(jq -r '.dependencies.russh' "$TERMUX_PKG_SRCDIR/app/package.json")"

	rm -rf "$_russh_src"
	git clone --quiet https://github.com/Eugeny/russh-napi.git "$_russh_src"
	for _commit in $(git -C "$_russh_src" log --reverse --format=%H -- package.json); do
		if [[ "$(git -C "$_russh_src" show "$_commit:package.json" | jq -r '.version')" == "$_russh_version+"* ]]; then
			_russh_commit="$_commit"
			break
		fi
	done
	[[ -n "$_russh_commit" ]] ||
		termux_error_exit "No russh-napi commit found for russh $_russh_version"
	git -C "$_russh_src" checkout --quiet "$_russh_commit"

	# The pinned rust toolchain is not available in Termux
	rm -f "$_russh_src/rust-toolchain.toml"
}

termux_step_make() {
	termux_setup_rust
	termux_setup_electron "$TERMUX_PKG_SRCDIR/package.json"

	# Used by Tabby's own build scripts (scripts/vars.mjs)
	export ARCH="$TERMUX_ELECTRON_ARCH"
	export TABBY_VERSION="$TERMUX_PKG_VERSION"
	# Native modules are built once, against the electron headers set by termux_setup_electron
	export TABBY_SKIP_NATIVE_REBUILD=1

	# The build host is Linux, so without this node-pty and keytar would pick
	# their prebuilt glibc binaries instead of compiling for Android.
	export npm_config_build_from_source=true

	# Tabby uses yarn 1 and recent node-gyp, yarn's bundled node-gyp is too old
	local _tools="$TERMUX_PKG_TMPDIR/tools"
	rm -rf "$_tools"
	mkdir -p "$_tools"
	npm install --prefix "$_tools" yarn@1.22.22 node-gyp@13
	export PATH="$_tools/node_modules/.bin:$PATH"
	export npm_config_node_gyp="$_tools/node_modules/node-gyp/bin/node-gyp.js"

	# node-pty from the beta line has no android build, use the same
	# version as code-oss, which is known to build from source in Termux
	local _app_pkg
	_app_pkg="$(jq '.dependencies["node-pty"] = "1.1.0"' app/package.json)"
	echo "$_app_pkg" > app/package.json

	# electron-builder only needs a placeholder binary, see below
	sed -i '/^electronFuses:/,$d' electron-builder.yml

	# Same steps as the "postinstall" script in the root package.json,
	# done by hand so that every native build gets the environment above
	yarn install --ignore-scripts --network-timeout 1000000
	yarn patch-package
	node scripts/install-deps.mjs

	# Drop the prebuilt binaries that are not usable on Android
	rm -rf app/node_modules/node-pty/prebuilds
	find app/node_modules/@serialport/bindings-cpp/prebuilds -mindepth 1 -maxdepth 1 \
		! -name 'android-*' -exec rm -rf {} + 2>/dev/null || true
	rm -f app/node_modules/russh/russh.*.node

	# Build the SSH engine from source
	(
		cd russh-napi-src
		local _cargo_env="${CARGO_TARGET_NAME//-/_}"
		export "CC_${_cargo_env}=$CC"
		export "AR_${_cargo_env}=$AR"
		cargo build --release --locked \
			--target "$CARGO_TARGET_NAME" \
			--jobs "$TERMUX_PKG_MAKE_PROCESSES"
	)
	install -Dm755 \
		"russh-napi-src/target/$CARGO_TARGET_NAME/release/librussh_napi.so" \
		"app/node_modules/russh/russh.android-$NPM_CONFIG_ARCH.node"
	cat > app/node_modules/russh/lib/native.js <<-'EOF'
	module.exports = require(`../russh.android-${process.arch}.node`)
	EOF

	yarn build
	TABBY_SKIP_NATIVE_REBUILD=1 node scripts/prepackage-plugins.mjs

	yarn electron-builder \
		--linux --"$TERMUX_ELECTRON_ARCH" --dir \
		--publish never \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
		-c.extraMetadata.version="$TERMUX_PKG_VERSION" \
		-c.npmRebuild=false
}

termux_step_make_install() {
	local _dist_dir
	_dist_dir=$(find dist -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under dist"
	fi

	local dest="$TERMUX_PREFIX/opt/tabby"
	rm -rf "$dest"
	mkdir -p "$dest"
	cp -r "$_dist_dir/resources" "$dest/resources"

	# Install the launcher shim. See: x11-packages/tabby/tabby-shim.sh
	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/tabby-shim.sh" \
		> "$TERMUX_PREFIX/bin/tabby"
	chmod 0755 "$TERMUX_PREFIX/bin/tabby"

	install -Dm644 build/icons/512x512.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/tabby.png"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/tabby.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Tabby
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/tabby %U
	Icon=tabby
	Type=Application
	Categories=System;TerminalEmulator;Utility;
	StartupWMClass=tabby
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
	#!$TERMUX_PREFIX/bin/sh
	if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
		rm -rf "$TERMUX_PREFIX/opt/tabby"
	fi
	EOF
}
