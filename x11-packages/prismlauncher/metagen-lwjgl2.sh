#!/usr/bin/env bash
VERSION="${1}"
JAR_DIR="${2}"
OUT_PATH="${3}"
RELEASE_TIME="${RELEASE_TIME:-$(date -u +"%Y-%m-%dT%H:%M:%S+00:00" 2>/dev/null || echo "2025-02-19T13:41:43+00:00")}"

if [ ! -d "$JAR_DIR" ]; then
	echo "Error: JAR directory not found: $JAR_DIR" >&2
	exit 1
fi

mapfile -t JARS < <(find "$JAR_DIR" -maxdepth 1 -type f -name 'lwjgl.jar' | sort)

if [ "${#JARS[@]}" -eq 0 ]; then
	echo "Error: No .jar files found in $JAR_DIR" >&2
	exit 1
fi

JAR_ITEMS_JSON="$(
	printf '%s\n' "${JARS[@]}" | while IFS= read -r jar_path; do
		base="$(basename "$jar_path" .jar)"
		artifact="$base"

		mapped_path="@TERMUX_PREFIX@/share/java/lwjgl/$VERSION"

		jq -n \
			--arg url_path "$mapped_path" \
			--arg artifact "$artifact" \
			'{url_path: $url_path, artifact: $artifact}'
	done | jq -s '.'
)"

jq -n \
	--arg name "LWJGL Termux Metadata Version $VERSION" \
	--arg releaseTime "$RELEASE_TIME" \
	--arg type "release" \
	--arg mmcHint "local" \
	--arg uid "org.lwjgl" \
	--arg version "$VERSION" \
	--argjson jars "$JAR_ITEMS_JSON" \
	'{
		formatVersion: 1,
		name: $name,
		releaseTime: $releaseTime,
		type: $type,
		"MMC-hint": $mmcHint,
		uid: $uid,
		version: $version,
		volatile: true,
		libraries: (
			$jars | map({
				name: ("org.lwjgl:" + .artifact + ":" + $version),
				"MMC-absoluteUrl": ("file://" + .url_path + "/" + .artifact + ".jar")
			})
		)
	}' > "$OUT_PATH/org.lwjgl.json"
