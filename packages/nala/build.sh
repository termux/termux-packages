TERMUX_PKG_HOMEPAGE=https://gitlab.com/volian/nala
TERMUX_PKG_DESCRIPTION="Commandline frontend for the apt package manager"
TERMUX_PKG_LICENSE="GPL-3.0"
TERMUX_PKG_MAINTAINER="@termux"
TERMUX_PKG_VERSION="0.18.6"
TERMUX_PKG_REVISION=1
TERMUX_PKG_SRCURL="https://gitlab.com/volian/nala/-/archive/v${TERMUX_PKG_VERSION}/nala-v${TERMUX_PKG_VERSION}.tar.bz2"
TERMUX_PKG_SHA256=7d5503a6aa9bc0c267f79f921fbb3937484687f68c168fe76421b763d6e56c8f
TERMUX_PKG_REPOLOGY_METADATA_VERSION="${TERMUX_PKG_VERSION%%-*}"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="newest-tag"
TERMUX_PKG_DEPENDS="apt (>= 3.0.0), ca-certificates, openssl"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_RM_AFTER_INSTALL="var/log"

termux_step_pre_configure() {
	termux_setup_rust

	export CXXFLAGS_${CARGO_TARGET_NAME//-/_}="${CPPFLAGS} ${CXXFLAGS}"
	export CXXFLAGS+=" ${CPPFLAGS}"

	export OPENSSL_INCLUDE_DIR="$TERMUX_PREFIX/include"
	export OPENSSL_LIB_DIR="$TERMUX_PREFIX/lib"
	export OPENSSL_NO_VENDOR=1
}

termux_step_make() {
	cargo build --jobs $TERMUX_PKG_MAKE_PROCESSES --target $CARGO_TARGET_NAME --release $TERMUX_PKG_EXTRA_CONFIGURE_ARGS
}

termux_step_make_install() {
	install -Dm755 -t "$TERMUX_PREFIX"/bin "target/${CARGO_TARGET_NAME}/release/nala"
}

termux_step_post_make_install() {
	find target -path '*/out/*.8' -exec install -Dm644 -t "$TERMUX_PREFIX"/share/man/man8/ {} +

	install -Dm644 -t "$TERMUX_PREFIX"/etc/nala nala.conf
	install -Dm644 debian/nala.fish "$TERMUX_PREFIX"/share/fish/vendor_completions.d/nala.fish
	install -Dm644 debian/nala.bash-completion "$TERMUX_PREFIX"/share/bash-completion/completions/nala
	install -Dm644 debian/_nala "$TERMUX_PREFIX"/share/zsh/site-functions/_nala
}

termux_step_create_debscripts() {
	cat <<- EOF > ./postinst
	#!$TERMUX_PREFIX/bin/sh
	mkdir -p $TERMUX_PREFIX/var/lib/nala
	mkdir -p $TERMUX_PREFIX/var/log/nala
	mkdir -p $TERMUX_PREFIX/var/lock
	EOF
}
