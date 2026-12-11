TERMUX_PKG_HOMEPAGE=https://alistgo.com/
TERMUX_PKG_DESCRIPTION="A file list program that supports multiple storage"
TERMUX_PKG_LICENSE="AGPL-3.0"
TERMUX_PKG_MAINTAINER="2096779623 <admin@utermux.dev>"
TERMUX_PKG_VERSION=(
	"3.66.0"
	"3.66.0" # Web Frontend
)
TERMUX_PKG_SRCURL=(
	"https://github.com/AlistGo/alist/archive/refs/tags/v${TERMUX_PKG_VERSION[0]}.tar.gz"
	"https://github.com/AlistGo/alist-web/releases/download/${TERMUX_PKG_VERSION[1]}/dist.tar.gz"
)
TERMUX_PKG_SHA256=(
	6ea517d6927d22ba245a149bfde5542f3c60f48f5d610f105f7bab4d8101539b
	f0e42134d4c2cead509f7847304c0e8b52e299e3cfe6e8ab033fb8c2eb9248df
)
TERMUX_PKG_AUTO_UPDATE=true
TERMUX_PKG_BUILD_IN_SRC=true
TERMUX_PKG_BREAKS="openlist (<< 4.2.10-1)"
TERMUX_PKG_REPLACES="openlist (<< 4.2.10-1)"

termux_pkg_auto_update() {
	local latest_tag
	latest_tag="$(termux_github_api_get_tag "${TERMUX_PKG_SRCURL[0]}" "${TERMUX_PKG_UPDATE_TAG_TYPE}")"
	latest_tag="${latest_tag#v}"
	(( ${#latest_tag} )) || {
		printf '%s\n' \
		'WARN: Auto update failure!' \
		"latest_tag=${latest_tag}"
	return
	} >&2

	if [[ "${latest_tag}" == "${TERMUX_PKG_VERSION[0]}" ]]; then
		echo "INFO: No update needed. Already at version '${TERMUX_PKG_VERSION[0]}'."
		return
	fi

	if [[ "${BUILD_PACKAGES}" == "false" ]]; then
		echo "INFO: package needs to be updated to ${latest_tag}."
		return
	fi

	local tmpdir
	tmpdir="$(mktemp -d)"
	curl -sLo "${tmpdir}/alist-linux-amd64.tar.gz" "https://github.com/AlistGo/alist/releases/download/v${latest_tag}/alist-linux-amd64.tar.gz"
	tar -C "${tmpdir}" -xf "${tmpdir}/alist-linux-amd64.tar.gz"
	chmod +x "${tmpdir}/alist"
	local latest_web_version
	latest_web_version="$("${tmpdir}"/alist version | grep "WebVersion:" | cut -d ' ' -f 2)"

	curl -sLo "${tmpdir}/src" "https://github.com/AlistGo/alist/archive/refs/tags/v${latest_tag}.tar.gz"
	curl -sLo "${tmpdir}/web" "https://github.com/AlistGo/alist-web/releases/download/${latest_web_version}/dist.tar.gz"
	local -a sha=(
		"$(sha256sum "${tmpdir}/src" | cut -d ' ' -f 1)"
		"$(sha256sum "${tmpdir}/web" | cut -d ' ' -f 1)"
	)

	sed \
		-e "s|^\t\".*\" # Web Frontend|\t\"${latest_web_version}\" # Web Frontend|" \
		-e "s|^\t${TERMUX_PKG_SHA256[0]}.*|\t${sha[0]}|" \
		-e "s|^\t${TERMUX_PKG_SHA256[1]}.*|\t${sha[1]}|" \
		-i "${TERMUX_PKG_BUILDER_DIR}/build.sh"

	rm -fr "${tmpdir}"

	printf '%s %s\n' 'ALIST_VERSION     :' "${latest_tag}"
	printf '%s %s\n' 'ALIST_CHECKSUM    :' "${sha[0]}"
	printf '%s %s\n' 'ALIST_WEB_VERSION :' "${latest_web_version}"
	printf '%s %s\n' 'ALIST_WEB_CHECKSUM:' "${sha[1]}"
	termux_pkg_upgrade_version "${latest_tag}"
}

termux_step_get_source() {
	mkdir -p "$TERMUX_PKG_SRCDIR"

	# Download and extract backend source code
	termux_download \
		"${TERMUX_PKG_SRCURL[0]}" \
		"$TERMUX_PKG_CACHEDIR"/"alist-backend-src-v${TERMUX_PKG_VERSION[0]}.tar.gz" \
		"${TERMUX_PKG_SHA256[0]}"
	tar xf \
		"$TERMUX_PKG_CACHEDIR"/"alist-backend-src-v${TERMUX_PKG_VERSION[0]}.tar.gz" \
		-C "$TERMUX_PKG_SRCDIR" --strip-components=1

	# Download and extract frontend dist files
	rm -rf "$TERMUX_PKG_SRCDIR"/public/dist
	mkdir -p "$TERMUX_PKG_SRCDIR"/public/dist
	termux_download \
		"${TERMUX_PKG_SRCURL[1]}" \
		"$TERMUX_PKG_CACHEDIR"/"alist-frontend-dist-v${TERMUX_PKG_VERSION[1]}.tar.gz" \
		"${TERMUX_PKG_SHA256[1]}"
	tar xf \
		"$TERMUX_PKG_CACHEDIR"/"alist-frontend-dist-v${TERMUX_PKG_VERSION[1]}.tar.gz" \
		-C "$TERMUX_PKG_SRCDIR"/public/dist --strip-components=1
}

termux_step_make() {
	termux_setup_golang

	local ldflags
	local _builtAt=$(date +'%F %T %z')
	local _gitAuthor="Xhofe <i@nn.ci>"
	local _gitCommit=$(git ls-remote https://github.com/AlistGo/alist "refs/tags/v${TERMUX_PKG_VERSION[0]}" | head -c 7)
	export CGO_ENABLED=1

	ldflags="\
	-w -s \
	-X 'github.com/alist-org/alist/v3/internal/conf.BuiltAt=$_builtAt' \
	-X 'github.com/alist-org/alist/v3/internal/conf.GitAuthor=$_gitAuthor' \
	-X 'github.com/alist-org/alist/v3/internal/conf.GitCommit=$_gitCommit' \
	-X 'github.com/alist-org/alist/v3/internal/conf.Version=${TERMUX_PKG_VERSION[0]}' \
	-X 'github.com/alist-org/alist/v3/internal/conf.WebVersion=${TERMUX_PKG_VERSION[1]}' \
	"
	go build -o "${TERMUX_PKG_NAME}" -ldflags="$ldflags" -tags=jsoniter
}

termux_step_make_install() {
	install -Dm700 ./"${TERMUX_PKG_NAME}" "${TERMUX_PREFIX}"/bin

	install -Dm644 /dev/null "${TERMUX_PREFIX}/share/bash-completion/completions/alist.bash"
	install -Dm644 /dev/null "${TERMUX_PREFIX}/share/zsh/site-functions/_alist"
	install -Dm644 /dev/null "${TERMUX_PREFIX}/share/fish/vendor_completions.d/alist.fish"
}

termux_step_create_debscripts() {
	cat <<- EOF > ./postinst
		#!${TERMUX_PREFIX}/bin/sh
		alist completion bash > ${TERMUX_PREFIX}/share/bash-completion/completions/alist.bash
		alist completion zsh > ${TERMUX_PREFIX}/share/zsh/site-functions/_alist
		alist completion fish > ${TERMUX_PREFIX}/share/fish/vendor_completions.d/alist.fish
	EOF
}
