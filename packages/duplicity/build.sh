TERMUX_PKG_HOMEPAGE="https://duplicity.gitlab.io/"
TERMUX_PKG_DESCRIPTION="Encrypted bandwidth-efficient backup using the rsync algorithm"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@SjnExe"
TERMUX_PKG_VERSION="3.2.2"
TERMUX_PKG_SRCURL="https://files.pythonhosted.org/packages/48/af/f7790e2222213629076c3dc608f8b1175939cdbe0b78cabb818ef1b6d99d/duplicity-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=2ab85e429c72d2398f6b7627b8e2b99026bcd5c909749c15085fc569777a2861
TERMUX_PKG_DEPENDS="gnupg, librsync, python, python-pip"
TERMUX_PKG_SUGGESTS="lftp, ncftp, openssh, rsync"
TERMUX_PKG_PYTHON_COMMON_BUILD_DEPS="build, setuptools, setuptools-gettext, wheel"
TERMUX_PKG_PYTHON_TARGET_DEPS="'fasteners>=0.19', httplib2, pysocks, requests, requests-oauthlib"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_post_get_source() {
	# Upstream requirements.txt lists all optional cloud backend SDKs
	# (including gdata-python3 -> lxml) as mandatory dependencies.
	# Keep only core runtime dependencies; users can pip-install extras as needed.
	cat > "$TERMUX_PKG_SRCDIR/requirements.txt" <<-EOF
		fasteners>=0.19
		httplib2
		pysocks
		requests
		requests-oauthlib
	EOF
}

termux_step_make_install() {
	LIBRSYNC_DIR="$TERMUX_PREFIX" \
		cross-pip install --no-deps --prefix="$TERMUX_PREFIX" "$TERMUX_PKG_SRCDIR"
}
