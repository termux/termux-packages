TERMUX_PKG_HOMEPAGE="https://flutter.dev/"
TERMUX_PKG_DESCRIPTION="Google's UI toolkit for building apps for mobile and web from a single codebase"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Development"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="3.50.4"
TERMUX_PKG_SRCURL="git+https://github.com/flutter/flutter"
TERMUX_PKG_GIT_BRANCH="${TERMUX_PKG_VERSION}"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="bash, curl, fontconfig, git, gtk3, libepoxy, libwayland, opengl, swiftshader, unzip, which, zip"
TERMUX_PKG_BUILD_DEPENDS="freetype, libglvnd-dev, xorgproto"
TERMUX_PKG_RECOMMENDS="aapt2, clang, cmake, gradle, ninja, openjdk-21, pkg-config, xorgproto"
TERMUX_PKG_SUGGESTS="chromium"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_ON_DEVICE_BUILD_NOT_SUPPORTED=true
TERMUX_PKG_NO_STATICSPLIT=true

# Follow the stable channel only, git tags also include pre-releases.
termux_pkg_auto_update() {
	local latest
	latest="$(curl --fail --location --silent --show-error \
		https://storage.googleapis.com/flutter_infra_release/releases/releases_linux.json |
		jq --raw-output '.current_release.stable as $h | first(.releases[] | select(.hash == $h and .channel == "stable")).version')"
	[[ "${latest}" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || termux_error_exit "Failed to get latest flutter version."

	termux_pkg_upgrade_version "${latest}"
}

termux_step_get_source() {
	rm -rf "${TERMUX_PKG_SRCDIR}"
	git clone --depth 1 --branch "${TERMUX_PKG_GIT_BRANCH}" \
		"${TERMUX_PKG_SRCURL#git+}" "${TERMUX_PKG_SRCDIR}"

	git clone --depth 1 https://chromium.googlesource.com/chromium/tools/depot_tools.git \
		"${TERMUX_PKG_TMPDIR}/depot_tools"
	export PATH="${TERMUX_PKG_TMPDIR}/depot_tools:${PATH}"

	cd "${TERMUX_PKG_SRCDIR}"
	cat <<-EOL > .gclient
	solutions = [{
	  "managed": False,
	  "name": ".",
	  "url": "${TERMUX_PKG_SRCURL#git+}",
	  "deps_file": "DEPS",
	  "safesync_url": "",
	  "custom_deps": {
	    "engine/src/fuchsia/sdk/linux": None,
	    "engine/src/flutter/third_party/java/openjdk": None,
	  },
	  "custom_vars": {
	    "setup_githooks": False,
	    "download_emsdk": False,
	    "download_linux_deps": False,
	    "download_android_deps": False,
	    "download_windows_deps": False,
	    "download_fuchsia_deps": False,
	    "download_fuchsia_sdk": False,
	  },
	}]
	EOL

	local -i attempt
	for attempt in 1 2 3 4 5; do
		gclient sync -DR --no-history --jobs 4 && break
		((attempt < 5)) || termux_error_exit "gclient sync failed."
		sleep $((attempt * 30))
	done
}

# Args: output directory name, then extra flags for flutter's gn wrapper.
_flutter_gn() {
	local out_name="$1"
	shift
	vpython3 engine/src/flutter/tools/gn "$@" \
		--target-dir "${out_name}" \
		--target-toolchain "${TERMUX_STANDALONE_TOOLCHAIN}" \
		--no-goma --no-rbe --no-lto --no-backtrace --clang \
		--no-enable-unittests --no-build-embedder-examples \
		--no-build-glfw-shell --no-prebuilt-dart-sdk \
		--gn-args "is_termux=true" \
		--gn-args "termux_api_level=${TERMUX_PKG_API_LEVEL}" \
		--gn-args "custom_sysroot=\"$(dirname "${TERMUX_PREFIX}")\"" \
		--gn-args "use_default_linux_sysroot=false" \
		--gn-args "symbol_level=0" \
		--gn-args "dart_platform_sdk=false" \
		--gn-args "dart_include_wasm_opt=false" \
		--gn-args "dart_support_perfetto=false" \
		--gn-args "skia_use_perfetto=false"
}

_setup_arch() {
	case "${TERMUX_ARCH}" in
		aarch64) _ARCH=arm64 ;;
		x86_64) _ARCH=x64 ;;
		*) termux_error_exit "Unsupported arch '${TERMUX_ARCH}'" ;;
	esac
}

termux_step_make() {
	_setup_arch
	termux_setup_ninja
	export PATH="${TERMUX_PKG_TMPDIR}/depot_tools:${PATH}"
	export DEPOT_TOOLS_UPDATE=0
	unset CC CXX LD AR AS CPP CFLAGS CXXFLAGS CPPFLAGS LDFLAGS

	# Host tools which run on the device.
	local host_out="linux_debug_${_ARCH}"
	_flutter_gn "${host_out}" --linux --linux-cpu "${_ARCH}" --runtime-mode debug \
		--enable-fontconfig
	ninja -C "engine/src/out/${host_out}" -j "${TERMUX_PKG_MAKE_PROCESSES}" \
		flutter/shell/testing:flutter_tester \
		flutter/shell/platform/linux:flutter_linux_gtk \
		flutter/shell/platform/linux:publish_headers_linux \
		flutter/impeller/compiler:impellerc \
		flutter/impeller/tessellator:tessellator_shared \
		flutter/tools/path_ops:path_ops \
		flutter/tools/font_subset:font_subset \
		flutter/build/dart:dart_sdk \
		flutter/flutter_frontend_server:frontend_server \
		flutter/third_party/dart/runtime/bin:gen_snapshot \
		flutter/lib/snapshot:generate_snapshot_bins \
		flutter/lib/snapshot:strong_platform \
		flutter/sky:sky

	# Linux desktop embedder and AOT compiler for profile and release apps.
	local mode cpu out
	for mode in release profile; do
		out="linux_${mode}_${_ARCH}"
		_flutter_gn "${out}" --linux --linux-cpu "${_ARCH}" --runtime-mode "${mode}" \
			--enable-fontconfig
		ninja -C "engine/src/out/${out}" -j "${TERMUX_PKG_MAKE_PROCESSES}" \
			flutter/shell/platform/linux:flutter_linux_gtk \
			flutter/shell/platform/linux:publish_headers_linux \
			flutter/third_party/dart/runtime/bin:gen_snapshot
	done

	# Android AOT compilers: one per APK ABI and runtime mode.
	for mode in release profile; do
		for cpu in arm arm64 x64; do
			out="android_${mode}_${cpu}"
			_flutter_gn "${out}" --android --android-cpu "${cpu}" --runtime-mode "${mode}" \
				--gn-args "termux_snapshot_cpu=\"${_ARCH}\""
			ninja -C "engine/src/out/${out}" -j "${TERMUX_PKG_MAKE_PROCESSES}" device_gen_snapshot
		done
	done
	ninja -C engine/src/out/android_release_arm64 -j "${TERMUX_PKG_MAKE_PROCESSES}" \
		flutter/lib/snapshot:strong_platform
}

termux_step_make_install() {
	_setup_arch
	local flutter_home="${TERMUX_PREFIX}/opt/flutter"
	local out="${TERMUX_PKG_SRCDIR}/engine/src/out/linux_debug_${_ARCH}"

	rm -rf "${flutter_home}"
	mkdir -p "${flutter_home}"
	tar -C "${TERMUX_PKG_SRCDIR}" -cf - \
		--exclude=./engine --exclude=./dev --exclude=./docs --exclude=./examples \
		--exclude='./.gclient*' --exclude=./bin/cache . |
		tar -C "${flutter_home}" -xf -

	local cache="${flutter_home}/bin/cache"
	local engine="${cache}/artifacts/engine"
	local host="${engine}/linux-${_ARCH}"
	mkdir -p "${host}" "${cache}/pkg" "${engine}/common"

	# The build hard links identical .dill files, which packages must not contain.
	cp -a --no-preserve=links "${out}/dart-sdk" "${cache}/dart-sdk"
	cp -a "${out}/gen/dart-pkg/sky_engine" "${cache}/pkg/sky_engine"
	cp -a "${TERMUX_PKG_SRCDIR}/engine/src/flutter/lib/gpu" "${cache}/pkg/flutter_gpu"

	local file
	for file in flutter_tester impellerc font-subset gen_snapshot libtessellator.so libpath_ops.so \
		libflutter_linux_gtk.so \
		gen/frontend_server_aot.dart.snapshot \
		gen/flutter/lib/snapshot/isolate_snapshot.bin \
		gen/flutter/lib/snapshot/vm_isolate_snapshot.bin; do
		cp "${out}/${file}" "${host}/"
	done
	cp "${TERMUX_PKG_SRCDIR}/engine/src/flutter/third_party/icu/flutter/icudtl.dat" "${host}/"
	cp -a "${TERMUX_PKG_SRCDIR}/engine/src/flutter/impeller/compiler/shader_lib" "${host}/"

	cp -a "${out}/flutter_linux" "${host}/"
	local mode cpu desktop
	for mode in release profile; do
		desktop="${TERMUX_PKG_SRCDIR}/engine/src/out/linux_${mode}_${_ARCH}"
		mkdir -p "${host}-${mode}"
		cp "${desktop}/libflutter_linux_gtk.so" "${desktop}/gen_snapshot" "${host}-${mode}/"
		cp -a "${desktop}/flutter_linux" "${host}-${mode}/"
	done

	cp -a "${out}/flutter_patched_sdk" "${engine}/common/flutter_patched_sdk"
	cp -a "${TERMUX_PKG_SRCDIR}/engine/src/out/android_release_arm64/flutter_patched_sdk" \
		"${engine}/common/flutter_patched_sdk_product"

	for mode in release profile; do
		for cpu in arm arm64 x64; do
			install -Dm700 "${TERMUX_PKG_SRCDIR}/engine/src/out/android_${mode}_${cpu}/device_gen_snapshot" \
				"${engine}/android-${cpu}-${mode}/linux-${_ARCH}/gen_snapshot"
		done
	done

	# Flutter expects the stable channel branch and the .git form of the upstream URL.
	cd "${flutter_home}"
	git checkout --quiet -B stable
	git remote set-url origin https://github.com/flutter/flutter.git
	git config remote.origin.fetch "+refs/heads/stable:refs/remotes/origin/stable"
	git update-ref refs/remotes/origin/stable HEAD
	git branch --set-upstream-to=origin/stable stable

	# Prebuilt Dart of the same revision, runs on the builder only.
	local host_dart="${TERMUX_PKG_SRCDIR}/engine/src/flutter/prebuilts/linux-x64/dart-sdk/bin/dart"

	# Resolve pub packages in the install dir so package_config.json paths are valid on device.
	cd "${flutter_home}/packages/flutter_tools"
	export PUB_CACHE="${flutter_home}/.pub-cache"
	"${host_dart}" pub upgrade --suppress-analytics --no-precompile
	"${host_dart}" compile kernel \
		--packages=.dart_tool/package_config.json \
		--output="${cache}/flutter_tools.snapshot" \
		bin/flutter_tools.dart

	# Stamps stop the tool from rebuilding itself or downloading artifacts.
	cd "${flutter_home}"
	echo "$(git rev-parse HEAD):" > "${cache}/flutter_tools.stamp"
	touch packages/flutter_tools/pubspec.lock
	local stamp
	for stamp in engine-dart-sdk flutter_sdk font-subset linux-sdk android-sdk; do
		cp bin/internal/engine.version "${cache}/${stamp}.stamp"
	done

	mkdir -p "${TERMUX_PREFIX}/bin"
	ln -sfr "${flutter_home}/bin/flutter" "${TERMUX_PREFIX}/bin/flutter"
}

termux_step_create_debscripts() {
	# Remove the runtime state (cache, downloaded artifacts) created after install.
	cat <<-EOF > postrm
	#!${TERMUX_PREFIX}/bin/sh
	case "\$1" in
	remove|purge) rm -rf "${TERMUX_PREFIX}/opt/flutter" ;;
	esac
	EOF

	cat <<-EOF > postinst
	#!${TERMUX_PREFIX}/bin/sh
	echo "Flutter SDK root: ${TERMUX_PREFIX}/opt/flutter"
	echo "To use the bundled dart command, add this to your shell profile:"
	echo '  export PATH="\$PATH:${TERMUX_PREFIX}/opt/flutter/bin"'
	echo "For APK builds you also need an Android SDK, and in gradle.properties:"
	echo "  android.aapt2FromMavenOverride=${TERMUX_PREFIX}/bin/aapt2"
	echo "For Linux desktop apps, start Termux:X11, set DISPLAY, then: flutter run -d linux"
	echo "For web development, also install chromium from x11-repo."
	EOF
	chmod 0755 postrm postinst
}
