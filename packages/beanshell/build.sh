TERMUX_PKG_HOMEPAGE=https://github.com/beanshell/beanshell
TERMUX_PKG_DESCRIPTION="Small, free, embeddable, source level Java interpreter with object based scripting language features written in Java"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="3.0.0b1+really3.0.0"
TERMUX_PKG_SRCURL="https://github.com/beanshell/beanshell/releases/download/${TERMUX_PKG_VERSION#*really}/bsh-${TERMUX_PKG_VERSION#*really}.jar"
TERMUX_PKG_REPOLOGY_METADATA_VERSION="${TERMUX_PKG_VERSION#*really}"
TERMUX_PKG_SHA256=f6f9495bfc8ce9217d7e7c43cb669edc4d16e9837c9a1e0d9997d6aa8760f202
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='^\d+\.\d+\.\d+$'
TERMUX_PKG_DEPENDS="dash, termux-tools"
TERMUX_PKG_SKIP_SRC_EXTRACT=true
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_pre_configure() {
	termux_download \
		"$TERMUX_PKG_SRCURL" \
		"$TERMUX_PKG_CACHEDIR/bsh-${TERMUX_PKG_VERSION#*really}.jar" \
		"$TERMUX_PKG_SHA256"
}

termux_step_make() {
	# BeanShell 3 uses MethodHandle.invoke, which d8 only supports with --min-api 26 or higher
	$TERMUX_D8 --min-api 26 --output beanshell.jar \
		"$TERMUX_PKG_CACHEDIR/bsh-${TERMUX_PKG_VERSION#*really}.jar"
	unzip -q "$TERMUX_PKG_CACHEDIR/bsh-${TERMUX_PKG_VERSION#*really}.jar" -x '*.class' -d resources
	(cd resources && find . -type f | LC_ALL=C sort | zip -q -X -@ ../beanshell.jar)
}

termux_step_make_install() {
	install -Dm600 beanshell.jar "$TERMUX_PREFIX/share/dex/beanshell.jar"

	{
		echo "#!$TERMUX_PREFIX/bin/sh"
		echo "dalvikvm -Xcompiler-option --compiler-filter=speed -cp $TERMUX_PREFIX/share/dex/beanshell.jar bsh.Interpreter \"\$@\""
	} > "$TERMUX_PREFIX"/bin/beanshell

	chmod 700 "$TERMUX_PREFIX"/bin/beanshell
	ln -sfr "$TERMUX_PREFIX"/bin/beanshell "$TERMUX_PREFIX"/bin/bsh
}

termux_step_create_debscripts() {
	cat <<- EOF > ./postinst
	#!${TERMUX_PREFIX}/bin/bash
	chmod -w $TERMUX_PREFIX/share/dex/beanshell.jar
	rm -f $TERMUX_PREFIX/share/dex/oat/*/beanshell.{art,oat,odex,vdex} >/dev/null 2>&1
	SDK="\$(getprop ro.build.version.sdk 2>/dev/null)"
	if [ "\$SDK" = "24" ] || [ "\$SDK" = "25" ]; then
		printf "\033[1;33m[!] WARNING: beanshell requires Android 8 or newer.\033[0m\n"
	fi
	exit 0
	EOF
}
