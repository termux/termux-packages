TERMUX_PKG_HOMEPAGE="https://github.com/ytslayer775-ui/d4rk-h3ll"
TERMUX_PKG_DESCRIPTION="Terminal menu for local device diagnostics"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@ytslayer775-ui"
TERMUX_PKG_VERSION="1.0.0"
TERMUX_PKG_SRCURL="https://github.com/ytslayer775-ui/d4rk-h3ll/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256="dd5b636c36a82120a98e25c3414e85ce85b79e798ea75e55faa2892d1d555250"
TERMUX_PKG_DEPENDS="python"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make_install() {
    install -Dm644 d4rk.py \
        "$TERMUX_PREFIX/share/d4rk-h3ll/d4rk.py"

    cat > "$TERMUX_PREFIX/bin/d4rk-h3ll" <<'LAUNCHER'
#!/data/data/com.termux/files/usr/bin/bash
exec python "$PREFIX/share/d4rk-h3ll/d4rk.py" "$@"
LAUNCHER

    chmod 0755 "$TERMUX_PREFIX/bin/d4rk-h3ll"
}
