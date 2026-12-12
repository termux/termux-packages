TERMUX_PKG_HOMEPAGE=xhttps://www.pgadmin.org"
TERMUX_PKG_DESCRIPTION="Feature-rich administration and development platform for PostgreSQL"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Databases"
TERMUX_PKG_LICENSE="PostgreSQL"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="9.20"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="git+https://github.com/pgadmin-org/pgadmin4"
TERMUX_PKG_GIT_BRANCH="REL-${TERMUX_PKG_VERSION/./_}"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE=newest-tag

TERMUX_PKG_DEPENDS="electron43, libpq, python, python-bcrypt, python-brotli, python-cryptography, python-greenlet, python-msal, python-pillow, python-pip, python-psutil, python-pynacl"
TERMUX_PKG_BUILD_DEPENDS="electron43-headers"
# Needed for the Backup, Restore, Import/Export and PSQL tools.
TERMUX_PKG_RECOMMENDS="postgresql"
# bdist_wheel imports pgadmin/__init__.py, so its imports are needed on the host.
# Both psycopg pins must match, a mismatched pair fails to import.
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="wheel, flask, flask-socketio, flask-babel, flask-login, flask-mail, flask-paranoid, flask-security-too==5.8.*, flask-migrate, python-dateutil, cryptography, jsonformatter, psycopg==3.3.6, psycopg-binary==3.3.6"
# Electron doesn't support i686 on Linux.
TERMUX_PKG_EXCLUDED_ARCHES="i686"

termux_step_make() {
	termux_setup_electron "$TERMUX_PKG_SRCDIR/runtime/package.json"

	cd "$TERMUX_PKG_SRCDIR/web"
	export COREPACK_ENABLE_DOWNLOAD_PROMPT=0
	corepack enable
	corepack prepare yarn@stable --activate
	yarn install --immutable
	yarn run bundle

	local _stage="$TERMUX_PKG_SRCDIR/pip-build/pgadmin4"
	mkdir -p "$_stage"
	cp -a "$TERMUX_PKG_SRCDIR"/web/. "$_stage/"
	rm -rf "$_stage/regression" "$_stage/node_modules" \
		"$_stage"/jest.config.js "$_stage"/babel.* "$_stage"/package.json \
		"$_stage"/.yarn* "$_stage"/yarn* "$_stage"/webpack.* \
		"$_stage"/.editorconfig "$_stage"/.eslint*
	cp "$TERMUX_PKG_SRCDIR/LICENSE" "$_stage/"

	cd "$TERMUX_PKG_SRCDIR/pip-build"
	echo "recursive-include pgadmin4 *" > MANIFEST.in
	python "$TERMUX_PKG_SRCDIR/pkg/pip/setup_pip.py" bdist_wheel

	cd "$TERMUX_PKG_SRCDIR/runtime"
	sed -i "s|@TERMUX_PYTHON_VERSION@|$TERMUX_PYTHON_VERSION|g" src/js/misc.js
	yarn workspaces focus --production

	# Only app.asar is needed from electron-builder.
	npx --yes electron-builder@26.18.1 \
		--linux --"$TERMUX_ELECTRON_ARCH" --dir \
		-c.electronDist="$TERMUX_ELECTRON_DIST" \
		-c.electronVersion="$TERMUX_ELECTRON_VERSION" \
		-c.npmRebuild=false \
		-c.extraMetadata.version="$TERMUX_PKG_VERSION"
}

termux_step_make_install() {
	local _wheel
	_wheel=$(realpath "$TERMUX_PKG_SRCDIR"/pip-build/dist/pgadmin4-*.whl)
	pip install --no-deps --prefix="$TERMUX_PREFIX" "$_wheel"

	local _site_packages="$TERMUX_PREFIX/lib/python$TERMUX_PYTHON_VERSION/site-packages"
	local _dist_info="$_site_packages/pgadmin4-$TERMUX_PKG_VERSION.dist-info"

	# The HTML docs add ~100 MB compressed; only "Online Help" needs them.
	rm -rf "$_site_packages/pgadmin4/docs"
	sed -i '/^pgadmin4\/docs\//d' "$_dist_info/RECORD"

	# psycopg-binary has no Android wheels; pure psycopg uses Termux's libpq.
	sed -i -E 's/^(Requires-Dist: psycopg)\[binary\]/\1/' "$_dist_info/METADATA"

	# bcrypt and cryptography are provided by Termux packages, whose
	# versions are newer than the upstream "==X.Y.*" pins. Relax the pins so
	# pip keeps the installed packages instead of building replacements
	# from source on the device.
	sed -i -E 's/^(Requires-Dist: (bcrypt|cryptography))==[^;[:space:]]*/\1/' \
		"$_dist_info/METADATA"

	# config_distro.py is the upstream hook for packagers.
	cat >> "$_site_packages/pgadmin4/config_distro.py" <<-EOF

	# Termux
	UPGRADE_CHECK_ENABLED = False
	DEFAULT_BINARY_PATHS = {"pg": "$TERMUX_PREFIX/bin"}
	EOF

	local _dist_dir
	_dist_dir=$(find "$TERMUX_PKG_SRCDIR/runtime/dist" -maxdepth 1 -type d -name "*-unpacked")
	if [[ -z "$_dist_dir" || ! -e "$_dist_dir/resources/app.asar" ]]; then
		termux_error_exit "electron-builder output not found under runtime/dist"
	fi

	install -Dm600 "$_dist_dir/resources/app.asar" \
		"$TERMUX_PREFIX/opt/pgadmin4/resources/app.asar"

	sed -e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"$TERMUX_PKG_BUILDER_DIR/pgadmin4-shim.sh" \
		> "$TERMUX_PREFIX/bin/pgadmin4"
	chmod 0755 "$TERMUX_PREFIX/bin/pgadmin4"

	install -Dm600 "$TERMUX_PKG_SRCDIR/runtime/assets/pgAdmin4.png" \
		"$TERMUX_PREFIX/share/pixmaps/pgadmin4.png"

	mkdir -p "$TERMUX_PREFIX/share/applications"
	cat > "$TERMUX_PREFIX/share/applications/pgadmin4.desktop" <<-DESKTOP
	[Desktop Entry]
	Name=pgAdmin 4
	Comment=$TERMUX_PKG_DESCRIPTION
	Exec=$TERMUX_PREFIX/bin/pgadmin4
	Icon=pgadmin4
	Type=Application
	Categories=Development;Database;
	StartupWMClass=pgadmin4
	DESKTOP
}
