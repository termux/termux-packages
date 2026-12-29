TERMUX_SUBPKG_DESCRIPTION="Dex to Java decompiler GUI"
TERMUX_SUBPKG_INCLUDE="bin/jadx-gui"
TERMUX_SUBPKG_DEPENDS="java-runtime-x (>= 17)"
if [[ "$TERMUX_PACKAGE_FORMAT" == "debian" ]]; then
	TERMUX_SUBPKG_DEPENDS="default-jdk-x | java-runtime-x (>= 17)"
fi
TERMUX_SUBPKG_PLATFORM_INDEPENDENT=true

