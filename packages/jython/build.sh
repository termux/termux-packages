TERMUX_PKG_HOMEPAGE=https://www.jython.org/
TERMUX_PKG_DESCRIPTION="Python for the Java Platform"
TERMUX_PKG_LICENSE="custom"
TERMUX_PKG_LICENSE_FILE="LICENSE.txt"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.7.5b1+really2.7.5"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/jython/jython/archive/refs/tags/v${TERMUX_PKG_VERSION#*really}.tar.gz"
TERMUX_PKG_REPOLOGY_METADATA_VERSION="${TERMUX_PKG_VERSION#*really}"
TERMUX_PKG_SHA256=fca93f436d871bca775223ca859965c80a1211632b1e1e22ea14026b7f38533b
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='^v\d+\.\d+\.\d+$'
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_DEPENDS="java-runtime (>= 17)"
if [[ "$TERMUX_PACKAGE_FORMAT" == "debian" ]]; then
	TERMUX_PKG_DEPENDS="default-jdk | java-runtime (>= 17)"
fi
TERMUX_PKG_BUILD_DEPENDS="ant"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
# The build is not reproducible: jar entries and $py.class files carry build
# timestamps. The contents are otherwise identical on every architecture.
TERMUX_PKG_SKIP_PLATFORM_INDEPENDENT_CHECK=true
TERMUX_PKG_RM_AFTER_INSTALL="
opt/jython/bin/jython_regrtest.bat
opt/jython/bin/jython.exe
opt/jython/bin/jython.py
"

termux_step_make() {
	sh $TERMUX_PREFIX/bin/ant
}

termux_step_make_install() {
	rm -rf $TERMUX_PREFIX/opt/jython
	mkdir -p $TERMUX_PREFIX/opt/jython
	cp -a $TERMUX_PKG_SRCDIR/dist/* $TERMUX_PREFIX/opt/jython/
	ln -sfr $TERMUX_PREFIX/opt/jython/bin/jython $TERMUX_PREFIX/bin/jython
}
