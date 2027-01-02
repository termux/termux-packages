TERMUX_PKG_HOMEPAGE="https://haxe.org"
TERMUX_PKG_DESCRIPTION="Open source high-level strictly-typed programming language with a fast optimizing cross-compiler"
TERMUX_PKG_LICENSE="GPL-2.0"
TERMUX_PKG_MAINTAINER="@CosmyBeyondStars"
TERMUX_PKG_VERSION="4.3.7"
TERMUX_PKG_GIT_BRANCH="${TERMUX_PKG_VERSION}"
# Has submodules. Must be cloned from Git.
TERMUX_PKG_SRCURL="git+https://github.com/HaxeFoundation/haxe"
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_UPDATE_TAG_TYPE="latest-release-tag"
# OCaml is not supported for 32-bit architectures.
TERMUX_PKG_EXCLUDED_ARCHES="arm, i686"
TERMUX_PKG_DEPENDS="libuv, mbedtls, neko, pcre2, zlib"
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_HOSTBUILD=true

termux_step_host_build() {
	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		return
	fi
	termux_setup_cmake
	termux_setup_ninja

	local _neko_version="2.4.1" # Each package has an isolated $TERMUX_PKG_HOSTBUILD_DIR.
	local _neko_sha256="702282028190dffa2078b00cca515b8e2ba889186a221df2226d2b6deb3ffaca"
	local _neko_archive="${TERMUX_PKG_CACHEDIR}/neko-${_neko_version}.tar.gz"
	termux_download \
		"https://github.com/HaxeFoundation/neko/archive/refs/tags/v${_neko_version//./-}.tar.gz" \
		"$_neko_archive" \
		"$_neko_sha256"
	rm -rf neko-src neko-build
	mkdir -p neko-src neko-build
	tar -xf "$_neko_archive" -C neko-src --strip-components=1
	cmake -GNinja -S neko-src -B neko-build \
		-DCMAKE_BUILD_TYPE=Release \
		-DSTATIC_DEPS=BoehmGC \
		-DWITH_APACHE=OFF \
		-DWITH_MYSQL=OFF \
		-DWITH_SQLITE=OFF \
		-DWITH_SSL=OFF \
		-DWITH_UI=OFF \
		-DWITH_REGEXP=OFF \
		-DRUN_LDCONFIG=OFF
	ninja -C neko-build -j"$TERMUX_PKG_MAKE_PROCESSES"

	# Build host pcre2 (required by camlp5 8.05+ via opam pcre2 binding).
	local _pcre2_version="10.47"
	local _pcre2_sha256="c08ae2388ef333e8403e670ad70c0a11f1eed021fd88308d7e02f596fcd9dc16"
	local _pcre2_archive="${TERMUX_PKG_CACHEDIR}/pcre2-${_pcre2_version}.tar.gz"
	termux_download \
		"https://github.com/PCRE2Project/pcre2/releases/download/pcre2-${_pcre2_version}/pcre2-${_pcre2_version}.tar.gz" \
		"$_pcre2_archive" \
		"$_pcre2_sha256"
	rm -rf pcre2-src pcre2-build
	mkdir -p pcre2-src pcre2-build
	tar -xf "$_pcre2_archive" -C pcre2-src --strip-components=1
	cmake -GNinja -S pcre2-src -B pcre2-build \
		-DCMAKE_BUILD_TYPE=Release \
		-DCMAKE_INSTALL_PREFIX="$TERMUX_PKG_HOSTBUILD_DIR/host-pcre2" \
		-DBUILD_SHARED_LIBS=OFF \
		-DCMAKE_POSITION_INDEPENDENT_CODE=ON \
		-DPCRE2_BUILD_TESTS=OFF \
		-DPCRE2_BUILD_PCRE2GREP=OFF
	ninja -C pcre2-build -j"$TERMUX_PKG_MAKE_PROCESSES"
	cmake --install pcre2-build

	# Prebuilt host haxe binary (used only to compile haxelib client.hxml to run.n).
	# Kept pinned independently of TERMUX_PKG_VERSION so auto-update does not break the checksum.
	local _host_haxe_version="4.3.7"
	local _host_haxe_sha256="a156b3d039daa572f1f9329870ee753e3c39b7514fe8c818069323579659acca"
	local _host_haxe_archive="${TERMUX_PKG_CACHEDIR}/haxe-${_host_haxe_version}-linux64.tar.gz"
	termux_download \
		"https://github.com/HaxeFoundation/haxe/releases/download/${_host_haxe_version}/haxe-${_host_haxe_version}-linux64.tar.gz" \
		"$_host_haxe_archive" \
		"$_host_haxe_sha256"
	rm -rf host-haxe
	mkdir -p host-haxe
	tar -xf "$_host_haxe_archive" -C host-haxe --strip-components=1
}

termux_step_pre_configure() {
	sed -i \
		-e "s|\"/etc/.haxelib\"|\"${TERMUX_PREFIX}/etc/.haxelib\"|g" \
		-e "s|\"/usr/share/haxe\"|\"${TERMUX_PREFIX}/share/haxe\"|g" \
		-e "s|'/usr/share/haxe/|'${TERMUX_PREFIX}/share/haxe/|g" \
		-e "s|'/usr/lib/haxe/|'${TERMUX_PREFIX}/lib/haxe/|g" \
		extra/haxelib_src/src/haxelib/client/Main.hx
	sed -i \
		-e "s|\"/etc/.haxelib\"|\"${TERMUX_PREFIX}/etc/.haxelib\"|g" \
		-e "s|\"/usr/lib/haxe/\"|\"${TERMUX_PREFIX}/lib/haxe/\"|g" \
		extra/haxelib_src/src/legacyhaxelib/Main.hx

	export OPAMROOT="$TERMUX_PKG_TMPDIR/opam"
	termux_setup_ocaml
	termux_setup_opam

	if [[ "$TERMUX_ON_DEVICE_BUILD" != "true" ]]; then
		export PATH="$TERMUX_PKG_HOSTBUILD_DIR/neko-build/bin:$PATH"
		(
			# termux_step_setup_variables.sh exports prefix/PREFIX=${TERMUX_PREFIX}, which breaks
			# opam packages whose Makefiles expand $(prefix)$(OCAML_SITELIB) during install.
			unset DESTDIR prefix PREFIX CC CXX CFLAGS CXXFLAGS LDFLAGS CPPFLAGS AR RANLIB STRIP PKG_CONFIG_LIBDIR
			export PKG_CONFIG_PATH="$TERMUX_PKG_HOSTBUILD_DIR/host-pcre2/lib/pkgconfig"
			opam switch create ocaml-system ocaml-system --yes
			eval "$(opam env)"
			opam install --yes --no-depexts dune ocamlfind
			opam install --yes --no-depexts pcre2
			eval "$(opam env)"
			export CAML_LD_LIBRARY_PATH
			CAML_LD_LIBRARY_PATH="$(opam var lib)/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"
			opam install --yes --no-depexts sedlex dune-configurator extlib camlp5 ctypes.0.24.0
			# Append host opam lib path so Dune's native context keeps finding host packages.
			local _host_opam_lib
			_host_opam_lib="$(opam var lib)"
			if ! grep -qF "path = \"${_host_opam_lib}\"" "$TERMUX_OCAML_FINDLIB_CONF"; then
				printf 'path = "%s"\n' "$_host_opam_lib" >> "$TERMUX_OCAML_FINDLIB_CONF"
			fi
		)
	else
		(
			unset DESTDIR prefix PREFIX
			export LUV_USE_SYSTEM_LIBUV=yes
			opam init --yes --disable-sandboxing --no-setup --compiler=ocaml-system
			eval "$(opam env)"
			# Android's seccomp filter kills SYS_landlock_create_ruleset with SIGSYS.
			local _dune_dir="$TERMUX_PKG_TMPDIR/dune-android"
			rm -rf "$_dune_dir"
			opam source dune --dir="$_dune_dir"
			sed -i 's/^#if defined(__linux__) && defined(DUNE_SPAWN_HAS_LINUX_LANDLOCK_H)/#if defined(__linux__) \&\& !defined(__ANDROID__) \&\& defined(DUNE_SPAWN_HAS_LINUX_LANDLOCK_H)/' \
				"$_dune_dir/otherlibs/stdune/src/spawn_stubs.c"
			opam pin add --yes dune "$_dune_dir" --kind=path
			opam install --yes --no-depexts pcre2
			eval "$(opam env)"
			export CAML_LD_LIBRARY_PATH
			CAML_LD_LIBRARY_PATH="$(opam var lib)/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"
			sed -i 's/ & < "3\.16"//' haxe.opam
			opam install --yes --no-depexts . --deps-only
		)
	fi
}

termux_step_configure() {
	:
}

termux_step_make() {
	local _target_cc="$CC"
	local _target_cxx="$CXX"
	local _target_ar="$AR"
	local _target_ranlib="$RANLIB"
	local _target_cflags="$CFLAGS"
	local _target_ldflags="$LDFLAGS"

	if [[ "$TERMUX_ON_DEVICE_BUILD" == "true" ]]; then
		(
			unset DESTDIR prefix PREFIX
			eval "$(opam env)"
			dune build --workspace dune-workspace.dev src-prebuild/prebuild.exe
			_build/default/src-prebuild/prebuild.exe version 0 release "$TERMUX_PKG_VERSION" > src/compiler/version.ml
			_build/default/src-prebuild/prebuild.exe libparams \
				-cclib -L"$TERMUX_PREFIX/lib" \
				-cclib -lpcre2-8 -cclib -lz -cclib -lmbedtls -cclib -lmbedx509 -cclib -lmbedcrypto -cclib -luv \
				> lib.sexp
			dune build --workspace dune-workspace.dev --profile=release -j"$TERMUX_PKG_MAKE_PROCESSES" _build/default/src/haxe.exe
			cp -f _build/default/src/haxe.exe ./haxe
		)
		(
			cd "$TERMUX_PKG_SRCDIR/extra/haxelib_src"
			HAXE_STD_PATH="$TERMUX_PKG_SRCDIR/std" "$TERMUX_PKG_SRCDIR/haxe" client.hxml
			nekotools boot -c run.n
		)
		# shellcheck disable=SC2086 # _target_cflags/_target_ldflags are word-split flags
		"$_target_cc" $_target_cflags $_target_ldflags -I"$TERMUX_PREFIX/include" \
			"$TERMUX_PKG_SRCDIR/extra/haxelib_src/run.c" \
			-o ./haxelib -L"$TERMUX_PREFIX/lib" -lneko
		return
	fi

	# 1. Build prebuild.exe on host to generate lib.sexp and version.ml.
	(
		unset DESTDIR prefix PREFIX CC CXX CFLAGS CXXFLAGS LDFLAGS CPPFLAGS AR RANLIB STRIP PKG_CONFIG_PATH PKG_CONFIG_LIBDIR
		eval "$(opam env)"
		dune build --workspace dune-workspace.dev src-prebuild/prebuild.exe
		_build/default/src-prebuild/prebuild.exe version 0 release "$TERMUX_PKG_VERSION" > src/compiler/version.ml
	)

	# 2. Cross-compile haxe OCaml library deps for Android target using dune -x android.
	export OCAMLFIND_CONF="$TERMUX_OCAML_FINDLIB_CONF"
	export CC="$TERMUX_OCAML_CROSS_BIN/ocaml-cc"
	export CXX="$_target_cxx"
	export AR="$_target_ar"
	export RANLIB="$_target_ranlib"

	eval "$(opam env)"
	export CAML_LD_LIBRARY_PATH
	CAML_LD_LIBRARY_PATH="$(opam var lib)/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"

	local _deps_dir="$TERMUX_PKG_TMPDIR/haxe-deps-src"
	mkdir -p "$_deps_dir"
	local _pkg _name
	for _pkg in seq.0.3.1 stdlib-shims camlp-streams xml-light extlib ptmap sha integers ctypes.0.24.0 luv.0.5.13 gen sedlex; do
		_name="${_pkg%%.*}"
		rm -rf "${_deps_dir:?}/${_name}"
		opam source "$_pkg" --dir="${_deps_dir}/${_name}"
	done

	# Build only the sedlex target runtime library (sedlex.ppx runs on host and pulls in ppxlib).
	rm -rf "${_deps_dir}/sedlex/src/syntax" \
		"${_deps_dir}/sedlex/src/compiler" \
		"${_deps_dir}/sedlex/src/generator" \
		"${_deps_dir}/sedlex/test" \
		"${_deps_dir}/sedlex/examples"
	cat > "${_deps_dir}/sedlex/dune-project" <<-EOF
		(lang dune 3.0)
		(package (name sedlex))
	EOF

	export PKG_CONFIG_PATH="$TERMUX_PREFIX/lib/pkgconfig"
	export LUV_USE_SYSTEM_LIBUV=yes
	local _d
	for _name in seq stdlib-shims camlp-streams xml-light extlib ptmap sha integers ctypes luv gen sedlex; do
		(
			cd "${_deps_dir}/${_name}"
			if [[ "$_name" == "luv" ]]; then
				# Cross-link against system libuv and fix callback constness for clang.
				awk -v pfx="$TERMUX_PREFIX" '
					/"-luv"/ {
						print "    (if Filename.basename (List.assoc \"standard_library\" Jbuild_plugin.V1.ocamlc_config) = \"cross-lib\" then \"-L" pfx "/lib -luv\" else \"\"),"
						getline; print "    \"(include_dirs vendor/libuv/include)\","
						getline; print "    \"-I vendor/libuv/include\","
						next
					}
					{ print }
				' src/c/dune > src/c/dune.tmp && mv src/c/dune.tmp src/c/dune
				sed -i 's|int status, char \*hostname, char \*service|int status, const char *hostname, const char *service|' src/c/helpers.h src/c/helpers.c
			fi
			if [[ "$_name" == "ctypes" ]]; then
				dune build --profile=release --only-packages ctypes -x android -j"$TERMUX_PKG_MAKE_PROCESSES" @_build/default.android/install
				rm -rf "$TERMUX_OCAML_CROSS_LIB/ctypes"
				cp -RL _build/install/default.android/lib/ctypes "$TERMUX_OCAML_CROSS_LIB/"
			else
				dune build --profile=release -x android -j"$TERMUX_PKG_MAKE_PROCESSES" @_build/default.android/install
				for _d in _build/install/default.android/lib/*; do
					[ -d "$_d" ] || continue
					rm -rf "${TERMUX_OCAML_CROSS_LIB:?}/${_d##*/}"
					cp -RL "$_d" "$TERMUX_OCAML_CROSS_LIB/"
				done
			fi
		)
	done

	# Build standalone host sedlex.ppx driver (runs natively on host during cross-compilation).
	(
		unset OCAMLFIND_CONF DESTDIR prefix PREFIX CC CXX CFLAGS CXXFLAGS LDFLAGS CPPFLAGS AR RANLIB STRIP PKG_CONFIG_PATH PKG_CONFIG_LIBDIR
		eval "$(opam env)"
		local _ppx_dir="$TERMUX_PKG_TMPDIR/sedlex-ppx-driver"
		mkdir -p "$_ppx_dir"
		cd "$_ppx_dir"
		printf '(lang dune 3.0)\n' > dune-project
		printf '(executable (name driver) (libraries sedlex.ppx ppxlib))\n' > dune
		printf 'let () = Ppxlib.Driver.standalone ()\n' > driver.ml
		dune build --profile=release -j"$TERMUX_PKG_MAKE_PROCESSES" driver.exe
		cp -f _build/default/driver.exe "$TERMUX_PKG_HOSTBUILD_DIR/sedlex-ppx"
	)
	chmod 755 "$TERMUX_PKG_HOSTBUILD_DIR/sedlex-ppx"

	# Point Haxe's two sedlex.ppx sites at the host standalone driver and explicit target sedlex lib.
	sed -i \
		-e "s|(pps sedlex.ppx)|(action (run ${TERMUX_PKG_HOSTBUILD_DIR}/sedlex-ppx %{input-file}))|" \
		-e "s|^\([[:space:]]*\)luv$|\1luv sedlex|" \
		src/dune
	sed -i \
		-e "s|(preprocess (pps sedlex.ppx))|(preprocess (action (run ${TERMUX_PKG_HOSTBUILD_DIR}/sedlex-ppx %{input-file})))\n\t(libraries sedlex)|" \
		libs/json/dune

	# 3. Cross-compile target haxe binary.
	_build/default/src-prebuild/prebuild.exe libparams \
		-cclib -L"$TERMUX_PREFIX/lib" \
		-cclib -lpcre2-8 -cclib -lz -cclib -lmbedtls -cclib -lmbedx509 -cclib -lmbedcrypto -cclib -luv \
		> lib.sexp
	dune build --workspace dune-workspace.dev --profile=release -x android -j"$TERMUX_PKG_MAKE_PROCESSES" _build/default.android/src/haxe.exe
	cp -f _build/default.android/src/haxe.exe ./haxe

	# 4. Build haxelib bytecode using host haxe + host nekotools, then link run.c for target.
	(
		cd "$TERMUX_PKG_SRCDIR/extra/haxelib_src"
		HAXE_STD_PATH="$TERMUX_PKG_SRCDIR/std" "$TERMUX_PKG_HOSTBUILD_DIR/host-haxe/haxe" client.hxml
		NEKOPATH="$TERMUX_PKG_HOSTBUILD_DIR/neko-build/bin" "$TERMUX_PKG_HOSTBUILD_DIR/neko-build/bin/nekotools" boot -c run.n
	)
	# shellcheck disable=SC2086 # _target_cflags/_target_ldflags are word-split flags
	"$_target_cc" $_target_cflags $_target_ldflags -I"$TERMUX_PREFIX/include" \
		"$TERMUX_PKG_SRCDIR/extra/haxelib_src/run.c" \
		-o ./haxelib -L"$TERMUX_PREFIX/lib" -lneko
}

termux_step_make_install() {
	install -Dm755 ./haxe "$TERMUX_PREFIX/bin/haxe"
	install -Dm755 ./haxelib "$TERMUX_PREFIX/bin/haxelib"
	mkdir -p "$TERMUX_PREFIX/share/haxe/std"
	cp -R std/* "$TERMUX_PREFIX/share/haxe/std/"
}
