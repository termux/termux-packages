termux_git_clone_src() {
	local TMP_CHECKOUT="$TERMUX_PKG_CACHEDIR/tmp-checkout"
	local TMP_CHECKOUT_VERSION="$TERMUX_PKG_CACHEDIR/tmp-checkout-version"
	# shellcheck disable=SC2153
	# Shellcheck is trying to be too clever for its own good here.
	# This isn't misspelled.
	local termux_pkg_srcurl="${TERMUX_PKG_SRCURL:4}"
	local termux_pkg_local_srcpath=""
	local -a termux_pkg_branch_flags=()

	if [[ "$termux_pkg_srcurl" == file:///* ]]; then
		termux_pkg_local_srcpath="${termux_pkg_srcurl:7}" # Remove `file://` prefix

		if [[ ! -d "$termux_pkg_local_srcpath" ]]; then
			echo "No source directory found at path of TERMUX_PKG_SRCURL '$TERMUX_PKG_SRCURL' of package '$TERMUX_PKG_NAME'"
			return 1
		elif [[ ! -d "$termux_pkg_local_srcpath/.git" ]]; then
			echo "The source directory at path of TERMUX_PKG_SRCURL '$TERMUX_PKG_SRCURL' of package '$TERMUX_PKG_NAME' does not a contain a '.git' sub directory"
			return 1
		fi
	fi

	local cache_version="${TERMUX_PKG_VERSION}${TERMUX_PKG_GIT_COMMIT:+:$TERMUX_PKG_GIT_COMMIT}"
	if [[ ! -f "$TMP_CHECKOUT_VERSION" || "$(< "$TMP_CHECKOUT_VERSION")" != "$cache_version" ]]; then
		if [[ -n "$termux_pkg_local_srcpath" ]]; then
			if [[ -n "$TERMUX_PKG_GIT_BRANCH" ]]; then
				# The local git repository that needs to be cloned may
				# not have a branch created that is tracking its remote
				# branch, so we create it if it doesn't exist without
				# checking it out, otherwise when we clone below,
				# git will fail to find the branch in its own origin
				# i.e the local git repository, as it will not look
				# into the origin of the local git repository recursively.
				git -C "$termux_pkg_local_srcpath" fetch origin "$TERMUX_PKG_GIT_BRANCH:$TERMUX_PKG_GIT_BRANCH"
				termux_pkg_branch_flags=("--branch" "$TERMUX_PKG_GIT_BRANCH")
			fi
		else
			termux_pkg_branch_flags=("--branch" "v${TERMUX_PKG_VERSION#*:}")
			if [[ -n "$TERMUX_PKG_GIT_BRANCH" ]]; then
				termux_pkg_branch_flags=("--branch" "$TERMUX_PKG_GIT_BRANCH")
			fi
		fi

		echo "Downloading git source ${termux_pkg_branch_flags[1]:+"with branch '${termux_pkg_branch_flags[1]}' "}from '$termux_pkg_srcurl'"

		rm -rf "$TMP_CHECKOUT"
		git clone \
			--depth 1 \
			"${termux_pkg_branch_flags[@]}" \
			"$termux_pkg_srcurl" \
			"$TMP_CHECKOUT"

		if [[ -n "${TERMUX_PKG_GIT_COMMIT:-}" ]]; then
			if [[ "$(git -C "$TMP_CHECKOUT" rev-parse --is-shallow-repository)" == "true" ]]; then
				git -C "$TMP_CHECKOUT" fetch --unshallow
			fi
			git -C "$TMP_CHECKOUT" checkout "$TERMUX_PKG_GIT_COMMIT"
		fi

		# Workaround some bad server behaviour
		# error: Server does not allow request for unadvertised object commit_no
		# fatal: Fetched in submodule 'submodule_path', but it did not contain commit_no. Direct fetching of that commit failed.
		if ! git -C "$TMP_CHECKOUT" submodule update --init --recursive --depth=1; then
			local depth=10
			local maxdepth=100
			sleep 1
			while :; do
				echo "WARN: Retrying with max depth $depth"
				if git -C "$TMP_CHECKOUT" \
					-c 'url.https://github.com/.insteadOf=git@github.com:' \
					submodule update --init --recursive \
					--depth="$depth"; then
					break
				fi
				if (( depth > maxdepth )); then
					termux_error_exit "Failed to clone submodule"
				fi
				(( depth += 10 ))
				sleep 1
			done
		fi

		if [[ -n "${TERMUX_PKG_GIT_COMMIT:-}" && "${TERMUX_PKG_GIT_VERSION_CHECK:-true}" != "false" ]]; then
			local expected_date="${TERMUX_PKG_GIT_COMMIT_DATE:-${TERMUX_PKG_VERSION#*:}}"
			local actual_date
			actual_date="$(git -C "$TMP_CHECKOUT" log -1 --format=%cs | sed 's/-/./g')"
			if [[ "${actual_date//./}" != "${expected_date//./}" ]]; then
				termux_error_exit <<-EOF
					Wrong commit date for ${TERMUX_PKG_NAME}
					Expected: ${expected_date}
					Actual:   ${actual_date}
				EOF
			fi
		fi

		if [[ -n "${TERMUX_PKG_SHA256:-}" && "${TERMUX_PKG_SHA256}" != "SKIP_CHECKSUM" && "${TERMUX_PKG_GIT_SHA256_CHECK:-true}" != "false" ]]; then
			local actual_sha256
			actual_sha256="$(cd "$TMP_CHECKOUT" && find . -type f ! -path '*/.git/*' -print0 | xargs -0 sha256sum | LC_ALL=C sort | sha256sum | cut -d' ' -f1)"
			if [[ "${actual_sha256}" != "${TERMUX_PKG_SHA256}" ]]; then
				termux_error_exit <<-EOF
					Wrong checksum for ${TERMUX_PKG_SRCURL}
					Expected: ${TERMUX_PKG_SHA256}
					Actual:   ${actual_sha256}
				EOF
			fi
		fi

		echo "$cache_version" > "$TMP_CHECKOUT_VERSION"
	else
		echo "Skipped downloading of git source from '$termux_pkg_srcurl'"
	fi

	rm -rf "$TERMUX_PKG_SRCDIR"
	cp -rf "$TMP_CHECKOUT" "$TERMUX_PKG_SRCDIR"
}
