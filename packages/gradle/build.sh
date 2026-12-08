TERMUX_PKG_HOMEPAGE=https://gradle.org/
TERMUX_PKG_DESCRIPTION="Powerful build system for the JVM"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1:9.9.3"
TERMUX_PKG_REVISION=1
_NATIVE_PLATFORM_VERSION=0.22-milestone-30
_FILE_EVENTS_VERSION=0.2.8
TERMUX_PKG_SRCURL=(
	"https://services.gradle.org/distributions/gradle-${TERMUX_PKG_VERSION:2}-bin.zip"
	"https://github.com/gradle/native-platform/archive/refs/tags/${_NATIVE_PLATFORM_VERSION}.tar.gz"
	"https://github.com/gradle/gradle-fileevents/archive/refs/tags/${_FILE_EVENTS_VERSION}.tar.gz"
)
TERMUX_PKG_SHA256=(
	4f2135b741f272acc88c168a52202a0a63fceee0cd61ee753da79694cd2b1e4b
	2e8bc32beaac8bbe80ff335df947ba236777942b02cb899dbf78c3ab51f2554a
	f7872a43306c987778963ecc37b04262f384292a3abceea25cf6e03ba28da31a
)
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="openjdk-21 | openjdk-25 | openjdk-17, libc++, ncurses"
TERMUX_PKG_BUILD_IN_SRC=true

termux_pkg_auto_update() {
	local latest_version
	latest_version="$(termux_repology_api_get_latest_version "${TERMUX_PKG_NAME}")"
	if [[ "${latest_version}" == "null" ]]; then
		echo "INFO: Already up to date."
		return 0
	fi
	if ! termux_pkg_is_update_needed "${TERMUX_PKG_VERSION#*:}" "${latest_version}"; then
		echo "INFO: No update needed. Already at version '${latest_version}'."
		return 0
	fi
	if [[ -n "${TERMUX_PKG_UPGRADE_VERSION_DRY_RUN:-}" || "${BUILD_PACKAGES:-}" == "false" ]]; then
		termux_pkg_upgrade_version "${latest_version}"
		return $?
	fi

	local versions_toml np_version fe_version
	versions_toml="$(curl -fsSL "https://raw.githubusercontent.com/gradle/gradle/v${latest_version}/gradle/dependency-management/distribution.versions.toml")" || {
		termux_error_exit "Failed to fetch distribution.versions.toml for Gradle ${latest_version}."
	}
	np_version="$(printf '%s\n' "${versions_toml}" | sed -n 's/^nativePlatform = "\([^"!]*\).*"/\1/p')"
	fe_version="$(printf '%s\n' "${versions_toml}" | sed -n 's/^gradleFileEvents = "\([^"!]*\).*"/\1/p')"
	if [[ -z "${np_version}" || -z "${fe_version}" ]]; then
		termux_error_exit "Failed to parse nativePlatform/gradleFileEvents versions for Gradle ${latest_version}."
	fi

	sed -i \
		-e "s/^_NATIVE_PLATFORM_VERSION=.*/_NATIVE_PLATFORM_VERSION=${np_version}/" \
		-e "s/^_FILE_EVENTS_VERSION=.*/_FILE_EVENTS_VERSION=${fe_version}/" \
		"${TERMUX_PKG_BUILDER_DIR}/build.sh"

	termux_pkg_upgrade_version "${latest_version}"
}

termux_step_post_get_source() {
	mv "native-platform-${_NATIVE_PLATFORM_VERSION}" "$TERMUX_PKG_TMPDIR/native-platform"
	mv "gradle-fileevents-${_FILE_EVENTS_VERSION}" "$TERMUX_PKG_TMPDIR/gradle-fileevents"
}

termux_step_make() {
	local _NP_ARCH _FE_ARCH
	case "$TERMUX_ARCH" in
		aarch64)
			_NP_ARCH=aarch64
			_FE_ARCH=aarch64-linux-gnu
			;;
		x86_64)
			_NP_ARCH=amd64
			_FE_ARCH=x86_64-linux-gnu
			;;
		*)
			return 0
			;;
	esac

	local _JDK_HOME
	_JDK_HOME="$(dirname "$(dirname "$(readlink -f "$(command -v javac)")")")"

	# Build Android/bionic native-platform shared libraries
	local _NP_DIR="$TERMUX_PKG_TMPDIR/native-platform/native-platform/src"
	local _NP_BUILD="$TERMUX_PKG_TMPDIR/np-build"
	local _NP_JAR="lib/native-platform-${_NATIVE_PLATFORM_VERSION}.jar"
	local _NATIVE_VERSION
	_NATIVE_VERSION="$(javap -cp "$_NP_JAR" -constants net.rubygrapefruit.platform.internal.jni.NativeVersion | sed -n 's/.*VERSION = "\(.*\)";/\1/p')"

	mkdir -p "$_NP_BUILD/jni-headers" "$_NP_BUILD/classes" \
		"$_NP_BUILD/jar-main/net/rubygrapefruit/platform/linux-${_NP_ARCH}" \
		"$_NP_BUILD/jar-curses/net/rubygrapefruit/platform/linux-${_NP_ARCH}-ncurses6"

	javac -cp "$_NP_JAR" -d "$_NP_BUILD/classes" -h "$_NP_BUILD/jni-headers" \
		"$_NP_DIR/main/java/net/rubygrapefruit/platform/internal/jni/"*.java

	cat > "$_NP_BUILD/jni-headers/native_platform_version.h" <<-EOF
		#ifndef __INCLUDE_NATIVE_PLATFORM_VERSION_H__
		#define __INCLUDE_NATIVE_PLATFORM_VERSION_H__
		#define NATIVE_VERSION "$_NATIVE_VERSION"
		#endif
	EOF

	$CXX $CXXFLAGS $CPPFLAGS $LDFLAGS -shared -fPIC \
		-I"$_JDK_HOME/include" -I"$_JDK_HOME/include/linux" \
		-I"$_NP_BUILD/jni-headers" -I"$_NP_DIR/shared/headers" \
		"$_NP_DIR/shared/cpp/generic.cpp" \
		"$_NP_DIR/shared/cpp/generic_posix.cpp" \
		"$_NP_DIR/shared/cpp/unix_strings.cpp" \
		"$_NP_DIR/main/cpp/linux.cpp" \
		"$_NP_DIR/main/cpp/posix.cpp" \
		-o "$_NP_BUILD/jar-main/net/rubygrapefruit/platform/linux-${_NP_ARCH}/libnative-platform.so"

	$CXX $CXXFLAGS $CPPFLAGS $LDFLAGS -shared -fPIC \
		-I"$_JDK_HOME/include" -I"$_JDK_HOME/include/linux" \
		-I"$_NP_BUILD/jni-headers" -I"$_NP_DIR/shared/headers" \
		"$_NP_DIR/shared/cpp/generic.cpp" \
		"$_NP_DIR/shared/cpp/generic_posix.cpp" \
		"$_NP_DIR/shared/cpp/unix_strings.cpp" \
		"$_NP_DIR/curses/cpp/curses.cpp" \
		-lncursesw \
		-o "$_NP_BUILD/jar-curses/net/rubygrapefruit/platform/linux-${_NP_ARCH}-ncurses6/libnative-platform-curses.so"

	jar uf "lib/native-platform-linux-${_NP_ARCH}-${_NATIVE_PLATFORM_VERSION}.jar" \
		-C "$_NP_BUILD/jar-main" "net/rubygrapefruit/platform/linux-${_NP_ARCH}/libnative-platform.so"
	jar uf "lib/native-platform-linux-${_NP_ARCH}-ncurses6-${_NATIVE_PLATFORM_VERSION}.jar" \
		-C "$_NP_BUILD/jar-curses" "net/rubygrapefruit/platform/linux-${_NP_ARCH}-ncurses6/libnative-platform-curses.so"

	# Build Android/bionic gradle-fileevents shared library
	local _FE_DIR="$TERMUX_PKG_TMPDIR/gradle-fileevents/src/main"
	local _FE_BUILD="$TERMUX_PKG_TMPDIR/fe-build"
	local _FE_JAR="lib/gradle-fileevents-${_FILE_EVENTS_VERSION}.jar"
	local _FE_VERSION
	_FE_VERSION="$(javap -cp "$_FE_JAR" -constants org.gradle.fileevents.internal.FileEventsVersion | sed -n 's/.*VERSION = "\(.*\)";/\1/p')"

	mkdir -p "$_FE_BUILD/jni-headers" "$_FE_BUILD/classes" \
		"$_FE_BUILD/jar/net/rubygrapefruit/platform/${_FE_ARCH}"

	javac -cp "lib/*" -d "$_FE_BUILD/classes" -h "$_FE_BUILD/jni-headers" \
		"$_FE_DIR/java/org/gradle/fileevents/internal/"*.java

	cat > "$_FE_BUILD/jni-headers/fileevents_version.h" <<-EOF
		#ifndef __INCLUDE_FILEEVENTS_VERSION_H__
		#define __INCLUDE_FILEEVENTS_VERSION_H__
		#define FILE_EVENTS_VERSION "$_FE_VERSION"
		#endif
	EOF

	$CXX $CXXFLAGS $CPPFLAGS $LDFLAGS -shared -fPIC -std=c++17 \
		-I"$_JDK_HOME/include" -I"$_JDK_HOME/include/linux" \
		-I"$_FE_BUILD/jni-headers" -I"$_FE_DIR/headers" \
		"$_FE_DIR/cpp/apple_fsnotifier.cpp" \
		"$_FE_DIR/cpp/fileevents_version.cpp" \
		"$_FE_DIR/cpp/generic_fsnotifier.cpp" \
		"$_FE_DIR/cpp/jni_support.cpp" \
		"$_FE_DIR/cpp/linux_fsnotifier.cpp" \
		"$_FE_DIR/cpp/logging.cpp" \
		"$_FE_DIR/cpp/services.cpp" \
		"$_FE_DIR/cpp/win_fsnotifier.cpp" \
		-o "$_FE_BUILD/jar/net/rubygrapefruit/platform/${_FE_ARCH}/libgradle-fileevents.so"

	jar uf "$_FE_JAR" \
		-C "$_FE_BUILD/jar" "net/rubygrapefruit/platform/${_FE_ARCH}/libgradle-fileevents.so"
}

termux_step_make_install() {
	rm -f ./bin/*.bat
	rm -rf $TERMUX_PREFIX/opt/gradle
	mkdir -p $TERMUX_PREFIX/opt/gradle
	cp -r ./* $TERMUX_PREFIX/opt/gradle/
	for i in $TERMUX_PREFIX/opt/gradle/bin/*; do
		if [ ! -f "$i" ]; then
			continue
		fi
		ln -sfr $i $TERMUX_PREFIX/bin/$(basename $i)
	done
}
