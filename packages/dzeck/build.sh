# build.sh pengajuan DZECK ke termux-packages (repo resmi Termux).
#
# Cara mengajukan: salin folder ini (packages/dzeck/) ke fork
# https://github.com/termux/termux-packages, lalu uji:
#   ./build-package.sh -I dzeck
# pasang .deb hasil di Termux perangkat asli, jalankan
# dzeck-halo/dzeck-website/dzeck-ular/dzeck-jalankan, lalu buka
# Pull Request dengan bukti uji itu. Sesudah maintainer merge,
# pengguna cukup: pkg install dzeck (tanpa sumber tambahan).
# Sampai merge terjadi, jalur yang hidup adalah repo apt DZECK
# sendiri (docs/TERMUX.md).
#
# Yang dibangun paket ini: program subset ARM64 DZECK
# (dzeck-halo, dzeck-website, dzeck-ular, dzeck-jalankan
# interpreter subset, dzeck-termux) sebagai ELF AArch64 statis
# syscall langsung, tanpa libc/dependensi. Sumbernya
# examples/termux/*.dzeck; binary dihasilkan tools/target.dzeck
# mode arm64-exe, yang dikompilasi rantai DZECK dari bibit
# bootstrap x86-64 di mesin builder (builder termux-packages
# berjalan di host x86-64).
#
# BATAS JUJUR untuk peninjau:
# - Compiler PENUH DZECK untuk ARM64 belum ada; ini bukan
#   rantai compiler/assembler/linker ARM64.
# - bootstrap/ berisi binary bibit x86-64 (blob). Asal-usul dan
#   reproduksibilitasnya: bootstrap/README.md (bangun ulang
#   dari sumber .dzeck identik byte-per-byte, SHA256SUMS).
#   Ini titik peninjauan terberat; maintainer bisa menolak
#   sampai bibit bisa dibangun dari sumber di builder.
# - TERMUX_PKG_SHA256 di bawah masih SKIP_CHECKSUM: WAJIB
#   diganti hash tarball tag rilis sungguhan sebelum PR,
#   dan tag v${TERMUX_PKG_VERSION} harus benar-benar ada di
#   github.com/dugongyete-ui/dzeck.
# - build.sh ini belum pernah dijalankan di builder
#   termux-packages maupun di perangkat Termux asli.
TERMUX_PKG_HOMEPAGE=https://dugongyete-ui.github.io/dzeck/
TERMUX_PKG_DESCRIPTION="DZECK subset ARM64 untuk Termux (halo, website, ular, interpreter)"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="dzeck <dugongyete-ui@users.noreply.github.com>"
TERMUX_PKG_VERSION="2.2.2"
TERMUX_PKG_SRCURL="https://github.com/dugongyete-ui/dzeck/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=SKIP_CHECKSUM
TERMUX_PKG_BUILD_IN_SRC=true
# Binary yang dihasilkan khusus AArch64 statis.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686, x86_64"
# Tanpa TERMUX_PKG_DEPENDS: binary syscall langsung, tanpa libc.

termux_step_make() {
	# Alat target DZECK dibangun rantai DZECK dari bibit
	# bootstrap x86-64 (host builder), tanpa cc/clang.
	export DZECKC_DZECK="$TERMUX_PKG_SRCDIR/bootstrap/dzeckc-dzeck"
	export ASM_DZECK="$TERMUX_PKG_SRCDIR/bootstrap/asm-dzeck"
	export LINK_DZECK="$TERMUX_PKG_SRCDIR/bootstrap/link-dzeck"
	chmod +x "$DZECKC_DZECK" "$ASM_DZECK" "$LINK_DZECK"
	DZECK_TANPA_CACHE=1 sh scripts/rantai-dzeck.sh \
		tools/target.dzeck "$TERMUX_PKG_BUILDDIR/target-dzeck"

	# Empat binary ARM64 dari sumber .dzeck.
	"$TERMUX_PKG_BUILDDIR/target-dzeck" arm64-exe \
		examples/termux/halo.dzeck "$TERMUX_PKG_BUILDDIR/dzeck-halo"
	"$TERMUX_PKG_BUILDDIR/target-dzeck" arm64-exe \
		examples/termux/website.dzeck "$TERMUX_PKG_BUILDDIR/dzeck-website"
	"$TERMUX_PKG_BUILDDIR/target-dzeck" arm64-exe \
		examples/termux/ular.dzeck "$TERMUX_PKG_BUILDDIR/dzeck-ular"
	"$TERMUX_PKG_BUILDDIR/target-dzeck" arm64-exe \
		examples/termux/interpreter.dzeck "$TERMUX_PKG_BUILDDIR/dzeck-jalankan"
}

termux_step_make_install() {
	install -Dm755 "$TERMUX_PKG_BUILDDIR/dzeck-halo" \
		"$TERMUX_PREFIX/bin/dzeck-halo"
	install -Dm755 "$TERMUX_PKG_BUILDDIR/dzeck-website" \
		"$TERMUX_PREFIX/bin/dzeck-website"
	install -Dm755 "$TERMUX_PKG_BUILDDIR/dzeck-ular" \
		"$TERMUX_PREFIX/bin/dzeck-ular"
	install -Dm755 "$TERMUX_PKG_BUILDDIR/dzeck-jalankan" \
		"$TERMUX_PREFIX/bin/dzeck-jalankan"
	install -Dm755 packaging/termux/dzeck-termux.sh \
		"$TERMUX_PREFIX/bin/dzeck-termux"
	mkdir -p "$TERMUX_PREFIX/share/dzeck/examples/termux" \
		"$TERMUX_PREFIX/share/doc/dzeck"
	cp examples/termux/*.dzeck \
		"$TERMUX_PREFIX/share/dzeck/examples/termux/"
	cp docs/TERMUX.md LICENSE "$TERMUX_PREFIX/share/doc/dzeck/"
}
