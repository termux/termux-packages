TERMUX_SUBPKG_DESCRIPTION="Shiboken6 runtime and development files"
TERMUX_SUBPKG_DEPENDS="libc++, python"
TERMUX_SUBPKG_DEPEND_ON_PARENT=false
TERMUX_SUBPKG_INCLUDE="
include/shiboken6
lib/cmake/Shiboken6
lib/libshiboken6*.so*
lib/pkgconfig/shiboken6.pc
lib/python*/site-packages/shiboken6
lib/python*/site-packages/shiboken6-*.dist-info
share/doc/python-shiboken6
"
