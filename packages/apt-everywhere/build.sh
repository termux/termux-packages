TERMUX_PKG_HOMEPAGE=https://github.com/Ducthinh2014123/apt-everywhere
TERMUX_PKG_DESCRIPTION="Use apt commands everywhere across native package managers"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@Ducthinh2014123"
TERMUX_PKG_VERSION="0.3.0"
TERMUX_PKG_SRCURL=https://github.com/Ducthinh2014123/apt-everywhere/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=ddc698395184dc5ce18a131261a34db58c22f743543e4733b5ae6e54898747f4
TERMUX_PKG_DEPENDS="curl"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_setup_rust
}

termux_step_make() {
	cargo build --jobs "$TERMUX_PKG_MAKEJ" --target "$CARGO_TARGET_NAME" --release
}

termux_step_make_install() {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "target/${CARGO_TARGET_NAME}/release/apt-everywhere"
}
