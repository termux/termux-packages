TERMUX_PKG_HOMEPAGE="https://ocaml.org/"
TERMUX_PKG_DESCRIPTION="Industrial strength programming language with an emphasis on expressive types and safety"
TERMUX_PKG_LICENSE="LGPL-2.1"
TERMUX_PKG_MAINTAINER="@SjnExe"
TERMUX_PKG_VERSION="5.5.2"
TERMUX_PKG_SRCURL="https://github.com/ocaml/ocaml/releases/download/${TERMUX_PKG_VERSION}/ocaml-${TERMUX_PKG_VERSION}.tar.gz"
TERMUX_PKG_SHA256=bb3ffef5e4fce4f04915b9f254f570663311e1f227fd669aa87a5ef7de9a1523
TERMUX_PKG_SUGGESTS="clang"
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_NO_STATICSPLIT=true
TERMUX_PKG_EXTRA_CONFIGURE_ARGS="
--disable-ocamldoc
--without-zstd
ac_cv_func_getentropy=no
ac_cv_func_getlogin_r=no
"

termux_step_configure() {
	export AS="$CC -c"
	export ASPP="$CC -c"
	export PARTIALLD="ld -r"
	LDFLAGS+=" -lm"

	if [[ "$TERMUX_ON_DEVICE_BUILD" != "true" ]]; then
		# Skip on-device to avoid a bootstrap error when ocaml is not yet installed.
		termux_setup_ocaml --host-only
		# Do not use termux_step_configure_autotools: it adds --host=$TERMUX_HOST_PLATFORM,
		# which makes host == target and disables OCaml's crossopt target.
		TERMUX_PKG_EXTRA_CONFIGURE_ARGS+="
		--target=$TERMUX_HOST_PLATFORM
		TARGET_LIBDIR=$TERMUX_PREFIX/lib/ocaml
		"
	fi

	# shellcheck disable=SC2086 # TERMUX_PKG_EXTRA_CONFIGURE_ARGS is a whitespace-separated list
	"$TERMUX_PKG_SRCDIR/configure" \
		--prefix="$TERMUX_PREFIX" \
		--mandir="$TERMUX_PREFIX/share/man" \
		$TERMUX_PKG_EXTRA_CONFIGURE_ARGS
}

termux_step_make() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		make -j"$TERMUX_PKG_MAKE_PROCESSES"
		return
	fi

	make crossopt -j"$TERMUX_PKG_MAKE_PROCESSES"

	# Save the host cross-compiler so we can compile target .opt binaries with it
	cp ocamlopt.opt ocamlopt.cross

	# Set HOST to TARGET so target compilers, runtime, and Makefile.config report native host
	local target_triplet host_triplet
	target_triplet=$(sed -n 's/^TARGET=//p' Makefile.config)
	host_triplet=$(sed -n 's/^HOST=//p' Makefile.config)
	sed -i "s/^HOST=.*/HOST=${target_triplet}/" Makefile.config
	if [[ -n "$host_triplet" && "$host_triplet" != "$target_triplet" ]]; then
		grep -rlF "$host_triplet" utils/ | xargs -r sed -i "s|${host_triplet}|${target_triplet}|g"
	fi
	# Remove host-built config modules, compilerlibs, runtime, and static libs so they
	# are regenerated with the updated target HOST triplet before building target binaries
	rm -f utils/config*.cm* utils/config*.o compilerlibs/ocamlcommon.cm* compilerlibs/ocamlcommon.a \
		runtime/build_config.h runtime/*.o runtime/*.a runtime/*.so \
		runtime/ocamlrun runtime/ocamlrund runtime/ocamlruni \
		stdlib/libcamlrun.a stdlib/libasmrun.a
	make -j"$TERMUX_PKG_MAKE_PROCESSES" runtime-all runtime-allopt stdlib/libcamlrun.a stdlib/libasmrun.a

	# Rebuild native .opt binaries for the target architecture
	rm -f driver/main.cmx driver/optmain.cmx lex/*.cmx \
		tools/ocamldep.cmx tools/ocamlobjinfo.cmx \
		ocamlc.opt ocamlopt.opt lex/ocamllex.opt \
		tools/ocamldep.opt tools/ocamlobjinfo.opt
	make -j"$TERMUX_PKG_MAKE_PROCESSES" \
		ocamlc.opt ocamlopt.opt lex/ocamllex.opt tools-allopt.opt \
		OCAMLRUN=ocamlrun NEW_OCAMLRUN=ocamlrun \
		BOOT_OCAMLLEX=ocamllex OCAMLYACC=ocamlyacc \
		BINDIR="$TERMUX_PREFIX/bin" \
		CAMLC=ocamlc \
		CAMLOPT="$PWD/ocamlopt.cross -nostdlib -I $PWD/stdlib -I $PWD/otherlibs/dynlink"

	# Rebuild bytecode binaries with the target ocamlrun launcher path
	rm -f ocamlc ocamlopt ocaml lex/ocamllex \
		tools/ocamldep tools/ocamlobjinfo tools/ocamlcp \
		tools/ocamlcmt tools/ocamlmklib tools/ocamlmktop \
		tools/ocamloptp tools/ocamlprof
	make -j"$TERMUX_PKG_MAKE_PROCESSES" \
		ocamlc ocamlopt ocaml lex/ocamllex tools-all \
		OCAMLRUN=ocamlrun NEW_OCAMLRUN=ocamlrun \
		BOOT_OCAMLLEX=ocamllex OCAMLYACC=ocamlyacc \
		BINDIR="$TERMUX_PREFIX/bin" \
		CAMLC=ocamlc
}

termux_step_make_install() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		make install
		return
	fi

	# Avoid `make installcross` which overwrites lex/ocamllex.opt with a symlink to host ocamllex
	for f in tools/profiling.o toplevel/topstart.o; do
		[[ -e "$f" ]] || touch "$f"
	done
	make install build_ocamldoc=false WITH_DEBUGGER= OCAMLRUN=ocamlrun
	printf '%s\n%s\n' "$TERMUX_PREFIX/lib/ocaml/stublibs" "$TERMUX_PREFIX/lib/ocaml" \
		> "$TERMUX_PREFIX/lib/ocaml/ld.conf"
}
