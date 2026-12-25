TERMUX_PKG_HOMEPAGE="https://opencode.ai"
TERMUX_PKG_DESCRIPTION="The open source AI coding agent"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="AI"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="2.6.4"
TERMUX_PKG_SRCURL="https://github.com/anomalyco/opencode/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=a0bbd1d6f098793f713d7413e2ede9b6ed44099ca724e182f70c007c64a94bf1
TERMUX_PKG_AUTO_UPDATE=true
# Rune (the UI engine) loads these with dlopen() at runtime.
TERMUX_PKG_DEPENDS="fontconfig, freetype, libx11, libxcb, libxkbcommon, opencode (>= ${TERMUX_PKG_VERSION}), vulkan-loader-generic, xdg-utils"
TERMUX_PKG_RECOMMENDS="mesa-vulkan-icd-swrast"
# opencode itself is not built for these, and Rune only supports 64-bit.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_HAS_DEBUG=false
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true

# Ghostty snapshot that crates/terminal pins (build_support.rs). termux_pkg_auto_update rewrites
# these three lines from the new release, so keep them as plain NAME=value assignments.
_GHOSTTY_COMMIT=83fb95624b0439ee660c2679b43b38c8b63769cd
_GHOSTTY_VERSION="1.4.0-main+83fb956"
_GHOSTTY_SHA256=ed57ae9b95581c88f2614e976c1d3f146c02d443a3c26139200eb9de6e645eb4

termux_pkg_auto_update() {
	local latest_version
	latest_version="$(git ls-remote --tags --refs https://github.com/anomalyco/opencode 'v*' |
		grep -oP 'refs/tags/v\K[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1)" || :
	[[ -n "${latest_version}" ]] || termux_error_exit "Unable to get the latest opencode tag"
	[[ "${latest_version}" != "${TERMUX_PKG_VERSION}" ]] || return 0

	# The Ghostty snapshot is pinned inside the terminal crate; follow it.
	local _bs _commit _version _sha
	_bs="$(curl -fsSL "https://raw.githubusercontent.com/anomalyco/opencode/v${latest_version}/packages/desktop/crates/terminal/build_support.rs")" ||
		termux_error_exit "Unable to fetch build_support.rs for v${latest_version}"
	_commit="$(grep -oP 'GHOSTTY_COMMIT: &str = "\K[0-9a-f]{40}' <<<"${_bs}")"
	_version="$(grep -oP 'GHOSTTY_VERSION: &str = "\K[^"]+' <<<"${_bs}")"
	_sha="$(grep -A1 'GHOSTTY_TARBALL_SHA256' <<<"${_bs}" | grep -oP '"\K[0-9a-f]{64}')"
	[[ -n "${_commit}" && -n "${_version}" && -n "${_sha}" ]] ||
		termux_error_exit "Unable to parse the Ghostty pin from build_support.rs"

	sed -i \
		-e "s|^_GHOSTTY_COMMIT=.*|_GHOSTTY_COMMIT=${_commit}|" \
		-e "s|^_GHOSTTY_VERSION=.*|_GHOSTTY_VERSION=\"${_version}\"|" \
		-e "s|^_GHOSTTY_SHA256=.*|_GHOSTTY_SHA256=${_sha}|" \
		"${TERMUX_PKG_BUILDER_DIR}/build.sh"

	termux_pkg_upgrade_version "${latest_version}"
}

termux_step_post_get_source() {
	# The release profile's Rust pin; Termux's toolchain is newer.
	rm -f packages/desktop/rust-toolchain.toml

	termux_download \
		"https://tip.files.ghostty.org/${_GHOSTTY_COMMIT}/libghostty-vt-source.tar.gz" \
		"${TERMUX_PKG_CACHEDIR}/libghostty-vt-source-${_GHOSTTY_COMMIT}.tar.gz" \
		"${_GHOSTTY_SHA256}"
}

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_zig

	# zig's own cache must not live in $HOME on the build server
	export ZIG_GLOBAL_CACHE_DIR="${TERMUX_PKG_TMPDIR}/zig-global-cache"
	mkdir -p "${ZIG_GLOBAL_CACHE_DIR}"

	cd "${TERMUX_PKG_SRCDIR}/packages/desktop"

	# Fetch everything first so the git dependencies (Rune, Psychoscript) are on disk to patch.
	cargo fetch --locked --target "${CARGO_TARGET_NAME}"

	local _rune
	_rune=$(find "${CARGO_HOME:-$HOME/.cargo}/git/checkouts" -maxdepth 2 -mindepth 2 -path '*/rune-*/*' -type d)
	[[ -n "${_rune}" ]] || termux_error_exit "Rune git checkout not found"
	# Rune checks `target_os = "linux"` for everything X11/Wayland/Vulkan/fontconfig, and
	# `target_os = "android"` for its NativeActivity/JNI host. Termux targets android but runs X11, so
	# swapping the two strings makes an android build see exactly what a linux build sees:
	# `linux` code is enabled, the JNI host is compiled out, and `not(...)`/`any(...)` stay correct.
	local _d
	for _d in ${_rune}; do
		[[ -f "${_d}/Cargo.toml" ]] || continue
		# Small android fixes live in rune-*.vendor.diff; they apply to pristine sources, so before the swap.
		local _p
		for _p in "${TERMUX_PKG_BUILDER_DIR}"/rune-*.vendor.diff; do
			echo "Applying patch: $(basename "${_p}")"
			patch --silent -p1 -d "${_d}" <"${_p}" || termux_error_exit "Failed to apply ${_p}"
		done
		find "${_d}" -type f \( -name '*.rs' -o -name 'Cargo.toml' \) \
			-not -path '*/target/*' -print0 |
			xargs -0 -r sed -E -i \
				-e 's/target_os( ?= ?)"linux"/target_os\1"__TERMUX_SWAP__"/g' \
				-e 's/target_os( ?= ?)"android"/target_os\1"linux"/g' \
				-e 's/target_os( ?= ?)"__TERMUX_SWAP__"/target_os\1"android"/g'
		# Termux ships unversioned sonames (libX11.so, not libX11.so.6): drop the version from
		# every dlopen() name.
		find "${_d}" -type f -name '*.rs' -print0 | xargs -0 -r sed -E -i \
			's/"(lib[A-Za-z0-9_+-]+)\.so(\.[0-9]+)+"/"\1.so"/g'
	done

	# The workspace itself (apps/, crates/, features/), plus its two build-script checks.
	find apps crates features -type f \( -name '*.rs' -o -name 'Cargo.toml' \) \
		-not -path '*/target/*' -print0 |
		xargs -0 -r sed -E -i \
			-e 's/target_os( ?= ?)"linux"/target_os\1"__TERMUX_SWAP__"/g' \
			-e 's/target_os( ?= ?)"android"/target_os\1"linux"/g' \
			-e 's/target_os( ?= ?)"__TERMUX_SWAP__"/target_os\1"android"/g'
	sed -i 's/os == "linux"/os == "android"/' crates/opencode-i18n/build.rs
}

termux_step_make() {
	cd "${TERMUX_PKG_SRCDIR}/packages/desktop"

	# libghostty-vt: build the pinned snapshot ourselves, the way crates/terminal/build.rs does.
	export ANDROID_NDK_HOME="${NDK}"
	local _gsrc="${TERMUX_PKG_TMPDIR}/ghostty-src" _gprefix="${TERMUX_PKG_TMPDIR}/ghostty-prefix"
	rm -rf "${_gsrc}" "${_gprefix}"
	mkdir -p "${_gsrc}" "${_gprefix}"
	tar -xf "${TERMUX_PKG_CACHEDIR}/libghostty-vt-source-${_GHOSTTY_COMMIT}.tar.gz" \
		-C "${_gsrc}" --strip-components=1

	local _zig_target="${TERMUX_HOST_PLATFORM}.${TERMUX_PKG_API_LEVEL}"
	(
		cd "${_gsrc}"
		unset CFLAGS CXXFLAGS CPPFLAGS LDFLAGS
		zig build \
			--prefix "${_gprefix}" \
			-Demit-lib-vt=true \
			-Doptimize=ReleaseFast \
			-Dsimd=true \
			-Dtarget="${_zig_target}" \
			-Dcpu=baseline \
			-Dversion-string="${_GHOSTTY_VERSION}" \
			-Dapp-runtime=none \
			-Demit-xcframework=false \
			-Demit-themes=false
	)
	export GHOSTTY_VT_LIB="${_gprefix}/lib/libghostty-vt.a"
	[[ -f "${GHOSTTY_VT_LIB}" ]] || termux_error_exit "zig did not produce ${GHOSTTY_VT_LIB}"

	# Patched libc fallbacks leave a few harmless warnings; do not let lint levels fail them.
	# Termux sets the target-specific variable, which cargo prefers over RUSTFLAGS.
	local env_host="${CARGO_TARGET_NAME//-/_}"
	local target_rustflags="CARGO_TARGET_${env_host@U}_RUSTFLAGS"
	export "${target_rustflags}=${!target_rustflags:-} --cap-lints warn"

	# rustup's android std burns one pthread key per thread_local! and bionic has only 128.
	# The shim serves the executable's own pthread_key_* calls from a single real key.
	${CC} -O2 -fPIC -c "${TERMUX_PKG_BUILDER_DIR}/pthread-key-shim.c" -o "${TERMUX_PKG_TMPDIR}/pthread-key-shim.o"
	export "${target_rustflags}=${!target_rustflags} -C link-arg=${TERMUX_PKG_TMPDIR}/pthread-key-shim.o"
	local _fn
	for _fn in pthread_key_create pthread_key_delete pthread_getspecific pthread_setspecific; do
		export "${target_rustflags}=${!target_rustflags} -C link-arg=-Wl,--wrap=${_fn}"
	done

	export OPENCODE_RUNE_VERSION="${TERMUX_PKG_VERSION}"
	export OPENCODE_RUNE_BUILD_CHANNEL="stable"

	# `release` is fat LTO with one codegen unit (~10 GB RAM); `release-thin` is the upstream
	# profile for memory-constrained builders.
	cargo build \
		--locked \
		--jobs "${TERMUX_PKG_MAKE_PROCESSES}" \
		--target "${CARGO_TARGET_NAME}" \
		--profile release-thin \
		--package opencode-desktop \
		--bin opencode-desktop
}

termux_step_make_install() {
	cd "${TERMUX_PKG_SRCDIR}/packages/desktop"

	install -Dm755 "target/${CARGO_TARGET_NAME}/release-thin/opencode-desktop" \
		"${TERMUX_PREFIX}/bin/opencode-desktop"

	local _icons="apps/desktop/assets/icon-prod/linux" _s
	for _s in 16 22 24 32 48 64 128 256; do
		[[ -f "${_icons}/${_s}.png" ]] || continue
		install -Dm644 "${_icons}/${_s}.png" \
			"${TERMUX_PREFIX}/share/icons/hicolor/${_s}x${_s}/apps/opencode-desktop.png"
	done

	install -Dm644 /dev/stdin "${TERMUX_PREFIX}/share/applications/opencode-desktop.desktop" <<-DESKTOP
		[Desktop Entry]
		Type=Application
		Name=OpenCode
		Comment=${TERMUX_PKG_DESCRIPTION}
		Exec=opencode-desktop %u
		Icon=opencode-desktop
		Terminal=false
		Categories=Development;
		StartupWMClass=opencode-desktop
	DESKTOP
}
