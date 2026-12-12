# shellcheck shell=bash

# Latest stable brave version. brave-core has no releases and also carries
# nightly/beta tags, so ask brave-browser, which only marks stable ones as latest.
__brave_get_latest_version() {
	local TERMUX_PKG_SRCURL="https://github.com/brave/brave-browser/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
	local TERMUX_PKG_UPDATE_TAG_TYPE="latest-release-tag"
	termux_github_api_get_tag
}

# The chromium milestone of brave-core $1 must match chromium-host-tools,
# which is bumped by hand.
__brave_check_chromium_milestone() {
	local version="$1"
	local pinned
	pinned="$(curl -fsSL "https://raw.githubusercontent.com/brave/brave-core/v${version}/package.json" |
		python3 -c "import json,sys; print(json.load(sys.stdin)['config']['projects']['chrome']['tag'])")" ||
		termux_error_exit "Could not read the chromium version of brave-core v${version}"
	if [[ "${pinned%%.*}" != "${_CHROMIUM_VERSION%%.*}" ]]; then
		termux_error_exit "brave ${version} needs chromium ${pinned}, but chromium-host-tools is ${_CHROMIUM_VERSION}. Update chromium-host-tools first."
	fi
}

# Fetch the git dependencies listed in the DEPS of brave-core ($1), which are
# the ones `gclient sync` would check out on linux, to where DEPS places them.
__brave_fetch_git_deps() {
	local brave_dir="$1"
	local dest url commit
	while IFS=' ' read -r dest url commit; do
		echo "Fetching ${dest}@${commit}"
		rm -rf "${brave_dir:?}/${dest}"
		mkdir -p "${brave_dir}/${dest}"
		(
			cd "${brave_dir}/${dest}"
			git init -q
			git fetch -q --depth=1 "${url}" "${commit}"
			git checkout -q FETCH_HEAD
			rm -rf .git
		) || termux_error_exit "Failed to fetch ${url}@${commit}"
	done < <(python3 -W ignore - "${brave_dir}/DEPS" <<'PY'
import sys

ns = {}
exec(open(sys.argv[1]).read(), ns)


class Vars(dict):
    def __missing__(self, key):
        return False


v = Vars(ns.get('vars', {}))
v.update(host_os='linux', host_cpu='x64', checkout_linux=True)
for dest, dep in ns['deps'].items():
    if isinstance(dep, str):
        dep = {'url': dep}
    if dep.get('dep_type', 'git') != 'git' or 'url' not in dep:
        continue
    if 'condition' in dep and not eval(dep['condition'], {'__builtins__': {}}, v):
        continue
    url, _, commit = dep['url'].rpartition('@')
    print(dest, url, commit)
PY
	)
}

# Print "<url> <sha256>" of the linux-x64 archive of the entry $2 in
# the EXTRA_DEPS file $1 of brave-core.
__brave_extra_dep() {
	python3 -W ignore - "$1" "$2" <<'PY' || termux_error_exit "Could not read $2 from EXTRA_DEPS"
import sys

ns = {}
exec(open(sys.argv[1]).read(), ns)
dep = ns['extra_deps'][sys.argv[2]]


class Vars(dict):
    def __missing__(self, key):
        return False


v = Vars(host_os='linux', host_cpu='x64')


def ok(item):
    return 'condition' not in item or eval(item['condition'], {'__builtins__': {}}, v)


assert ok(dep)
objs = [o for o in dep['objects'] if ok(o)]
assert len(objs) == 1
print(dep['bucket'].rstrip('/') + '/' + objs[0]['object_name'], objs[0]['sha256sum'])
PY
}

# Copy the files below $1 into $2, keeping the relative layout. README.md is skipped as brave does.
__brave_copy_tree() {
	local from="$1" to="$2"
	[[ -d "${from}" ]] || return 0
	mkdir -p "${to}"
	(cd "${from}" && find . -type f ! -name README.md -exec cp --parents -f -t "${to}" {} +)
}

# Copy the single file $1 to $2, creating the parent directory.
__brave_copy_file() {
	[[ -f "$1" ]] || return 0
	install -Dm644 "$1" "$2"
}

# Port of update() in brave-core's build/commands/lib/branding.js (stable channel).
# brave's own tooling (npm run sync/build) overlays the branded resources, strings and
# BRANDING files from brave/ onto chromium's tree. This package doesn't run that tooling,
# so do the same here. gn needs e.g. chrome/app/theme/brave/BRANDING.
__brave_update_branding() {
	local src="${TERMUX_PKG_SRCDIR}"
	local brave="${TERMUX_PKG_SRCDIR}/brave"
	local branding scale f name

	for branding in brave brave_origin; do
		# Branded theme, strings, icons.
		__brave_copy_tree "${brave}/app/theme/${branding}" "${src}/chrome/app/theme/${branding}"
		for scale in default_100_percent default_200_percent; do
			__brave_copy_tree "${brave}/app/theme/${scale}/${branding}" \
				"${src}/chrome/app/theme/${scale}/${branding}"
		done
		__brave_copy_file "${brave}/app/${branding}_strings.grd" "${src}/chrome/app/${branding}_strings.grd"
		__brave_copy_file "${brave}/components/components_${branding}_strings.grd" \
			"${src}/components/components_${branding}_strings.grd"
		__brave_copy_tree "${brave}/components/vector_icons/${branding}" \
			"${src}/components/vector_icons/${branding}"
		__brave_copy_file "${brave}/chromium_src/chrome/installer/setup/${branding}_behaviors.cc" \
			"${src}/chrome/installer/setup/${branding}_behaviors.cc"
	done
	__brave_copy_file "${brave}/app/settings_brave_strings.grdp" "${src}/chrome/app/settings_brave_strings.grdp"

	# Translations, and brave's versions of chromium's grd/grdp files.
	__brave_copy_tree "${brave}/app/resources" "${src}/chrome/app/resources"
	__brave_copy_tree "${brave}/components/strings" "${src}/components/strings"
	for f in "${brave}"/app/*.grd "${brave}"/app/*.grdp; do
		name="$(basename "${f}")"
		[[ -f "${src}/chrome/app/${name}" ]] && cp -f "${f}" "${src}/chrome/app/${name}"
	done
	for f in "${brave}"/components/*.grd; do
		name="$(basename "${f}")"
		[[ -f "${src}/components/${name}" ]] && cp -f "${f}" "${src}/components/${name}"
	done

	# Files that replace chromium's ones in-place.
	__brave_copy_tree "${brave}/build/chromium/resources" "${src}"

	# Product logos for the about:version page.
	for scale in default_100_percent default_200_percent; do
		local logos="${brave}/app/theme/${scale}/brave"
		local dest="${src}/components/resources/${scale}/chromium"
		__brave_copy_file "${logos}/product_logo_name_48.png" "${dest}/product_logo.png"
		__brave_copy_file "${logos}/product_logo_white.png" "${dest}/product_logo_white.png"
		__brave_copy_file "${logos}/product_logo_16.png" "${dest}/favicon_product.png"
	done

	# Omnibox product icons.
	local omnibox="${brave}/components/omnibox/browser/vector_icons/brave"
	local omnibox_dest="${src}/components/omnibox/browser/vector_icons"
	__brave_copy_file "${omnibox}/product.icon" "${omnibox_dest}/product_old.icon"
	__brave_copy_file "${omnibox}/product.icon" "${omnibox_dest}/chrome_product.icon"
	__brave_copy_file "${omnibox}/product_chrome_refresh.icon" "${omnibox_dest}/product_chrome_refresh_old.icon"

	# WebUI fonts, logo and bookmark icon (the latter two come from @brave/leo in node_modules).
	local leo="${brave}/node_modules/@brave/leo/icons"
	__brave_copy_file "${brave}/ui/webui/resources/css/text_defaults_md.css" \
		"${src}/ui/webui/resources/css/text_defaults_md.css"
	__brave_copy_file "${leo}/brave-icon-release-color.svg" "${src}/ui/webui/resources/images/chrome_logo_dark.svg"
	__brave_copy_file "${leo}/browser-bookmark-normal.svg" "${src}/ui/webui/resources/images/icon_bookmark.svg"

	[[ -f "${src}/chrome/app/theme/brave/BRANDING" ]] ||
		termux_error_exit "Brave branding update failed: chrome/app/theme/brave/BRANDING is missing."
}
