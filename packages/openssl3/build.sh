TERMUX_PKG_HOMEPAGE=https://www.openssl.org/
TERMUX_PKG_DESCRIPTION="OpenSSL 3.x libraries for programs not yet using OpenSSL 4"
TERMUX_PKG_LICENSE="Apache-2.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_PADDED_PREFIX=true
TERMUX_PKG_VERSION=3.6.5
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL=https://github.com/openssl/openssl/releases/download/openssl-${TERMUX_PKG_VERSION}/openssl-${TERMUX_PKG_VERSION}.tar.gz
TERMUX_PKG_SHA256=a2157c2830efdec3788939b00c9b0638306d3f0bbb76dc4832ee503bb397df98
TERMUX_PKG_AUTO_UPDATE=false
TERMUX_PKG_DEPENDS="ca-certificates, zlib"
TERMUX_PKG_CONFFILES="etc/tls-3/openssl.cnf"
TERMUX_PKG_REPLACES="openssl (<< 1:4.1.1)"
TERMUX_PKG_BUILD_IN_SRC=true

termux_step_configure() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == 'true' ]]; then
		termux_error_exit "Package '$TERMUX_PKG_NAME' is not safe for on-device builds."
	fi

	CFLAGS+=" -DNO_SYSLOG"

	sed -i "s@TERMUX_CFLAGS@$CFLAGS@g" Configure

	local TERMUX_OPENSSL_PLATFORM="android-${TERMUX_ARCH}"
	case "$TERMUX_ARCH" in
		"arm"|"x86_64");;
		"aarch64") TERMUX_OPENSSL_PLATFORM="android-arm64";;
		"i686") TERMUX_OPENSSL_PLATFORM="android-x86";;
		*) termux_error_exit "Unsupported architecture: '$TERMUX_ARCH'"
	esac

	./Configure "$TERMUX_OPENSSL_PLATFORM" \
		--prefix="$TERMUX_PREFIX" \
		--libdir=lib/openssl-3 \
		--openssldir="$TERMUX_PREFIX/etc/tls-3" \
		shared \
		zlib-dynamic \
		no-ssl \
		no-hw \
		no-srp \
		no-tests \
		enable-tls1_3
}

termux_step_make() {
	make depend
	make -j"$TERMUX_PKG_MAKE_PROCESSES" all \
		ENGINESDIR="$TERMUX_PREFIX/lib/engines-3" \
		MODULESDIR="$TERMUX_PREFIX/lib/ossl-modules-3"
}

termux_step_make_install() {
	local _stage="$TERMUX_PKG_TMPDIR/stage" _file
	local _libdir="$TERMUX_PREFIX/lib/openssl-3" _includedir="$TERMUX_PREFIX/include/openssl-3"
	make -j1 install_sw DESTDIR="$_stage" \
		ENGINESDIR="$TERMUX_PREFIX/lib/engines-3" \
		MODULESDIR="$TERMUX_PREFIX/lib/ossl-modules-3"
	for _file in "$_stage$TERMUX_PREFIX"/lib/{engines-3,ossl-modules-3}/*.so; do
		install -Dm600 "$_file" "${_file#"$_stage"}"
	done

	mkdir -p "$_libdir" "$_includedir"
	cp -r "$_stage$_libdir"/{cmake,pkgconfig} "$_libdir/"
	cp -r "$_stage$TERMUX_PREFIX/include/openssl" "$_includedir/"
	for _file in libcrypto libssl; do
		install -Dm600 "$_stage$_libdir/$_file.so.3" "$TERMUX_PREFIX/lib/$_file.so.3"
		ln -sf "../$_file.so.3" "$_libdir/$_file.so"
	done
	sed -i 's|/include[[:blank:]]*$|/include/openssl-3|' "$_libdir"/pkgconfig/*.pc
	sed -i 's|/include"|/include/openssl-3"|' "$_libdir/cmake/OpenSSL/OpenSSLConfig.cmake"

	mkdir -p "$TERMUX_PREFIX/etc/tls-3"
	cp apps/openssl.cnf "$TERMUX_PREFIX/etc/tls-3/openssl.cnf"
	ln -sf ../tls/cert.pem "$TERMUX_PREFIX/etc/tls-3/cert.pem"
	ln -sfn ../tls/certs "$TERMUX_PREFIX/etc/tls-3/certs"
}
