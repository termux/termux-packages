TERMUX_PKG_HOMEPAGE=https://plantuml.com/
TERMUX_PKG_DESCRIPTION="Draws UML diagrams, using a simple and human readable text description"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="1.2026.10"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://github.com/plantuml/plantuml/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=be2f2096ec2e8200bc4f18930de74448aa7f36932aceb12875381ce29ffdfeb4
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="java-runtime-x (>= 17)"
if [[ "$TERMUX_PACKAGE_FORMAT" == "debian" ]]; then
	TERMUX_PKG_DEPENDS="default-jdk-x | java-runtime-x (>= 17)"
fi
TERMUX_PKG_RECOMMENDS="graphviz"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_UPDATE_VERSION_REGEXP="\d+\.\d+\.\d+"

termux_step_pre_configure() {
	# Make plantuml.jar reproducible across architectures: drop build timestamp
	# from CompilationInfo.java and enforce deterministic archive ordering/timestamps
	# in Gradle. (gradle-git-properties is already removed by 0002-disable-git-commit.patch.)
	sed -i 's/val compileTs = System\.currentTimeMillis()\.toString()/val compileTs = "0"/' build.gradle.kts
	cat >> build.gradle.kts <<-'EOF'

	tasks.withType<org.gradle.api.tasks.bundling.AbstractArchiveTask>().configureEach {
		isPreserveFileTimestamps = false
		isReproducibleFileOrder = true
	}
	EOF
}

termux_step_make() {
	local _OLD_JAVA_HOME="$JAVA_HOME"
	export JAVA_HOME="${JAVA_HOME/java-17-openjdk/java-21-openjdk}"

	# increase gradle memory to avoid 'JVM garbage collector thrashing':
	# https://stackoverflow.com/a/74143183/11708026
	# https://github.com/termux/termux-packages/issues/24917
	# Run patchCompilationInfo separately before assemble: under --parallel,
	# ant.replace's temp file races with subproject syncSources tasks.
	$TERMUX_PKG_SRCDIR/gradlew --no-daemon --stacktrace patchCompilationInfo -Dorg.gradle.jvmargs=-Xmx4096M
	$TERMUX_PKG_SRCDIR/gradlew --no-daemon --parallel --stacktrace assemble -Dorg.gradle.jvmargs=-Xmx4096M

	export JAVA_HOME="$_OLD_JAVA_HOME"
}

termux_step_make_install() {
	mkdir -p $TERMUX_PREFIX/share/java
	install -Dm600 build/libs/plantuml-${TERMUX_PKG_VERSION}.jar $TERMUX_PREFIX/share/java/plantuml.jar
	install -Dm700 plantuml $TERMUX_PREFIX/bin/
}
