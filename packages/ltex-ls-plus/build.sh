TERMUX_PKG_HOMEPAGE=https://github.com/ltex-plus/ltex-ls-plus
TERMUX_PKG_DESCRIPTION="LSP language server for grammar and spelling checks in markup documents"
TERMUX_PKG_LICENSE="MPL-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=19.0.0
TERMUX_PKG_SRCURL=https://github.com/ltex-plus/ltex-ls-plus/releases/download/${TERMUX_PKG_VERSION}/ltex-ls-plus-${TERMUX_PKG_VERSION}-src.tar.gz
TERMUX_PKG_SHA256=639799f55909f59bf1c3802890680f053d173d2b7eca34e6c4bf137b59c5aa80
TERMUX_PKG_LICENSE_FILE=LICENSE.md
TERMUX_PKG_DEPENDS="openjdk-21"
TERMUX_PKG_BUILD_DEPENDS="maven"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_AUTO_UPDATE=true

termux_step_make() {
	"$TERMUX_PREFIX/bin/mvn" -Prelease -DskipTests -Dmaven.antrun.skip=true package
}

termux_step_make_install() {
	local libdir="$TERMUX_PREFIX/lib/ltex-ls-plus"
	local jar

	mkdir -p "$libdir"
	for jar in target/appassembler/lib/*.jar; do
		install -Dm644 "$jar" "$libdir/$(basename "$jar")"
	done

	cat > "$TERMUX_PREFIX/bin/ltex-ls-plus" <<- EOF
		#!$TERMUX_PREFIX/bin/sh
		exec java -cp "$libdir/*" org.bsplines.ltexls.LtexLanguageServerLauncher "\$@"
	EOF
	chmod 755 "$TERMUX_PREFIX/bin/ltex-ls-plus"
}
