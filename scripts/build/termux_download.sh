#!/usr/bin/bash

# Optionally load the mirror resolver if not already sourced (e.g. by
# build-package.sh) and if the helper file exists in the current layout.
# When termux_download.sh is copied standalone (such as inside scripts/Dockerfile),
# the helper is absent and non-mirror URLs still work normally.
if ! declare -F termux_resolve_mirror_urls >/dev/null 2>&1; then
	_termux_mirror_helper="$(dirname "${BASH_SOURCE[0]}")/get_source/termux_resolve_mirror_urls.sh"
	if [[ -f "$_termux_mirror_helper" ]]; then
		# shellcheck source=scripts/build/get_source/termux_resolve_mirror_urls.sh
		source "$_termux_mirror_helper"
	fi
	unset _termux_mirror_helper
fi

termux_download() {
	if (( $# < 2 )); then
		echo "termux_download(): Invalid arguments - expected <URL> <DESTINATION> [<CHECKSUM>] [<FALLBACK_URL>...]" 1>&2
		return 1
	fi
	local URL="$1"
	local DESTINATION="$2"
	local CHECKSUM="${3:-SKIP_CHECKSUM}"
	local -a EXTRA_FALLBACK_URLS=()
	if (( $# > 3 )); then
		EXTRA_FALLBACK_URLS=("${@:4}")
	fi

	if [[ "$URL" =~ ^file://(/[^/]+)+$ ]]; then
		local source="${URL:7}" # Remove `file://` prefix

		if [ -d "$source" ]; then
			# Create tar file from local directory
			echo "Downloading local source directory at '$source'"
			rm -f "$DESTINATION"
			(cd "$(dirname "$source")" && tar -cf "$DESTINATION" --exclude=".git" "$(basename "$source")")
			return 0
		elif [ ! -f "$source" ]; then
			echo "No local source file found at path of URL '$URL'"
			return 1
		else
			ln -sf "$source" "$DESTINATION"
			return 0
		fi
	fi

	if [ -f "$DESTINATION" ] && [ "$CHECKSUM" != "SKIP_CHECKSUM" ]; then
		# Keep existing file if checksum matches.
		local EXISTING_CHECKSUM
		EXISTING_CHECKSUM=$(sha256sum "$DESTINATION" | cut -d' ' -f1)
		[[ "$EXISTING_CHECKSUM" == "$CHECKSUM" ]] && return
	fi

	local -a URLS_TO_TRY=()
	local -a _resolved_urls=()
	local -A _seen_urls=()
	local _input_url _candidate
	for _input_url in "$URL" "${EXTRA_FALLBACK_URLS[@]}"; do
		[[ -n "$_input_url" ]] || continue
		_resolved_urls=()
		if declare -F termux_resolve_mirror_urls >/dev/null 2>&1; then
			if ! termux_resolve_mirror_urls "$_input_url" _resolved_urls; then
				if [[ "$_input_url" == "$URL" ]]; then
					return 1
				fi
				echo "termux_download(): Ignoring invalid fallback URL: $_input_url" 1>&2
				continue
			fi
		elif [[ "$_input_url" == mirror://* ]]; then
			if [[ "$_input_url" == "$URL" ]]; then
				echo "termux_download(): mirror:// URLs require termux_resolve_mirror_urls.sh: $_input_url" 1>&2
				return 1
			fi
			echo "termux_download(): Ignoring mirror:// fallback URL without resolver: $_input_url" 1>&2
			continue
		else
			_resolved_urls=("$_input_url")
		fi
		for _candidate in "${_resolved_urls[@]}"; do
			if [[ -z "${_seen_urls[$_candidate]+x}" ]]; then
				_seen_urls["$_candidate"]=1
				URLS_TO_TRY+=("$_candidate")
			fi
		done
	done

	if (( ${#URLS_TO_TRY[@]} == 0 )); then
		return 1
	fi

	local TMPFILE
	local -a CURL_OPTIONS=(
		--fail               # Consider 4xx and 5xx responses as failures
		--retry 5            # Retry up to 5 times on transient failures
		--retry-connrefused  # Also retry on refused connections
		--retry-delay 5      # Wait 5 seconds between retries
		--connect-timeout 30 # Wait at most 30 seconds for a connection to be established
		--retry-max-time 120 # Stop retrying if it's still failing after 120 seconds
		--speed-limit 1000   # Expect at least 1000 Bytes per second
		--speed-time 60      # Fail if the minimum speed isn't met for at least 60 seconds
		--location           # Follow redirects
	)
	TMPFILE=$(mktemp "${TERMUX_PKG_TMPDIR:-${TMPDIR:-/tmp}}/download.${TERMUX_PKG_NAME-unnamed}.XXXXXXXXX")
	if [[ "${TERMUX_QUIET_BUILD-}" == "true" ]]; then
		CURL_OPTIONS+=(--no-progress-meter) # Don't print out transfer statistics
	fi

	local candidate_url
	for candidate_url in "${URLS_TO_TRY[@]}"; do
		echo "Downloading ${candidate_url}"
		if ! curl "${CURL_OPTIONS[@]}" --output "$TMPFILE" "$candidate_url"; then
			if (( ${#URLS_TO_TRY[@]} == 1 )); then
				local error=1
				local retry=2
				local delay=60
				local try
				for (( try=1; try <= retry; try++ )); do
					echo "Retrying #${try} download ${candidate_url} in ${delay}"
					sleep "${delay}"
					if curl "${CURL_OPTIONS[@]}" --output "$TMPFILE" "$candidate_url"; then
						error=0
						break
					fi
				done
				if [[ "${error}" != 0 ]]; then
					rm -f "$TMPFILE"
					echo "Failed to download $candidate_url" 1>&2
					return 1
				fi
			else
				echo "Failed to download from mirror: $candidate_url" 1>&2
				rm -f "$TMPFILE"
				continue
			fi
		fi

		local ACTUAL_CHECKSUM
		ACTUAL_CHECKSUM=$(sha256sum "$TMPFILE" | cut -d' ' -f1)
		if [[ -z "$CHECKSUM" ]]; then
			printf "WARNING: No checksum check for %s:\nActual: %s\n" \
				"$candidate_url" "$ACTUAL_CHECKSUM"
		elif [[ "$CHECKSUM" == "SKIP_CHECKSUM" ]]; then
			:
		elif [[ "$CHECKSUM" != "$ACTUAL_CHECKSUM" ]]; then
			printf "Wrong checksum for %s\nExpected: %s\nActual:   %s\n" \
				"$candidate_url" "$CHECKSUM" "$ACTUAL_CHECKSUM" 1>&2
			rm -f "$TMPFILE"
			if (( ${#URLS_TO_TRY[@]} == 1 )); then
				return 1
			fi
			continue
		fi
		mv "$TMPFILE" "$DESTINATION"
		return 0
	done

	rm -f "$TMPFILE"
	echo "Failed to download ${URL} (tried ${#URLS_TO_TRY[@]} URL(s))" 1>&2
	return 1
}

# Make script standalone executable as well as sourceable
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
	termux_download "$@"
fi
