# shellcheck shell=bash

termux_setup_ocaml() {
	local host_only=false
	if [[ "${1:-}" == "--host-only" ]]; then
		host_only=true
	fi

	# shellcheck source=/dev/null
	TERMUX_OCAML_VERSION="$(. "${TERMUX_SCRIPTDIR}/packages/ocaml/build.sh"; echo "${TERMUX_PKG_VERSION}")"
	local ocaml_sha256
	# shellcheck source=/dev/null
	ocaml_sha256="$(. "${TERMUX_SCRIPTDIR}/packages/ocaml/build.sh"; echo "${TERMUX_PKG_SHA256}")"
	export TERMUX_OCAML_VERSION

	if [[ "${TERMUX_ON_DEVICE_BUILD}" == "true" ]]; then
		local ocaml_install_command=""
		case "$TERMUX_APP_PACKAGE_MANAGER" in
			"apt")
				if [[ "$(dpkg-query -W -f '${db:Status-Status}\n' ocaml 2>/dev/null)" != "installed" ]]; then
					ocaml_install_command="apt update && apt install ocaml"
				fi
				;;
			"pacman")
				if ! pacman -Q ocaml 2>/dev/null; then
					ocaml_install_command="pacman -Syu ocaml"
				fi
				;;
		esac
		if (( ${#ocaml_install_command} )); then
			echo "Package 'ocaml' is not installed."
			echo "You can install it with"
			echo
			echo "  pkg install ocaml"
			echo
			echo "  $ocaml_install_command"
			echo
			exit 1
		fi
		return
	fi

	local ocaml_url="https://github.com/ocaml/ocaml/releases/download/${TERMUX_OCAML_VERSION}/ocaml-${TERMUX_OCAML_VERSION}.tar.gz"
	local ocaml_tarball="${TERMUX_PKG_CACHEDIR}/ocaml-${TERMUX_OCAML_VERSION}.tar.gz"
	local ocaml_src_tmp="${TERMUX_PKG_TMPDIR}/ocaml-src-${TERMUX_OCAML_VERSION}"
	TERMUX_OCAML_HOST_DIR="${TERMUX_COMMON_CACHEDIR}/ocaml-host-${TERMUX_OCAML_VERSION}"
	export TERMUX_OCAML_HOST_DIR

	if [[ ! -x "${TERMUX_OCAML_HOST_DIR}/bin/ocamlc" || ! -x "${TERMUX_OCAML_HOST_DIR}/bin/ocamlopt" ]]; then
		echo "termux_setup_ocaml: building host OCaml ${TERMUX_OCAML_VERSION}"
		termux_download "${ocaml_url}" "${ocaml_tarball}" "${ocaml_sha256}"
		rm -rf "${ocaml_src_tmp}" "${TERMUX_OCAML_HOST_DIR}"
		mkdir -p "${ocaml_src_tmp}"
		tar -xf "${ocaml_tarball}" -C "${ocaml_src_tmp}" --strip-components=1
		(
			cd "${ocaml_src_tmp}"
			unset DESTDIR CC CXX CFLAGS CXXFLAGS CPPFLAGS LDFLAGS AR RANLIB STRIP AS ASPP PKG_CONFIG_PATH PKG_CONFIG_LIBDIR
			./configure \
				--prefix="${TERMUX_OCAML_HOST_DIR}" \
				--disable-ocamldoc \
				--without-zstd
			make -j"${TERMUX_PKG_MAKE_PROCESSES}"
			make install
		)
	else
		echo "termux_setup_ocaml: reusing cached host OCaml ${TERMUX_OCAML_VERSION}"
	fi

	export PATH="${TERMUX_OCAML_HOST_DIR}/bin:${PATH}"

	if [[ "${host_only}" == "true" ]]; then
		return
	fi

	case "${TERMUX_ARCH}" in
		aarch64 | x86_64) ;;
		*) termux_error_exit "termux_setup_ocaml: unsupported arch: ${TERMUX_ARCH}" ;;
	esac

	local cross_cache="${TERMUX_COMMON_CACHEDIR}/ocaml-cross-${TERMUX_OCAML_VERSION}-${TERMUX_ARCH}"
	local cc_wrapper="${cross_cache}/ocaml-cc"
	TERMUX_OCAML_CROSS_DIR="${TERMUX_PKG_TMPDIR}/ocaml-cross"
	TERMUX_OCAML_CROSS_BIN="${TERMUX_OCAML_CROSS_DIR}/cross-bin"
	TERMUX_OCAML_CROSS_LIB="${TERMUX_OCAML_CROSS_DIR}/cross-lib"
	TERMUX_OCAML_FINDLIB_CONF="${TERMUX_OCAML_CROSS_DIR}/findlib.conf"
	export TERMUX_OCAML_CROSS_DIR TERMUX_OCAML_CROSS_BIN TERMUX_OCAML_CROSS_LIB TERMUX_OCAML_FINDLIB_CONF

	local orig_cc="${CC}"
	if [[ ! -f "${cross_cache}/.complete" || ! -x "${cross_cache}/cross-bin/ocamlc.opt" || ! -f "${cross_cache}/cross-lib/Makefile.config" ]]; then
		echo "termux_setup_ocaml: building cross OCaml ${TERMUX_OCAML_VERSION} (${TERMUX_ARCH})"
		if [[ ! -d "${ocaml_src_tmp}/stdlib" ]]; then
			termux_download "${ocaml_url}" "${ocaml_tarball}" "${ocaml_sha256}"
			rm -rf "${ocaml_src_tmp}"
			mkdir -p "${ocaml_src_tmp}"
			tar -xf "${ocaml_tarball}" -C "${ocaml_src_tmp}" --strip-components=1
		fi

		local cross_src="${TERMUX_PKG_TMPDIR}/ocaml-cross-src-${TERMUX_OCAML_VERSION}"
		local cross_stage="${cross_cache}.tmp.$$"
		rm -rf "${cross_src}" "${cross_stage}"
		cp -a "${ocaml_src_tmp}" "${cross_src}"
		mkdir -p "${cross_cache}" "${cross_stage}/cross-bin" \
			"${cross_stage}/cross-lib/unix" \
			"${cross_stage}/cross-lib/str" \
			"${cross_stage}/cross-lib/dynlink" \
			"${cross_stage}/cross-lib/threads" \
			"${cross_stage}/cross-lib/compiler-libs" \
			"${cross_stage}/cross-lib/caml"

		cat > "${cc_wrapper}" <<-EOF
		#!/bin/sh
		exec "${orig_cc}" -I"${TERMUX_PREFIX}/include" "\$@"
		EOF
		chmod 755 "${cc_wrapper}"

		(
			cd "${cross_src}"
			make distclean >/dev/null 2>&1 || true
			export CC="${cc_wrapper}"
			export AS="${CC} -c"
			export ASPP="${CC} -c"
			export LDFLAGS="${LDFLAGS:-} -lm"
			./configure \
				--prefix="${TERMUX_PREFIX}" \
				--target="${TERMUX_HOST_PLATFORM}" \
				TARGET_LIBDIR="${TERMUX_PREFIX}/lib/ocaml" \
				--mandir="${TERMUX_PREFIX}/share/man" \
				--disable-ocamldoc \
				--without-zstd \
				PARTIALLD="ld -r" \
				ac_cv_func_getentropy=no \
				ac_cv_func_getlogin_r=no
			make crossopt -j"${TERMUX_PKG_MAKE_PROCESSES}"
		)

		local bin lib dir
		for bin in ocamlc.opt ocamlopt.opt tools/ocamldep.opt tools/ocamlobjinfo.opt; do
			cp "${cross_src}/${bin}" "${cross_stage}/cross-bin/${bin##*/}"
		done
		cp "${cross_src}/tools/ocamlmklib" "${cross_stage}/cross-bin/ocamlmklib.bin"

		cp "${cross_src}/Makefile.config" "${cross_stage}/cross-lib/"
		cp "${cross_src}/stdlib/META" "${cross_stage}/cross-lib/"
		cp "${cross_src}/stdlib/"*.{cmi,cma,cmxa,cmx,a,o} "${cross_stage}/cross-lib/"
		cp "${cross_src}/runtime/"*.a "${cross_stage}/cross-lib/"
		cp "${cross_src}/runtime/caml/"*.{h,tbl} "${cross_stage}/cross-lib/caml/"
		find "${cross_src}/otherlibs" -name '*.h' -exec cp {} "${cross_stage}/cross-lib/caml/" \;
		for lib in unix str dynlink; do
			cp "${cross_src}/otherlibs/${lib}/META" "${cross_stage}/cross-lib/${lib}/" 2>/dev/null || true
			cp "${cross_src}/otherlibs/${lib}/"*.{cmi,cma,cmxa,cmx,a} "${cross_stage}/cross-lib/${lib}/" 2>/dev/null || true
		done
		cp "${cross_src}/otherlibs/systhreads/META" "${cross_stage}/cross-lib/threads/" 2>/dev/null || true
		cp "${cross_src}/otherlibs/systhreads/"*.{cmi,cma,cmxa,cmx,a} "${cross_stage}/cross-lib/threads/" 2>/dev/null || true
		cp "${cross_src}/otherlibs/unix/"lib*.a "${cross_stage}/cross-lib/"
		cp "${cross_src}/otherlibs/str/"lib*.a "${cross_stage}/cross-lib/"
		cp "${cross_src}/otherlibs/systhreads/"lib*.a "${cross_stage}/cross-lib/" 2>/dev/null || true
		cp "${cross_src}/compilerlibs/META" "${cross_stage}/cross-lib/compiler-libs/" 2>/dev/null || true
		cp "${cross_src}/compilerlibs/"*.{cma,cmxa,a} "${cross_stage}/cross-lib/compiler-libs/" 2>/dev/null || true
		for dir in utils parsing typing bytecomp file_formats lambda driver toplevel asmcomp toplevel/native middle_end middle_end/closure middle_end/flambda middle_end/flambda/base_types; do
			cp "${cross_src}/${dir}/"*.{cmi,cmx} "${cross_stage}/cross-lib/compiler-libs/" 2>/dev/null || true
		done
		cp "${cross_src}/driver/main.o" "${cross_src}/driver/optmain.o" \
			"${cross_src}/toplevel/topstart.o" "${cross_stage}/cross-lib/compiler-libs/" 2>/dev/null || true

		touch "${cross_stage}/.complete"
		rm -rf "${cross_cache}/cross-bin" "${cross_cache}/cross-lib" "${cross_cache}/.complete"
		mv "${cross_stage}/cross-bin" "${cross_cache}/cross-bin"
		mv "${cross_stage}/cross-lib" "${cross_cache}/cross-lib"
		mv "${cross_stage}/.complete" "${cross_cache}/.complete"
		rm -rf "${cross_stage}" "${cross_src}"
	else
		echo "termux_setup_ocaml: reusing cached cross OCaml ${TERMUX_OCAML_VERSION} (${TERMUX_ARCH})"
	fi

	rm -rf "${TERMUX_OCAML_CROSS_DIR}"
	mkdir -p "${TERMUX_OCAML_CROSS_DIR}"
	cp -a "${cross_cache}/cross-bin" "${TERMUX_OCAML_CROSS_BIN}"
	cp -a "${cross_cache}/cross-lib" "${TERMUX_OCAML_CROSS_LIB}"

	cat > "${cc_wrapper}" <<-EOF
	#!/bin/sh
	exec "${orig_cc}" -I"${TERMUX_PREFIX}/include" "\$@"
	EOF
	chmod 755 "${cc_wrapper}"
	ln -sf "${cc_wrapper}" "${TERMUX_OCAML_CROSS_BIN}/ocaml-cc"

	sed -i \
		-e "s|^CC=.*|CC=${cc_wrapper}|" \
		-e "s|^BYTECODE_C_COMPILER=.*|BYTECODE_C_COMPILER=${cc_wrapper}|" \
		-e "s|^NATIVE_C_COMPILER=.*|NATIVE_C_COMPILER=${cc_wrapper}|" \
		"${TERMUX_OCAML_CROSS_LIB}/Makefile.config"

	local tool
	for tool in ocaml ocamllex ocamlyacc ocamlrun; do
		ln -sf "${TERMUX_OCAML_HOST_DIR}/bin/${tool}" "${TERMUX_OCAML_CROSS_BIN}/${tool}"
	done

	for tool in ocamlc ocamlopt ocamldep ocamlobjinfo; do
		cat > "${TERMUX_OCAML_CROSS_BIN}/${tool}" <<-EOF
		#!/bin/sh
		OCAMLLIB="${TERMUX_OCAML_CROSS_LIB}" exec "${TERMUX_OCAML_CROSS_BIN}/${tool}.opt" "\$@"
		EOF
		chmod 755 "${TERMUX_OCAML_CROSS_BIN}/${tool}"
	done

	cat > "${TERMUX_OCAML_CROSS_BIN}/ocamlmklib" <<-EOF
	#!/bin/sh
	OCAMLLIB="${TERMUX_OCAML_CROSS_LIB}" exec "${TERMUX_OCAML_CROSS_BIN}/ocamlmklib.bin" "\$@"
	EOF
	chmod 755 "${TERMUX_OCAML_CROSS_BIN}/ocamlmklib"

	cat > "${TERMUX_OCAML_FINDLIB_CONF}" <<-EOF
	ocamlc = "${TERMUX_OCAML_HOST_DIR}/bin/ocamlc"
	ocamlopt = "${TERMUX_OCAML_HOST_DIR}/bin/ocamlopt"
	ocamldep = "${TERMUX_OCAML_HOST_DIR}/bin/ocamldep"
	ocamlmklib = "${TERMUX_OCAML_HOST_DIR}/bin/ocamlmklib"
	ocamlobjinfo = "${TERMUX_OCAML_HOST_DIR}/bin/ocamlobjinfo"
	ocamlc(android) = "${TERMUX_OCAML_CROSS_BIN}/ocamlc"
	ocamlopt(android) = "${TERMUX_OCAML_CROSS_BIN}/ocamlopt"
	ocamldep(android) = "${TERMUX_OCAML_CROSS_BIN}/ocamldep"
	ocamlmklib(android) = "${TERMUX_OCAML_CROSS_BIN}/ocamlmklib"
	ocamlobjinfo(android) = "${TERMUX_OCAML_CROSS_BIN}/ocamlobjinfo"
	path(android) = "${TERMUX_OCAML_CROSS_LIB}"
	destdir(android) = "${TERMUX_OCAML_CROSS_LIB}"
	stdlib(android) = "${TERMUX_OCAML_CROSS_LIB}"
	EOF
}
