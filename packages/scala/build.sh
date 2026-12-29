TERMUX_PKG_HOMEPAGE=https://www.scala-lang.org
TERMUX_PKG_DESCRIPTION="Scala 3 compiler and standard library."
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="3.10.1"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/lampepfl/dotty/releases/download/$TERMUX_PKG_VERSION/scala3-$TERMUX_PKG_VERSION.tar.gz"
TERMUX_PKG_SHA256=02bffb7cb800138fc78f54a42fa802feac50918d2202f58d4cd781abf6e953c9
TERMUX_PKG_DEPENDS="java-runtime (>= 17), which"
if [[ "$TERMUX_PACKAGE_FORMAT" == "debian" ]]; then
	TERMUX_PKG_DEPENDS="default-jdk | java-runtime (>= 17), which"
fi
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make_install() {
	rm -f ./bin/*.bat
	rm -rf $TERMUX_PREFIX/opt/scala
	mkdir -p $TERMUX_PREFIX/opt/scala
	cp -r ./* $TERMUX_PREFIX/opt/scala/
	ln -sfr $TERMUX_PREFIX/opt/scala/libexec/scala-cli.jar $TERMUX_PREFIX/opt/scala/bin/scala-cli.jar
	for i in $TERMUX_PREFIX/opt/scala/bin/*; do
		if [ ! -f "$i" ]; then
			continue
		fi
		ln -sfr $i $TERMUX_PREFIX/bin/$(basename $i)
	done
}
