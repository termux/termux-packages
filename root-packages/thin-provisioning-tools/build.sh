TERMUX_PKG_HOMEPAGE=https://github.com/jthornber/thin-provisioning-tools
TERMUX_PKG_DESCRIPTION="A suite of tools for manipulating the metadata of the dm-thin, dm-cache and dm-era device-mapper targets."
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.3.4"
TERMUX_PKG_SRCURL="https://github.com/jthornber/thin-provisioning-tools/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=e09caa006ee6ff1e0b32dea934e6cb5d96412cd31163d82bd7ccdc1ac06304d5
TERMUX_PKG_BUILD_DEPENDS="libandroid-sysv-semaphore, libdevmapper"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=false

termux_step_pre_configure() {
	termux_setup_rust

	cargo fetch --target $CARGO_TARGET_NAME

	mkdir -p patched-crates
	echo "[patch.crates-io]" >> Cargo.toml
	local crate
	for crate in devicemapper-0.34.8 devicemapper-sys-0.3.3; do
		cp -r "$HOME"/.cargo/registry/src/*/$crate patched-crates/$crate
		patch -p1 -d patched-crates/$crate < $TERMUX_PKG_BUILDER_DIR/${crate%-*}.crate-patch
		echo "${crate%-*} = { path = \"patched-crates/$crate\" }" >> Cargo.toml
	done
}

termux_step_make() {
	termux_setup_rust

	export RUSTFLAGS+=" --cap-lints warn"
	export PKG_CONFIG_ALLOW_CROSS=1
	export PKG_CONFIG_LIBDIR="$TERMUX_PREFIX/lib/pkgconfig"
	export BINDGEN_EXTRA_CLANG_ARGS="--target=${TERMUX_HOST_PLATFORM}${TERMUX_PKG_API_LEVEL} --sysroot=${TERMUX_STANDALONE_TOOLCHAIN}/sysroot -I$TERMUX_PREFIX/include"
	cargo build --jobs $TERMUX_PKG_MAKE_PROCESSES --target $CARGO_TARGET_NAME --release
}

termux_step_make_install() {
	install -Dm700 target/${CARGO_TARGET_NAME}/release/pdata_tools $TERMUX_PREFIX/bin/pdata_tools

	local tool
	for tool in cache_check cache_dump cache_metadata_size cache_repair cache_restore cache_writeback \
		thin_check thin_delta thin_dump thin_ls thin_repair thin_restore thin_rmap \
		thin_metadata_size thin_metadata_pack thin_metadata_unpack thin_migrate thin_trim \
		era_check era_dump era_invalidate era_restore; do
		ln -sf pdata_tools $TERMUX_PREFIX/bin/$tool
		sh bin/txt2man -t $tool -s 8 -v "System Manager's Manual" -r "Device Mapper Tools" man8/$tool.txt > man8/$tool.8
		install -Dm600 man8/$tool.8 $TERMUX_PREFIX/share/man/man8/$tool.8
	done
}
