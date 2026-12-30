#!/bin/bash

termux_curl_with_retry() {
	# USAGE: termux_curl_with_retry <curl arguments>
	# The arguments must include --write-out '|%{http_code}'.
	# Unlike curl --retry, logs the body of every failed attempt.
	local response rc retries=10
	while true; do
		rc=0
		response="$(curl "$@")" || rc=$?
		# Same conditions as in retrycheck() of curl's tool_operate.c
		case "${rc}:${response##*|}" in
			5:*|6:*|28:*|0:408|0:429|0:500|0:502|0:503|0:504|0:522|0:524) (( retries-- > 0 )) || break ;;
			*) break ;;
		esac
		printf 'curl exit code %s, HTTP code %s, retrying. Response:\n%s\n' "${rc}" "${response##*|}" "${response%|*}" >&2
		sleep 1
	done
	printf '%s' "${response}"
	return "${rc}"
}
