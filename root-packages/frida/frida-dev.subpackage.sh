TERMUX_SUBPKG_DESCRIPTION="Development files for frida"
TERMUX_SUBPKG_CONFLICTS="frida-server (<< 14.2.13)"
TERMUX_SUBPKG_REPLACES="frida-server (<< 14.2.13)"
TERMUX_SUBPKG_INCLUDE="
lib/libfrida*
lib/libefni*
lib/frida-1.0
lib/girepository-1.0
lib/pkgconfig
include/frida-*
include/efni-*
share/vala
"
