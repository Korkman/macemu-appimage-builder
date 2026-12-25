#! /bin/bash
# Prints the current exact version of everything the build otherwise takes in its latest version, as KEY=VALUE
# lines for all release platforms. With INPUTS=<file>, compile uses these versions, so the build can be repeated.
# Needs curl and jq. Set GITHUB_TOKEN to avoid the rate limits of the GitHub API.
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")/.."

github() {
	curl -fsSL --retry 5 ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} "https://api.github.com/repos/$1"
}

# digest of a Docker Hub image, for example docker.io/library/ubuntu:focal
image_digest() {
	local name="${1#docker.io/}" token digest
	token=$(curl -fsSL --retry 5 "https://auth.docker.io/token?service=registry.docker.io&scope=repository:${name%:*}:pull" | jq -r .token)
	digest=$(curl -fsSI --retry 5 -H "Authorization: Bearer $token" \
		-H "Accept: application/vnd.oci.image.index.v1+json" \
		-H "Accept: application/vnd.docker.distribution.manifest.list.v2+json" \
		-H "Accept: application/vnd.oci.image.manifest.v1+json" \
		-H "Accept: application/vnd.docker.distribution.manifest.v2+json" \
		"https://registry-1.docker.io/v2/${name%:*}/manifests/${name##*:}" \
		| tr -d '\r' | awk 'tolower($1) == "docker-content-digest:" { print $2 }')
	[[ "$digest" == sha256:* ]] || { echo "Cannot find the digest of $1" >&2; exit 1; }
	echo "$digest"
}

# newest release which is not "continuous" (those files are replaced, so they cannot be downloaded again later)
latest_release() {
	github "$1/releases?per_page=30" | jq '[.[] | select((.tag_name | test("^(1-alpha-)?[0-9]{8}")) and (.draft | not))] | sort_by(.published_at) | last'
}

# prints KEY_URL and KEY_SHA256 of a file in a release
asset() {
	local key="$1" release="$2" name="$3" url digest
	read -r url digest < <(jq -r --arg name "$name" '.assets[] | select(.name == $name) | [.browser_download_url, .digest // ""] | join(" ")' <<< "$release") || true
	[ -n "${url:-}" ] || { echo "No file $name in the release" >&2; exit 1; }
	# GitHub does not know the checksums of older files
	[ -n "$digest" ] || digest="sha256:$(curl -fsSL --retry 5 "$url" | sha256sum | cut -d' ' -f1)"
	echo "${key}_URL=$url"
	echo "${key}_SHA256=${digest#sha256:}"
}

linuxdeploy=$(latest_release linuxdeploy/linuxdeploy)
runtime=$(latest_release AppImage/type2-runtime)

echo "SNAPSHOT=$(date -u +%Y%m%dT%H%M%SZ)"
for platform in x86_64 i386 aarch64
do
	image=$(sed -n "/^\t\t\"\{0,1\}.*\"$platform\")/,/;;/ s/^\t\t\tDISTRO=\"\(.*\)\"/\1/p" compile)
	[ -n "$image" ] || { echo "No base image for $platform in compile" >&2; exit 1; }
	digest=$(image_digest "$image")
	echo "BASE_IMAGE_$platform=${image%:*}@$digest"
	asset "LINUXDEPLOY_$platform" "$linuxdeploy" "linuxdeploy-$platform.AppImage"
	asset "RUNTIME_$platform" "$runtime" "runtime-${platform/i386/i686}"
done
pkg2appimage=$(github AppImage/pkg2appimage/commits/master | jq -r .sha)
echo "PKG2APPIMAGE_COMMIT=$pkg2appimage"
