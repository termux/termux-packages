TERMUX_PKG_HOMEPAGE="https://dev.opencascade.org/"
TERMUX_PKG_DESCRIPTION="Open CASCADE Technology 3D geometry kernel"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Library"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_LICENSE_FILE="LICENSE_LGPL_21.txt, OCCT_LGPL_EXCEPTION.txt"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="8.0.2"
TERMUX_PKG_SRCURL="https://github.com/Open-Cascade-SAS/OCCT/archive/refs/tags/V${TERMUX_PKG_VERSION//./_}.tar.gz"
TERMUX_PKG_SHA256=4b3ecaa559cd4f772a8a763668ca692bf79a36b05c41e8871139eb8d4625de9c
TERMUX_PKG_DEPENDS="fontconfig, freetype, libc++, libexpat"
# TKDEGLTF, which FreeCAD links, needs RapidJSON
TERMUX_PKG_BUILD_DEPENDS="rapidjson"
# Linux avoids the Android SDK install layout
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_SYSTEM_NAME=Linux
-DINSTALL_DIR_LAYOUT=Unix
-DBUILD_LIBRARY_TYPE=Shared
-DBUILD_MODULE_Draw=OFF
-DBUILD_DOC_Overview=OFF
-DUSE_FREETYPE=ON
-DUSE_RAPIDJSON=ON
-DUSE_OPENGL=OFF
-DUSE_GLES2=OFF
-DUSE_XLIB=OFF
-DUSE_TK=OFF
-DUSE_TCL=OFF
"

termux_step_post_make_install() {
	# Environment setup scripts, not needed with a Unix layout
	rm -f "$TERMUX_PREFIX"/bin/{env.sh,custom.sh,custom_*.sh}
}
