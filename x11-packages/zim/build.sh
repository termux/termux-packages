TERMUX_PKG_HOMEPAGE="https://zim-wiki.org"
TERMUX_PKG_DESCRIPTION="Graphical desktop wiki editor"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="0.77.2"
TERMUX_PKG_SRCURL="https://github.com/zim-desktop-wiki/zim-desktop-wiki/archive/refs/tags/${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=59586bb272b49e4c876870301a7cc71c92f15de5ad5ea6612fba1f8613061d50
TERMUX_PKG_DEPENDS="gtk3, pygobject, python, python-pillow, xdg-utils"
TERMUX_PKG_SETUP_PYTHON=true
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"

termux_step_pre_configure() {
	PYTHONPATH="$TERMUX_PKG_BUILDER_DIR/gi-stub" python3 -c "import makeman; makeman.make()"
	sed -i -e '/^import makeman/d' -e '/makeman.make()/d' setup.py
}
