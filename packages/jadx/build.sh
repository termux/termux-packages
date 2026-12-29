TERMUX_PKG_HOMEPAGE=https://github.com/skylot/jadx
TERMUX_PKG_DESCRIPTION="Dex to Java decompiler"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_LICENSE_FILE="LICENSE, NOTICE"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.5.7"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/skylot/jadx/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=c2ed4c394d65364447f2c8aa915de42ab9a45e638ec112918efb4c100751e194
TERMUX_PKG_DEPENDS="java-runtime (>= 17)"
if [[ "$TERMUX_PACKAGE_FORMAT" == "debian" ]]; then
	TERMUX_PKG_DEPENDS="default-jdk | java-runtime (>= 17)"
fi
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	export JADX_VERSION="$TERMUX_PKG_VERSION"

	(
		export JAVA_HOME=/usr/lib/jvm/java-21-openjdk-amd64
		export PATH="$JAVA_HOME/bin:$PATH"
		./gradlew clean dist
	)

	local exe
	for exe in jadx jadx-gui; do
		sed -i "s#CLASSPATH=\$APP_HOME/lib#CLASSPATH=$TERMUX_PREFIX/share/java#g" \
			"$TERMUX_PKG_SRCDIR/build/jadx/bin/$exe"
	done
}

termux_step_make_install() {
	install -Dm755 -t $TERMUX_PREFIX/bin build/jadx/bin/jadx
	install -Dm755 -t $TERMUX_PREFIX/bin build/jadx/bin/jadx-gui

	rm -rf "$TERMUX_PREFIX/share/java/jadx-$TERMUX_PKG_VERSION-all.jar"
	mkdir -p $TERMUX_PREFIX/share/java/
	install -Dm700 -t $TERMUX_PREFIX/share/java build/jadx/lib/*
}
