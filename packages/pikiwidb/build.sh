TERMUX_PKG_HOMEPAGE=https://github.com/OpenAtomFoundation/pikiwidb
TERMUX_PKG_DESCRIPTION="Redis-Compatible database developed by Qihoo's infrastructure team"
TERMUX_PKG_LICENSE="BSD 3-Clause"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION=3.5.7
TERMUX_PKG_REVISION=1
_REDISCACHE_VERSION=1.0.7
_ROCKSDB_VERSION=8.11.3
TERMUX_PKG_SRCURL=(
	"https://github.com/OpenAtomFoundation/pikiwidb/archive/refs/tags/v${TERMUX_PKG_VERSION}.tar.gz"
	"https://github.com/pikiwidb/rediscache/archive/refs/tags/v${_REDISCACHE_VERSION}.tar.gz"
	"https://github.com/facebook/rocksdb/archive/refs/tags/v${_ROCKSDB_VERSION}.tar.gz"
)
TERMUX_PKG_SHA256=(
	358c82c3eb893e3bd13445ea7f187eabd8029d5a74cee83d22925b1b1fcdc82c
	6d09b5699030e74914da085a10fd6010336572b30894d93e4f024fa67d36f2a8
	3b51d1d907ea13fab430bf052618610994f08cd8ed0b1341c3e89fe02e199f8e
)
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_VERSION_REGEXP='^v\K3\.\d+\.\d+$'
TERMUX_PKG_DEPENDS="abseil-cpp, fmt, gflags, google-glog, libc++, libprotobuf, libsnappy, zlib"
# required during build, but binary does not become linked to them
TERMUX_PKG_BUILD_DEPENDS="gflags-static, googletest, liblz4, zstd"
TERMUX_PKG_CONFLICTS="pika"
TERMUX_PKG_BREAKS="pika"
TERMUX_PKG_REPLACES="pika"
# src/pika_monotonic_time.cc:47:2: error: "Unsupported architecture for Linux"
TERMUX_PKG_EXCLUDED_ARCHES="i686"
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
-DCMAKE_POLICY_VERSION_MINIMUM=3.5
"

termux_step_pre_configure() {
	# build and install rediscache component
	(
	export TERMUX_PKG_SRCDIR+="/rediscache-${_REDISCACHE_VERSION}"
	export TERMUX_PKG_BUILDDIR="$TERMUX_PKG_SRCDIR/build"
	export TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DCMAKE_C_COMPILER_TARGET=$CCTERMUX_HOST_PLATFORM"
	mkdir -p "$TERMUX_PKG_BUILDDIR"
	cd "$TERMUX_PKG_BUILDDIR"
	termux_step_configure
	termux_step_make
	ninja install
	)
	# build and stage bundled rocksdb 8.11.3 (upstream pikiwidb pins 8.x)
	local _rocksdb_prefix="$TERMUX_PKG_TMPDIR/rocksdb-install"
	(
	export TERMUX_PKG_SRCDIR+="/rocksdb-${_ROCKSDB_VERSION}"
	export TERMUX_PKG_BUILDDIR="$TERMUX_PKG_SRCDIR/build"
	export TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
	-DCMAKE_INSTALL_PREFIX=$_rocksdb_prefix
	-DCMAKE_INSTALL_LIBDIR=lib
	-DCMAKE_INSTALL_INCLUDEDIR=include
	-DBUILD_SHARED_LIBS=OFF
	-DROCKSDB_BUILD_SHARED=OFF
	-DFAIL_ON_WARNINGS=OFF
	-DPORTABLE=1
	-DUSE_RTTI=ON
	-DWITH_SNAPPY=ON
	-DWITH_ALL_TESTS=OFF
	-DWITH_BENCHMARK_TOOLS=OFF
	-DWITH_CORE_TOOLS=OFF
	-DWITH_TOOLS=OFF
	-DWITH_TRACE_TOOLS=OFF
	"
	sed -i "s|/tmp/rocksdbtest-|${TERMUX_PREFIX}/tmp/rocksdbtest-|g" "$TERMUX_PKG_SRCDIR/env/fs_posix.cc"
	mkdir -p "$TERMUX_PKG_BUILDDIR"
	cd "$TERMUX_PKG_BUILDDIR"
	termux_step_configure
	termux_step_make
	ninja install
	)
	cd "$TERMUX_PKG_BUILDDIR"

	termux_setup_protobuf
	export PROTOC_PATH="$(dirname $(command -v protoc))"

	CPPFLAGS+=" -DPROTOBUF_USE_DLLS"
	# from PREFIX/lib/cmake/glog/glog-targets.cmake
	CPPFLAGS+=" -DGLOG_USE_GLOG_EXPORT -DGLOG_USE_GFLAGS"
	CPPFLAGS+=" -DHAS_PTHREAD_SETNAME_NP"
	CPPFLAGS+=" -I$_rocksdb_prefix/include -I$_rocksdb_prefix/include/rocksdb -I$TERMUX_PKG_SRCDIR/rocksdb-${_ROCKSDB_VERSION}"

	TERMUX_PKG_EXTRA_CONFIGURE_ARGS+=" -DROCKSDB_LIBRARY=$_rocksdb_prefix/lib/librocksdb.a"
	LDFLAGS=" -L$_rocksdb_prefix/lib $LDFLAGS"
	LDFLAGS+=" $($TERMUX_SCRIPTDIR/packages/libprotobuf/interface_link_libraries.sh)"
}

termux_step_make_install () {
	install -Dm700 -t "$TERMUX_PREFIX/bin" "$TERMUX_PKG_BUILDDIR/pika"
	install -Dm600 -t "$TERMUX_PREFIX/share/pika" "$TERMUX_PKG_SRCDIR/conf/pika.conf"
}
