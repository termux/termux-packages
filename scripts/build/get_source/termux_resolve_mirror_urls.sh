#!/usr/bin/env bash
# shellcheck shell=bash
#
# Shared helper: resolve mirror://<name>/<path> URLs (and https:// URLs
# matching configured mirror bases) to concrete HTTPS URLs, and export
# optional Git URL rewriting via GIT_CONFIG_COUNT.
#
# Usage (nameref-based, safe under set -u):
#   termux_resolve_mirror_urls <url> <out_array_name>
#
# On success the named array is populated with one or more URLs to try in order.
# For unmatched non-mirror:// URLs it contains exactly the original URL.
# Returns 1 (with a message on stderr) on any validation failure.

if [[ "${_TERMUX_MIRROR_HELPER_LOADED:-}" == "true" ]]; then
	return 0
fi
_TERMUX_MIRROR_HELPER_LOADED=true

# ---------------------------------------------------------------------------
# Load the default mirrors.conf shipped with the repo, snapshot the default
# map (so https:// prefix matching still recognizes upstream bases even when
# TERMUX_MIRRORS_CONF overrides a group), then optionally overlay the caller's
# custom file on top.
# ---------------------------------------------------------------------------
# shellcheck source=scripts/build/mirrors.conf
source "$(dirname "${BASH_SOURCE[0]}")/../mirrors.conf"

declare -gA _TERMUX_DEFAULT_MIRRORS=()
for _termux_mirror_key in "${!TERMUX_MIRRORS[@]}"; do
	_TERMUX_DEFAULT_MIRRORS["$_termux_mirror_key"]="${TERMUX_MIRRORS[$_termux_mirror_key]}"
done
unset _termux_mirror_key

if [[ -n "${TERMUX_MIRRORS_CONF:-}" ]]; then
	if [[ -f "$TERMUX_MIRRORS_CONF" ]]; then
		# shellcheck disable=SC1090
		source "$TERMUX_MIRRORS_CONF"
	else
		echo "termux_resolve_mirror_urls: TERMUX_MIRRORS_CONF='$TERMUX_MIRRORS_CONF' does not exist" >&2
		return 1
	fi
fi

# ---------------------------------------------------------------------------
# _termux_find_matching_mirror <url> <map_name> <out_group> <out_base>
# Finds the longest base URL in <map_name> that matches <url> at a '/'
# boundary. Returns 0 if found, 1 otherwise.
# ---------------------------------------------------------------------------
_termux_find_matching_mirror() {
	local _target_url="$1"
	local -n _map_ref="$2"
	local -n _out_group="$3"
	local -n _out_base="$4"
	_out_group=""
	_out_base=""

	local _g _bases_str _b _clean_base
	local -a _b_arr=()
	for _g in "${!_map_ref[@]}"; do
		_bases_str="${_map_ref[$_g]}"
		IFS=$' \t\n' read -r -a _b_arr <<< "$_bases_str"
		for _b in "${_b_arr[@]}"; do
			_clean_base="${_b%/}"
			if [[ -n "$_clean_base" && "$_target_url" == "$_clean_base/"* ]]; then
				if (( ${#_clean_base} > ${#_out_base} )); then
					_out_group="$_g"
					_out_base="$_clean_base"
				fi
			fi
		done
	done

	[[ -n "$_out_group" ]]
}

# ---------------------------------------------------------------------------
# termux_resolve_mirror_urls <url> <out_array_name>
# ---------------------------------------------------------------------------
termux_resolve_mirror_urls() {
	local _url="$1"
	local -n _out_urls="$2"
	_out_urls=()

	if [[ "$_url" != mirror://* ]]; then
		if [[ "$_url" != https://* ]]; then
			_out_urls=("$_url")
			return 0
		fi

		local _group="" _matched_base="" _suffix="" _base=""
		local -a _bases=()

		if _termux_find_matching_mirror "$_url" TERMUX_MIRRORS _group _matched_base; then
			_suffix="${_url#"${_matched_base}/"}"
			_out_urls=("$_url")
			IFS=$' \t\n' read -r -a _bases <<< "${TERMUX_MIRRORS[$_group]}"
			for _base in "${_bases[@]}"; do
				if [[ "${_base%/}" != "$_matched_base" ]]; then
					_out_urls+=("${_base%/}/${_suffix}")
				fi
			done
		elif [[ -n "${TERMUX_MIRRORS_CONF:-}" ]] && _termux_find_matching_mirror "$_url" _TERMUX_DEFAULT_MIRRORS _group _matched_base; then
			_suffix="${_url#"${_matched_base}/"}"
			IFS=$' \t\n' read -r -a _bases <<< "${TERMUX_MIRRORS[$_group]:-}"
			for _base in "${_bases[@]}"; do
				_out_urls+=("${_base%/}/${_suffix}")
			done
			_out_urls+=("$_url")
		else
			_out_urls=("$_url")
		fi
		return 0
	fi

	local _rest="${_url#mirror://}"
	local _mirror_name="${_rest%%/*}"
	local _mirror_path="${_rest#*/}"

	# Validate mirror name: must be non-empty and contain only safe characters.
	if [[ -z "$_mirror_name" || ! "$_mirror_name" =~ ^[a-zA-Z0-9_-]+$ ]]; then
		echo "termux_resolve_mirror_urls: malformed mirror URL (invalid mirror name): $_url" >&2
		return 1
	fi

	# Ensure the URL contains a slash after the mirror name (i.e. a path exists).
	if [[ "$_rest" != */* ]]; then
		echo "termux_resolve_mirror_urls: malformed mirror URL (missing path): $_url" >&2
		return 1
	fi

	# Reject empty path or path starting with '/' (e.g. mirror://gnu///foo).
	if [[ -z "$_mirror_path" || "$_mirror_path" == /* ]]; then
		echo "termux_resolve_mirror_urls: malformed mirror URL (empty or absolute path): $_url" >&2
		return 1
	fi

	local _mirror_bases="${TERMUX_MIRRORS[$_mirror_name]:-}"
	if [[ -z "$_mirror_bases" ]]; then
		echo "termux_resolve_mirror_urls: unknown mirror '$_mirror_name' in URL '$_url'" >&2
		return 1
	fi

	local -a _bases=()
	IFS=$' \t\n' read -r -a _bases <<< "$_mirror_bases"
	if (( ${#_bases[@]} == 0 )); then
		echo "termux_resolve_mirror_urls: mirror '$_mirror_name' has no base URLs" >&2
		return 1
	fi

	local _base
	for _base in "${_bases[@]}"; do
		_out_urls+=("${_base%/}/${_mirror_path}")
	done
}

# ---------------------------------------------------------------------------
# termux_export_git_mirrors
# Exports GIT_CONFIG_COUNT / GIT_CONFIG_KEY_<n> / GIT_CONFIG_VALUE_<n> for
# each entry in TERMUX_GIT_MIRRORS, preserving any existing GIT_CONFIG_COUNT.
# ---------------------------------------------------------------------------
termux_export_git_mirrors() {
	(( ${#TERMUX_GIT_MIRRORS[@]} )) || return 0

	local -i _count="${GIT_CONFIG_COUNT:-0}"
	local _upstream _mirror
	for _upstream in "${!TERMUX_GIT_MIRRORS[@]}"; do
		_mirror="${TERMUX_GIT_MIRRORS[$_upstream]}"
		[[ -n "$_upstream" && -n "$_mirror" ]] || continue
		export "GIT_CONFIG_KEY_${_count}=url.${_mirror}.insteadOf"
		export "GIT_CONFIG_VALUE_${_count}=${_upstream}"
		(( _count++ ))
	done
	export GIT_CONFIG_COUNT="$_count"
}
