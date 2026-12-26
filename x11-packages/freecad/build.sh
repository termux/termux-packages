TERMUX_PKG_HOMEPAGE="https://www.freecad.org/"
TERMUX_PKG_DESCRIPTION="Open source parametric 3D CAD modeler"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Science"
TERMUX_PKG_LICENSE="LGPL-2.0"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="26.3"
TERMUX_PKG_SRCURL="https://github.com/FreeCAD/FreeCAD/releases/download/${TERMUX_PKG_VERSION}/freecad_source_${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=8d5dea4fac5c63f26b36516dc2fc202201ec97e162465d302c84543e93f80698
TERMUX_PKG_DEPENDS="boost, coin3d, fmt, freetype, harfbuzz, libandroid-execinfo, libc++, libicu, libyaml-cpp, opencascade, opengl, python, python-numpy, python-pip, python-pivy, python-pyside6, python-shiboken6, qt6-qtbase, qt6-qtsvg, qt6-qttools, ttf-dejavu, xerces-c, zlib"
TERMUX_PKG_BUILD_DEPENDS="eigen, ms-gsl, pybind11, qt6-qtbase-cross-tools, qt6-qttools-cross-tools"
TERMUX_PKG_PYTHON_RUNTIME_DEPS="defusedxml, ply, pyyaml"
TERMUX_PKG_SETUP_PYTHON=true
# SMESH needs VTK and MEDFile, so FEM, MeshPart, BIM and OpenSCAD are off
# Host rcc has no zstd (zlib max level 9); a relative libdir keeps libs in opt/freecad
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_BUILD_TYPE=Release
-DCMAKE_INSTALL_PREFIX=$TERMUX_PREFIX/opt/freecad
-DCMAKE_INSTALL_LIBDIR=lib
-DBUILD_FEM=OFF
-DBUILD_MESH_PART=OFF
-DBUILD_FLAT_MESH=OFF
-DBUILD_BIM=OFF
-DBUILD_OPENSCAD=OFF
-DENABLE_DEVELOPER_TESTS=OFF
-DFREECAD_USE_EXTERNAL_COIN_PIVY=ON
-DFREECAD_CHECK_PIVY=OFF
-DFREECAD_3DCONNEXION_SUPPORT=None
-DINSTALL_TO_SITEPACKAGES=OFF
-DFREECAD_RCC_COMPRESSION_ALGO=zlib
-DFREECAD_RCC_COMPRESSION_LEVEL=9
"

# The release tarball has no top-level directory
termux_step_get_source() {
	local _file="$TERMUX_PKG_CACHEDIR/$(basename "$TERMUX_PKG_SRCURL")"
	termux_download "$TERMUX_PKG_SRCURL" "$_file" "$TERMUX_PKG_SHA256"
	mkdir -p "$TERMUX_PKG_SRCDIR"
	tar -xf "$_file" -C "$TERMUX_PKG_SRCDIR"
}

termux_step_pre_configure() {
	LDFLAGS+=" -landroid-execinfo"
	# CMake drops RPATH settings on Android, so set RUNPATH here
	LDFLAGS+=" -Wl,-rpath=$TERMUX_PREFIX/opt/freecad/lib"
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+="
	-DQT_HOST_PATH=$TERMUX_PREFIX/opt/qt6/cross
	-DSWIG_EXECUTABLE=/usr/bin/swig
	-DPython3_EXECUTABLE=$(command -v python)
	-DPython3_INCLUDE_DIR=$TERMUX_PREFIX/include/python$TERMUX_PYTHON_VERSION
	-DPython3_LIBRARY=$TERMUX_PREFIX/lib/libpython$TERMUX_PYTHON_VERSION.so
	"
}

termux_step_post_make_install() {
	mkdir -p "$TERMUX_PREFIX/bin" "$TERMUX_PREFIX/share/applications"
	ln -sfr "$TERMUX_PREFIX/opt/freecad/bin/FreeCAD" "$TERMUX_PREFIX/bin/freecad"
	ln -sfr "$TERMUX_PREFIX/opt/freecad/bin/FreeCADCmd" "$TERMUX_PREFIX/bin/freecadcmd"
	sed "s|^Exec=FreeCAD|Exec=$TERMUX_PREFIX/bin/freecad|; s|^TryExec=.*|TryExec=$TERMUX_PREFIX/bin/freecad|" \
		"$TERMUX_PREFIX/opt/freecad/share/applications/org.freecad.FreeCAD.desktop" \
		> "$TERMUX_PREFIX/share/applications/org.freecad.FreeCAD.desktop"
}
