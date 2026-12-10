TERMUX_PKG_HOMEPAGE=https://rolldown.rs/
TERMUX_PKG_DESCRIPTION="Fast JavaScript/TypeScript bundler in Rust with Rollup-compatible API"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.5.0"
TERMUX_PKG_SRCURL="https://github.com/rolldown/rolldown/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=27d89cb6b84f87c3b7d1f6d265adef1a16aa2f252ad06f7dd3d7299e00c86192
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="nodejs | nodejs-lts, yuku"

termux_step_pre_configure() {
	termux_setup_rust
	termux_setup_nodejs
	termux_setup_cmake

	# Bypasses CMake NDK auto-detection for Rust's cmake crate during cross-compilation
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "false" ]]; then
		export TARGET_CMAKE_TOOLCHAIN_FILE="${TERMUX_PKG_BUILDDIR}/android.toolchain.cmake"
		echo 'set(MI_PROFILE OFF CACHE STRING "")' > "${TARGET_CMAKE_TOOLCHAIN_FILE}"
	fi

	# Fix runtime dlopen error: cannot locate symbol "__atomic_load" on 32-bit architectures
	if [[ "$TERMUX_ARCH" == "arm" || "$TERMUX_ARCH" == "i686" ]]; then
		local -u env_host="${CARGO_TARGET_NAME//-/_}"
		export CARGO_TARGET_${env_host}_RUSTFLAGS+=" -C link-arg=$(${CC} -print-libgcc-file-name)"
	fi
}

termux_step_make() {
	# Install project dependencies
	npx --yes pnpm install --no-frozen-lockfile --ignore-scripts

	# Build native binding via Cargo
	cargo build --jobs "$TERMUX_PKG_MAKE_PROCESSES" --target "$CARGO_TARGET_NAME" --release -p rolldown_binding

	# Determine target architectures
	local NAPI_ARCH=""
	case "$TERMUX_ARCH" in
	aarch64) NAPI_ARCH="arm64" ;;
	arm) NAPI_ARCH="arm-eabi" ;;
	i686) NAPI_ARCH="ia32" ;;
	x86_64) NAPI_ARCH="x64" ;;
	esac

	# Copy native binding to src directory before JS build
	mkdir -p packages/rolldown/src packages/rolldown/dist packages/rolldown/dist/shared
	cp "target/$CARGO_TARGET_NAME/release/librolldown_binding.so" "packages/rolldown/src/rolldown-binding.android-$NAPI_ARCH.node"
	cp "target/$CARGO_TARGET_NAME/release/librolldown_binding.so" "packages/rolldown/dist/rolldown-binding.android-$NAPI_ARCH.node"
	cp "target/$CARGO_TARGET_NAME/release/librolldown_binding.so" "packages/rolldown/dist/shared/rolldown-binding.android-$NAPI_ARCH.node"

	# Install host native binding so the JS build runner can execute on the build host
	npx --yes pnpm add -w --ignore-scripts @rolldown/binding-linux-x64-gnu@"${TERMUX_PKG_VERSION}"

	# Stub defineConfig in vite.config.ts to avoid loading vite-plus
	sed -i "s/import { defineConfig } from 'vite-plus';/export const defineConfig = (config) => config;/g" vite.config.ts

	# Build JS glue
	npx --yes pnpm --filter rolldown run build-js-glue

	# Deploy package for self-contained installation (production only)
	echo "force-legacy-deploy=true" >>.npmrc
	npx --yes pnpm --filter=./packages/rolldown deploy --legacy --ignore-scripts packages/rolldown-deploy

	# Copy native binding to deployed dist since files pattern in package.json excludes *.node
	mkdir -p packages/rolldown-deploy/dist packages/rolldown-deploy/dist/shared
	cp "target/$CARGO_TARGET_NAME/release/librolldown_binding.so" "packages/rolldown-deploy/dist/rolldown-binding.android-$NAPI_ARCH.node"
	cp "target/$CARGO_TARGET_NAME/release/librolldown_binding.so" "packages/rolldown-deploy/dist/shared/rolldown-binding.android-$NAPI_ARCH.node"

	# Replace deployed yuku dependencies with symlinks to the system prefix
	rm -rf packages/rolldown-deploy/node_modules/yuku-codegen packages/rolldown-deploy/node_modules/yuku-parser
	rm -rf packages/rolldown-deploy/node_modules/.pnpm/yuku-* packages/rolldown-deploy/node_modules/.pnpm/@yuku-toolchain+*
	ln -sf "$TERMUX_PREFIX/lib/node_modules/yuku-codegen" packages/rolldown-deploy/node_modules/yuku-codegen
	ln -sf "$TERMUX_PREFIX/lib/node_modules/yuku-parser" packages/rolldown-deploy/node_modules/yuku-parser
}

termux_step_make_install() {
	local INSTALL_DIR="$TERMUX_PREFIX/lib/node_modules/rolldown"
	mkdir -p "$INSTALL_DIR"
	cp -r packages/rolldown-deploy/* "$INSTALL_DIR/"

	# Install CLI binary symlink
	install -Dm755 packages/rolldown-deploy/bin/cli.mjs "$INSTALL_DIR/bin/cli.mjs"
	ln -sf "$INSTALL_DIR/bin/cli.mjs" "$TERMUX_PREFIX/bin/rolldown"
}
