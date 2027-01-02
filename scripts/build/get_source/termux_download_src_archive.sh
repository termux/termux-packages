termux_download_src_archive() {
	local PKG_SRCURL=(${TERMUX_PKG_SRCURL[@]})
	local PKG_SHA256=(${TERMUX_PKG_SHA256[@]})
	if  [ ! ${#PKG_SRCURL[@]} == ${#PKG_SHA256[@]} ] && [ ! ${#PKG_SHA256[@]} == 0 ]; then
		termux_error_exit "length of TERMUX_PKG_SRCURL isn't equal to length of TERMUX_PKG_SHA256."
	fi

	local -a PKG_SRCURL_FALLBACKS=()
	if declare -p TERMUX_PKG_SRCURL_FALLBACKS >/dev/null 2>&1; then
		PKG_SRCURL_FALLBACKS=("${TERMUX_PKG_SRCURL_FALLBACKS[@]}")
		if (( ${#PKG_SRCURL[@]} > 1 && ${#PKG_SRCURL_FALLBACKS[@]} > 0 && ${#PKG_SRCURL_FALLBACKS[@]} != ${#PKG_SRCURL[@]} )); then
			termux_error_exit "length of TERMUX_PKG_SRCURL_FALLBACKS must match TERMUX_PKG_SRCURL for multi-archive packages."
		fi
	fi

	for i in $(seq 0 $(( ${#PKG_SRCURL[@]}-1 ))); do
		local file="$TERMUX_PKG_CACHEDIR/$(basename "${PKG_SRCURL[$i]}")"
		local -a _fallbacks=()
		if (( ${#PKG_SRCURL_FALLBACKS[@]} > 0 )); then
			if (( ${#PKG_SRCURL[@]} == 1 )); then
				_fallbacks=("${PKG_SRCURL_FALLBACKS[@]}")
			elif [[ -n "${PKG_SRCURL_FALLBACKS[$i]:-}" ]]; then
				IFS=$' \t\n' read -r -a _fallbacks <<< "${PKG_SRCURL_FALLBACKS[$i]}"
			fi
		fi
		termux_download "${PKG_SRCURL[$i]}" "$file" "${PKG_SHA256[$i]:-}" "${_fallbacks[@]}"
	done
}
