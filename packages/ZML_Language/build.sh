TERMUX_PKG_HOMEPAGE=https://github.com/eppa74/ZML
TERMUX_PKG_DESCRIPTION="ZML (Zinc Machine Language) - a lightweight scripting language with tensor and neural network support"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@eppa74"
TERMUX_PKG_VERSION=0.1.0
TERMUX_PKG_SRCURL=https://github.com/eppa74/ZML/archive/refs/tags/0.1.0.tar.gz
TERMUX_PKG_SHA256=5d6e8559862310a11a0d0529766a8ddc431e5893a57a3b55642fa5a074030140
TERMUX_PKG_DEPENDS="libc++"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	$CXX $CXXFLAGS -std=c++17 -pthread zinc_ml.cpp -o zinc_ml $LDFLAGS
}

termux_step_make_install() {
	install -Dm755 zinc_ml "$PREFIX/bin/zinc_ml"
	install -Dm644 xor.zml "$PREFIX/share/zml/xor.zml"
}