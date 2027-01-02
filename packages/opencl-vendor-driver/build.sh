TERMUX_PKG_HOMEPAGE=https://termux.dev
TERMUX_PKG_DESCRIPTION="OpenCL ICD from system vendor, loaded through the sphal linker namespace"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=0.4
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_SKIP_SRC_EXTRACT=true
TERMUX_PKG_BUILD_DEPENDS="opencl-headers"
TERMUX_PKG_RECOMMENDS="ocl-icd"

# Goal:
# To allow Termux to use on-device OpenCL drivers without exporting
# LD_LIBRARY_PATH=/vendor/lib64, copying vendor libraries into $PREFIX,
# or patching ELF files with patchelf.
#
# How it works:
# A small ICD shim is built at package build time. At run time it loads the
# vendor ICD (/vendor/lib64/libOpenCL.so, libPVROCL.so or libGLES_mali.so)
# into the "sphal" linker namespace through android_dlopen_ext(), so the
# linker lets the vendor library and its dependencies resolve from
# /vendor/lib64. ocl-icd then picks the shim up through
# $PREFIX/etc/OpenCL/vendors/opencl-sphal.icd.
#
# Vendor ICDs known to work this way:
# GPU                    ICD file                   cl_khr_icd    Supported
# Arm Mali               libGLES_mali.so            y             y
# Imagination PowerVR    libPVROCL.so               y             y
# Qualcomm Adreno        libOpenCL.so               n             n

termux_step_make() {
	"$CC" $CFLAGS $LDFLAGS \
		-shared -fPIC -O2 \
		-Wl,-soname,libOpenCL.so \
		"${TERMUX_PKG_BUILDER_DIR}/sphal_icd.c" \
		"${TERMUX_PKG_BUILDER_DIR}/forwarders.c" \
		-o "${TERMUX_PKG_BUILDDIR}/libOpenCL.so" -ldl
}

termux_step_make_install() {
	install -Dm644 "${TERMUX_PKG_BUILDDIR}/libOpenCL.so" \
		"${TERMUX_PREFIX}/lib/opencl-sphal/libOpenCL.so"
	install -Dm644 "${TERMUX_PKG_BUILDER_DIR}/opencl-sphal.icd" \
		"${TERMUX_PREFIX}/etc/OpenCL/vendors/opencl-sphal.icd"
	sed -i "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"${TERMUX_PREFIX}/etc/OpenCL/vendors/opencl-sphal.icd"
}

termux_step_create_debscripts() {
	cat <<- EOF > prerm
	#!${TERMUX_PREFIX}/bin/sh
	case "\$1" in
	purge|remove)
	rm -fr "${TERMUX_PREFIX}/opt/vendor/lib"
	rm -f "${TERMUX_PREFIX}/etc/OpenCL/vendors/vendor.icd"
	esac
	EOF
}
