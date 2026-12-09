TERMUX_PKG_HOMEPAGE=https://prismlauncher.org/
TERMUX_PKG_DESCRIPTION="A custom launcher for Minecraft that allows you to easily manage multiple installations of Minecraft at once"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="12.0.0"
TERMUX_PKG_REVISION=2
TERMUX_PKG_GIT_BRANCH="${TERMUX_PKG_VERSION}"
# Has submodules. Must be cloned from Git.
TERMUX_PKG_SRCURL="git+https://github.com/PrismLauncher/PrismLauncher"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="cmark, glfw, libarchive, libqrencode, openal-soft, qt6-qtbase-gtk-platformtheme, qt6-qtimageformats, qt6-qtnetworkauth, qt6-qtsvg, sdl3, zlib"
TERMUX_PKG_RECOMMENDS="lwjgl3-3.4.3, openjdk-25 | openjdk-21 | openjdk-17"
TERMUX_PKG_SUGGESTS="lwjgl2, lwjgl3-3.2.1, lwjgl3-3.2.2, lwjgl3-3.3.1, lwjgl3-3.3.2, lwjgl3-3.3.3, lwjgl3-3.3.6, lwjgl3-3.4.1, lwjgl3-3.4.2, prismlauncher-lwjgl-metadata"
# LWJGL is needed as a build dependency in order to generate metadata.
TERMUX_PKG_BUILD_DEPENDS="extra-cmake-modules, lwjgl2, lwjgl3-3.2.1, lwjgl3-3.2.2, lwjgl3-3.3.1, lwjgl3-3.3.2, lwjgl3-3.3.3, lwjgl3-3.3.6, lwjgl3-3.4.1, lwjgl3-3.4.2, lwjgl3-3.4.3, mesa-dev, qt6-qtimageformats-cross-tools, qt6-qtnetworkauth-cross-tools, qt6-qtsvg-cross-tools, tomlplusplus, vulkan-headers"
TERMUX_PKG_UPDATE_TAG_TYPE="latest-release-tag"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_SYSTEM_NAME=Linux
-DLauncher_ENABLE_GAMEMODE=OFF
-DLauncher_QT_VERSION_MAJOR=6
-DENABLE_LTO=OFF
"

termux_step_pre_configure() {
	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]] && ! command -v scdoc &> /dev/null; then
		termux_error_exit <<- EOF
			Could not find scdoc.
			It is required to generate man pages for ${TERMUX_PKG_NAME}.
			Use "pkg i scdoc" to ensure it is installed
		EOF
	fi
}

# For LWJGL metadata generation.
termux_step_post_make_install() {
	sed \
		-e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"${TERMUX_PKG_BUILDER_DIR}/metagen-lwjgl3.sh" > metagen-lwjgl3
	sed \
		-e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"${TERMUX_PKG_BUILDER_DIR}/metagen-lwjgl2.sh" > metagen-lwjgl2
	chmod u+x metagen-lwjgl3
	chmod u+x metagen-lwjgl2
	LWJGL3_DIR="$TERMUX_PREFIX/share/java/lwjgl3"
	LWJGL3_VERSIONS=(3.2.1 3.2.2 3.3.1 3.3.2 3.3.3 3.3.6 3.4.1 3.4.2 3.4.3)
	LWJGL2_DIR="$TERMUX_PREFIX/share/java/lwjgl/2.9.3"
	mkdir -p "$TERMUX_PREFIX/share/PrismLauncher/metadata/2.9.3"
	# Generate LWJGL 2 metadata.
	./metagen-lwjgl2 2.9.3 \
		"$LWJGL2_DIR" \
		"$TERMUX_PREFIX/share/PrismLauncher/metadata/2.9.3"
	# Generate LWJGL 3 metadata.
	for v in "${LWJGL3_VERSIONS[@]}"; do
		mkdir -p "$TERMUX_PREFIX/share/PrismLauncher/metadata/$v"
		./metagen-lwjgl3 $v \
			"$LWJGL3_DIR/$v" \
			"$TERMUX_PREFIX/share/PrismLauncher/metadata/$v"
	done
}

termux_step_create_debscripts() {
	sed \
		-e "s|@TERMUX_PREFIX@|${TERMUX_PREFIX}|g" \
		"${TERMUX_PKG_BUILDER_DIR}/postinst.sh" > postinst
	chmod u+x postinst
}
