TERMUX_PKG_HOMEPAGE=https://github.com/termux/termux-x11
TERMUX_PKG_DESCRIPTION="Termux X11 add-on."
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="Twaik Yont @twaik"
TERMUX_PKG_GENERATE_REPOLOGY_METADATA=false
TERMUX_PKG_VERSION="1.03.01+20261208"
TERMUX_PKG_REVISION=1
_COMMIT=ad3d4e87ef8c6adde88935d843926fc2f1b2bc16
TERMUX_PKG_SRCURL="https://github.com/termux/termux-x11/archive/${_COMMIT}.tar.gz"
TERMUX_PKG_SHA256=1c5d5877c5b38d58caf977aaf72c6b0c2a6c1820a2bf4425ae5b2dabce0c87fa
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="xkeyboard-config"
# We provide a termux-x11-xfce4 service script, so let's suggest xfce4
TERMUX_PKG_SUGGESTS="xfce4"
TERMUX_PKG_BREAKS="termux-x11"
TERMUX_PKG_REPLACES="termux-x11"
TERMUX_PKG_PROVIDES="termux-x11"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="-DCOMMIT=$_COMMIT"

termux_step_post_make_install() {
	# Setup termux-services scripts
	mkdir -p "$TERMUX_PREFIX/var/service/tx11/log"
	ln -sf "$TERMUX_PREFIX/share/termux-services/svlogger" "$TERMUX_PREFIX/var/service/tx11/log/run"
	sed -e "s%@TERMUX_PREFIX@%$TERMUX_PREFIX%g" \
		-e "s%@TERMUX_HOME@%$TERMUX_ANDROID_HOME%g" \
		"$TERMUX_PKG_BUILDER_DIR/sv/tx11.run.in" > "$TERMUX_PREFIX/var/service/tx11/run"
	chmod 700 "$TERMUX_PREFIX/var/service/tx11/run"
	touch "$TERMUX_PREFIX/var/service/tx11/down"

	mkdir -p "$TERMUX_PREFIX/var/service/tx11-xfce4/log"
	ln -sf "$TERMUX_PREFIX/share/termux-services/svlogger" "$TERMUX_PREFIX/var/service/tx11-xfce4/log/run"
	sed "s%@TERMUX_PREFIX@%$TERMUX_PREFIX%g" \
		"$TERMUX_PKG_BUILDER_DIR/sv/tx11-xfce4.run.in" > "$TERMUX_PREFIX/var/service/tx11-xfce4/run"
	chmod 700 "$TERMUX_PREFIX/var/service/tx11-xfce4/run"
	touch "$TERMUX_PREFIX/var/service/tx11-xfce4/down"
}
