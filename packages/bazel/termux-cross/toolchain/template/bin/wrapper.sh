#!/usr/bin/env sh
set -eu

_self_dir="$(dirname "$0")"
_tool_name="$(basename "$0")"
_tool=""
for _dir in external/termux-toolchain external/*termux-toolchain; do
	if [ -x "$_dir/bin/$_tool_name" ]; then
		_tool="$_dir/bin/$_tool_name"
		break
	fi
done

if [ -z "$_tool" ]; then
	echo "wrapper.sh: cannot find $_tool_name in external/*termux-toolchain/bin" >&2
	exit 1
fi

case "$_tool_name" in
	*clang* | *gcc* | *g++* | *ld*)
		;;
	*)
		exec "$_tool" "$@"
		;;
esac

# Fast path: compile/preprocess invocations do not produce final ELF binaries.
for _arg in "$@"; do
	case "$_arg" in
		-c | -S | -E | -M | -MM)
			exec "$_tool" "$@"
			;;
	esac
done

"$_tool" "$@"

_out=""
_is_compile=0
_expect_out=0

_scan_arg() {
	_a="$1"
	case "$_a" in
		\'*\')
			_a="${_a#\'}"
			_a="${_a%\'}"
			;;
		\"*\")
			_a="${_a#\"}"
			_a="${_a%\"}"
			;;
	esac
	if [ "$_expect_out" = 1 ]; then
		_out="$_a"
		_expect_out=0
		return
	fi
	case "$_a" in
		-c | -S | -E | -M | -MM)
			_is_compile=1
			;;
		-o)
			_expect_out=1
			;;
		-o?*)
			_out="${_a#-o}"
			;;
	esac
}

for _arg in "$@"; do
	case "$_arg" in
		@?*)
			_params="${_arg#@}"
			if [ -f "$_params" ]; then
				while IFS= read -r _line || [ -n "$_line" ]; do
					_scan_arg "$_line"
				done < "$_params"
			fi
			;;
		*)
			_scan_arg "$_arg"
			;;
	esac
done

if [ "$_is_compile" = 1 ] || [ -z "$_out" ] || [ ! -f "$_out" ]; then
	exit 0
fi

case "$_out" in
	*.o | *.lo | *.obj | *.a)
		exit 0
		;;
esac

if printf '\177ELF' | cmp -s -n 4 - "$_out"; then
	"$_self_dir/termux-elf-cleaner" --api-level=@TERMUX_PKG_API_LEVEL@ "$_out"
fi
