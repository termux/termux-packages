TERMUX_PKG_HOMEPAGE="https://podman-desktop.io/"
TERMUX_PKG_DESCRIPTION="Desktop app for managing containers and Kubernetes"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.31.0"
TERMUX_PKG_SRCURL="https://github.com/podman-desktop/podman-desktop/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=41628bf25683048aabde510566b9f59aad03ab180fa5a805d95f20d186c13cf5
TERMUX_PKG_DEPENDS="electron43"
# Podman is not required; these are source-built tools the app can drive.
TERMUX_PKG_RECOMMENDS="docker-cli, docker-compose, kind, kubectl"
TERMUX_PKG_BUILD_IN_SRC=true
# Chromium/Electron don't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/package.json"

	local tool_dir="$TERMUX_PKG_TMPDIR/tools"
	npm install --prefix "$tool_dir" pnpm@12.8.1
	export PATH="$tool_dir/node_modules/.bin:$PATH"

	pnpm install --frozen-lockfile --ignore-scripts

	MODE=production pnpm run build

	# Only resources/ is used; the electron binary here is an empty placeholder
	pnpm exec electron-builder build \
		--linux --"$TERMUX_ELECTRON_ARCH" --dir --publish never \
		--config .electron-builder.config.cjs \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION"
}

termux_step_make_install() {
	local _dist_dir
	_dist_dir=$(find dist -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under dist"
	fi

	local dest="$TERMUX_PREFIX/opt/podman-desktop"
	rm -rf "$dest"
	mkdir -p "$dest"
	cp -r "$_dist_dir/resources" "$dest/resources"

	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/podman-desktop-shim.sh" \
		> "$TERMUX_PREFIX/bin/podman-desktop"
	chmod 0755 "$TERMUX_PREFIX/bin/podman-desktop"

	install -Dm644 buildResources/icon-512x512.png \
		"$TERMUX_PREFIX/share/icons/hicolor/512x512/apps/podman-desktop.png"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/podman-desktop.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=Podman Desktop
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/podman-desktop %U
	Icon=podman-desktop
	Type=Application
	Categories=Development;
	StartupWMClass=Podman Desktop
	MimeType=x-scheme-handler/podman-desktop;
	DESKTOP
}
