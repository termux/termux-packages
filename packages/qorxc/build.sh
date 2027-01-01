TERMUX_PKG_HOMEPAGE=https://github.com/RydzzKen/qorxc
TERMUX_PKG_DESCRIPTION="A small, fast, native programming language"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@RydzzKen"
TERMUX_PKG_VERSION=0.3.2
TERMUX_PKG_SRCURL=https://github.com/RydzzKen/qorxc/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=416e6be3c193a645629612b1c6d927a8a2594861b71f6f008ee45b041b267465
TERMUX_PKG_DEPENDS="clang, lld, llvm"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
        termux_setup_rust

        # 1) Build Rust bootstrap compiler
        cargo build --release --locked

        # 2) Build self-hosted compiler (final binary installed for users)
        ./target/release/qorxc selfhost/src/compiler.qrx --release -o ./qorxc-selfhost
}

termux_step_make_install() {
        install -Dm755 ./qorxc-selfhost "$TERMUX_PREFIX/bin/qorxc"
}
