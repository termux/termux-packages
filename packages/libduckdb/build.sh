TERMUX_PKG_HOMEPAGE=https://duckdb.org/
TERMUX_PKG_DESCRIPTION="An in-process SQL OLAP database management system"
TERMUX_PKG_LICENSE="MIT"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="2.0.1"
TERMUX_PKG_REVISION=2
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_SRCURL="git+https://github.com/duckdb/duckdb"
TERMUX_PKG_DEPENDS="libc++, openssl"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DBUILD_EXTENSIONS='icu;parquet;json;autocomplete'
-DDUCKDB_EXPLICIT_VERSION=v$TERMUX_PKG_VERSION
"

termux_step_pre_configure() {
	LDFLAGS+=" -llog"

	local _duckdb_arch
	case "$TERMUX_ARCH" in
		aarch64) _duckdb_arch="arm64" ;;
		arm)     _duckdb_arch="arm32" ;;
		x86_64)  _duckdb_arch="amd64" ;;
		i686)    _duckdb_arch="i686" ;;
		*)       termux_error_exit "Unsupported arch: $TERMUX_ARCH" ;;
	esac
	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DDUCKDB_EXPLICIT_PLATFORM=linux_${_duckdb_arch}_android"
}
