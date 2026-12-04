TERMUX_PKG_HOMEPAGE=https://github.com/pegfluffy/tplay
TERMUX_PKG_DESCRIPTION="Terminal music and video players"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE"
TERMUX_PKG_VERSION=1.3.11
TERMUX_PKG_SRCURL="git+https://github.com/pegfluffy/tplay.git"
TERMUX_PKG_GIT_BRANCH="v${TERMUX_PKG_VERSION}"
TERMUX_PKG_DEPENDS="python, termux-api, ffmpeg, vlc"
TERMUX_PKG_PLATFORM_INDEPENDENT=true

termux_step_make_install() {
    local src="$TERMUX_PKG_SRCDIR/data/data/com.termux/files/usr"

    install -Dm755 "$src/bin/tplay" "$TERMUX_PREFIX/bin/tplay"
    install -Dm755 "$src/bin/tpav" "$TERMUX_PREFIX/bin/tpav"
}

