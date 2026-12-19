TERMUX_PKG_HOMEPAGE=https://github.com/eppa74/ZML
TERMUX_PKG_DESCRIPTION="ZML (Zinc Machine Language) - a lightweight scripting language with tensor and neural network support"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@eppa74"
TERMUX_PKG_VERSION=0.1.0
TERMUX_PKG_SRCURL=https://github.com/eppa74/ZML/archive/refs/tags/0.1.0.tar.gz
TERMUX_PKG_SHA256=e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855
TERMUX_PKG_DEPENDS="libc++"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	$CXX $CXXFLAGS -std=c++17 -pthread zinc_ml.cpp -o zinc_ml $LDFLAGS
}

termux_step_make_install() {
	install -Dm755 zinc_ml "$PREFIX/bin/zinc_ml"
	install -Dm644 xor.zml "$PREFIX/share/zml/xor.zml"
}