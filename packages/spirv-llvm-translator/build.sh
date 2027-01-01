TERMUX_PKG_HOMEPAGE=https://github.com/KhronosGroup/SPIRV-LLVM-Translator
TERMUX_PKG_DESCRIPTION="SPIR-V LLVM Translator"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="21.1.15"
# from spirv-headers-tag.conf
_SPIRV_HEADERS_COMMIT=5c6004e758e0c80185ef2cee93ae5c10fa342a5b
TERMUX_PKG_SRCURL=(
	"https://github.com/KhronosGroup/SPIRV-LLVM-Translator/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
	"https://github.com/KhronosGroup/SPIRV-Headers/archive/${_SPIRV_HEADERS_COMMIT}.tar.gz"
)
TERMUX_PKG_SHA256=(
	96c1160a7f48715e4824bd182482efb41e318575ab98e8a51f9197d901b819c3
	cc1bdb9d3ecee75c00eab4e60387909d27152ec5f13ac928ee984ae952b6f70c
)
TERMUX_PKG_DEPENDS="libc++, libllvm (<< $TERMUX_LLVM_NEXT_MAJOR_VERSION)"
TERMUX_PKG_BUILD_DEPENDS="libllvm-static, spirv-tools"
TERMUX_PKG_NO_STATICSPLIT=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="21.\d+\.\d+"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBASE_LLVM_VERSION=${TERMUX_LLVM_VERSION}
"

termux_step_post_get_source() {
	mkdir -p "$TERMUX_PKG_SRCDIR/spirv-headers"
	tar -xf "$TERMUX_PKG_CACHEDIR/$(basename "${TERMUX_PKG_SRCURL[1]}")" \
		-C "$TERMUX_PKG_SRCDIR/spirv-headers" --strip-components=1
}

termux_step_pre_configure() {
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DLLVM_EXTERNAL_SPIRV_HEADERS_SOURCE_DIR=$TERMUX_PKG_SRCDIR/spirv-headers"
}
