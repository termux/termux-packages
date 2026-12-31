TERMUX_PKG_HOMEPAGE=https://www.bouncycastle.org/java.html
TERMUX_PKG_DESCRIPTION="A lightweight cryptography API for Java"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_LICENSE_FILE="LICENSE.html"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.87"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/bcgit/bc-java/archive/refs/tags/r${TERMUX_PKG_VERSION/./rv}.tar.gz"
TERMUX_PKG_SHA256=5521409ea4f2528f355f10b2c7576e81de34aa3700ca7bf6e7410274a3fe5f8a
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_UPDATE_VERSION_SED_REGEXP='s/rv/./;s/r//'
TERMUX_PKG_DEPENDS="openjdk-21 | openjdk-25 | openjdk-17"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_make() {
	cd prov
	local src_dirs="src/main/java ../core/src/main/java"
	javac -encoding UTF-8 -source 1.8 -target 1.8 $(find $src_dirs -name "*.java")
	_BUILD_JARFILE="$TERMUX_PKG_BUILDDIR/bcprov.jar"
	rm -f "$_BUILD_JARFILE"
	for d in $src_dirs; do
		local jar_op=--update
		if [ ! -e "$_BUILD_JARFILE" ]; then
			jar_op=--create
		fi
		pushd $d
		find . -name "*.class" | LC_ALL=C sort > "$TERMUX_PKG_TMPDIR/classes.list"
		jar "$jar_op" --file "$_BUILD_JARFILE" \
			--date="$(date -u -d "@$SOURCE_DATE_EPOCH" +%FT%TZ)" \
			"@$TERMUX_PKG_TMPDIR/classes.list"
		popd
	done
}

termux_step_make_install() {
	mkdir -p $TERMUX_PREFIX/share/java
	install -Dm600 "$_BUILD_JARFILE" $TERMUX_PREFIX/share/java/
}
