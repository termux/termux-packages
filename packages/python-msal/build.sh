TERMUX_PKG_HOMEPAGE="https://github.com/AzureAD/microsoft-authentication-library-for-python"
TERMUX_PKG_DESCRIPTION="Microsoft Authentication Library (MSAL) for Python"
TERMUX_PKG_REPOLOGY_METADATA_CATEGORY="Python"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="Gouranga Das Samrat <gouranga.das.khulna@gmail.com>"
TERMUX_PKG_VERSION="1.40.0"
TERMUX_PKG_SRCURL="https://github.com/AzureAD/microsoft-authentication-library-for-python/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=230f5d26ca9cf6280e54bc2cab0f50bb62d767f6b612c1efcd393b010cbcdd9f
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_DEPENDS="python, python-cryptography, python-pip"
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="wheel"
TERMUX_PKG_PLATFORM_INDEPENDENT=true
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_make_install() {
	# msal caps "cryptography<54", but python-cryptography may be newer. The pip
	# run in the postinst would otherwise backtrack and build an older
	# cryptography from source on the device. msal works fine with it.
	local _meta
	_meta=$(echo "$TERMUX_PREFIX"/lib/python"$TERMUX_PYTHON_VERSION"/site-packages/msal-*.dist-info/METADATA)
	[[ -f "$_meta" ]] || termux_error_exit "msal METADATA not found"

	sed -i -E 's/^(Requires-Dist: cryptography)[[:space:]]*<[0-9.]+,[[:space:]]*(>=[0-9.]+)/\1\2/' "$_meta"
	if grep -qE '^Requires-Dist: cryptography[[:space:]]*<' "$_meta"; then
		termux_error_exit "Failed to relax the cryptography upper bound in msal METADATA"
	fi
}
