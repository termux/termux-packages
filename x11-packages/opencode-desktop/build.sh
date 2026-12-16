TERMUX_PKG_HOMEPAGE="https://opencode.ai"
TERMUX_PKG_DESCRIPTION="The open source AI coding agent (desktop app)"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="AI"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2.5.1"
TERMUX_PKG_SRCURL="https://github.com/anomalyco/opencode/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=b1caaf0d861e96c3e40bbb1063ed12c80d2042062d89899f53b9e2e2f5cd3aa7
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="electron43, libx11, opencode (>= ${TERMUX_PKG_VERSION}), xdg-utils"
TERMUX_ELECTRON_MAJOR=43
# opencode itself is not built for these.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_HAS_DEBUG=false
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

termux_step_post_get_source() {
	# Termux's electron is never "packaged" and resources live in our opt dir.
	find packages/desktop/src/main -name '*.ts' ! -name '*.test.ts' -exec sed -i \
		-e 's/\bapp\.isPackaged\b/true/g' \
		-e "s|\bprocess\.resourcesPath\b|\"$TERMUX_PREFIX/opt/opencode-desktop/resources\"|g" {} +

	if grep -rEq 'app\.isPackaged|process\.resourcesPath' \
		--include='*.ts' --exclude='*.test.ts' packages/desktop/src/main; then
		termux_error_exit "Unpatched isPackaged/resourcesPath usage left in desktop main"
	fi
}

termux_step_make() {
	termux_setup_bun
	termux_setup_electron

	export OPENCODE_VERSION="$TERMUX_PKG_VERSION"
	export OPENCODE_CHANNEL="latest"
	export OPENCODE_TARGET="linux-${TERMUX_ELECTRON_ARCH}"

	bun install --filter '@opencode/desktop' \
		--os='*' --cpu='*' --libc='*' --ignore-scripts

	# Termux ships xdg-open as xdg-utils-xdg-open.
	patch -p1 -i "$TERMUX_PKG_BUILDER_DIR/electron-log-xdg-open.diff" \
		"$(find node_modules/.bun -type f \
			-path '*/electron-log@*/node_modules/electron-log/src/node/NodeExternalApi.js')"

	cd "$TERMUX_PKG_SRCDIR/packages/desktop"

	# Same as script/build.ts, minus the bundled CLI (we use the opencode package).
	bun ./script/copy-icons.ts prod
	bunx electron-vite build
	# Sourcemaps are over a third of the asar.
	find out -name '*.map' -delete

	# The placeholder electron binary and the CLI wrapper can't pass these hooks.
	cat > electron-builder.override.config.ts <<-'CONFIG'
		import config from "./electron-builder.config"
		delete config.afterPack
		delete config.electronFuses
		export default config
	CONFIG

	bunx electron-builder --linux --"$TERMUX_ELECTRON_ARCH" --dir --publish never \
		--config electron-builder.override.config.ts \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
		-c.npmRebuild=false
}

termux_step_make_install() {
	local desktop="$TERMUX_PKG_SRCDIR/packages/desktop"
	local dest="$TERMUX_PREFIX/opt/opencode-desktop"
	local unpacked
	unpacked="$(find "$desktop/dist" -maxdepth 1 -type d -name '*-unpacked' | head -n 1)"
	[[ -f "$unpacked/resources/app.asar" ]] ||
		termux_error_exit "electron-builder output not found under $desktop/dist"

	rm -rf "$dest"
	install -d "$dest/resources" "$dest/bin"
	# Skip app.asar.unpacked: only glibc natives for Windows-only code paths.
	cp "$unpacked/resources/app.asar" "$dest/resources/"
	cp -r "$desktop/resources/icons" "$dest/resources/icons"

	# The desktop runs this as its bundled CLI; it hands off to the opencode package.
	sed "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" "$TERMUX_PKG_BUILDER_DIR/opencode-cli.sh" \
		> "$dest/resources/opencode-cli"
	chmod 0755 "$dest/resources/opencode-cli"
	printf '%s' "$TERMUX_PKG_VERSION" > "$dest/resources/opencode-cli.version"

	ln -sf "$TERMUX_PREFIX/bin/xdg-utils-xdg-open" "$dest/bin/xdg-open"

	sed "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" "$TERMUX_PKG_BUILDER_DIR/opencode-desktop.sh" \
		> "$TERMUX_PREFIX/bin/opencode-desktop"
	chmod 0755 "$TERMUX_PREFIX/bin/opencode-desktop"

	install -Dm644 "$desktop/icons/prod/icon.png" \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/opencode-desktop.png"

	install -d "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/opencode-desktop.desktop" <<-DESKTOP
		[Desktop Entry]
		Name=OpenCode
		Comment=$TERMUX_PKG_DESCRIPTION
		Exec=$TERMUX_PREFIX/bin/opencode-desktop %U
		Icon=opencode-desktop
		Type=Application
		Terminal=false
		Categories=Development;
		StartupWMClass=ai.opencode.desktop
		MimeType=x-scheme-handler/opencode;
	DESKTOP
}

termux_step_create_debscripts() {
	cat <<- EOF > postrm
		#!$TERMUX_PREFIX/bin/sh
		if [ "\$1" = "remove" ] || [ "\$1" = "purge" ]; then
			rm -rf "$TERMUX_PREFIX/opt/opencode-desktop"
		fi
	EOF
}
