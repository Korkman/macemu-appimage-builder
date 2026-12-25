#! /bin/bash
# Used by workflows/release.yml.
#   release.sh check              decides whether a new release is needed. Writes the outputs "build"
#                                 and "sources" to $GITHUB_OUTPUT, or prints them.
#   release.sh notes NEW [ OLD ]  prints the release notes for the sources.txt NEW, compared to the previous one
# sources.txt is attached to the release and records what it was built from. compile can repeat the build with it.
# Reads FORCE=true (release even if nothing changed) and GITHUB_TOKEN (optional) from the environment.
set -euo pipefail

cd "$(dirname "$(readlink -f "$0")")/.."
REPO="${GITHUB_REPOSITORY:-Korkman/macemu-appimage-builder}"
UPSTREAM="kanjitalk755/macemu"

fail() { echo "::error::$*" >&2; exit 1; }
value() { sed -n "s/^$1=//p" "$2"; }

check() {
	local macemu commit ref key upstream sdl build tmp
	macemu=$(sed -n 's/.*MACEMU_REPO:-\([^}]*\)}.*/\1/p' compile)
	commit=$(git ls-remote "$macemu" refs/heads/appimage | cut -f1)
	[ -n "$commit" ] || fail "$macemu has no branch appimage"
	# Build from the tag of this version, so all platforms get the same source if appimage changes meanwhile
	ref=$(git ls-remote "$macemu" 'refs/tags/appimage-*' | awk -v c="$commit" '$1 == c { sub("refs/tags/", "", $2); print $2; exit }')
	[ -n "$ref" ] || fail "$commit in $macemu has no tag appimage-*"
	# everything in this repository which affects the build
	key=$(git ls-files -s compile docker keycodes | grep -v '\.md$' | sha256sum | cut -c1-16)
	upstream=$(curl -fsSL ${GITHUB_TOKEN:+-H "Authorization: Bearer $GITHUB_TOKEN"} \
		"https://api.github.com/repos/${macemu#https://github.com/}/compare/${UPSTREAM%/*}:master...$commit" | jq -r .merge_base_commit.sha)
	sdl=$(sed -n 's/.*--branch release-\(3[0-9.]*\) .*SDL.*/\1/p' docker/Dockerfile)

	tmp=$(mktemp -d)
	cat > "$tmp/new" <<-SOURCES
		MACEMU_REPO=$macemu
		MACEMU_REF=$ref
		MACEMU_COMMIT=$commit
		UPSTREAM_COMMIT=$upstream
		BUILDER_REPO=https://github.com/$REPO
		BUILDER_COMMIT=$(git rev-parse HEAD)
		BUILD_KEY=$key
		SDL_VERSION=$sdl
		UPDATE_INFO=gh-releases-zsync|${REPO%/*}|${REPO#*/}|continuous
	SOURCES
	curl -fsSL -o "$tmp/old" "https://github.com/$REPO/releases/download/continuous/sources.txt" || : > "$tmp/old"
	build=true
	if [ "$(value MACEMU_COMMIT "$tmp/old")" = "$commit" ] && [ "$(value BUILD_KEY "$tmp/old")" = "$key" ] && [ "${FORCE:-}" != true ]; then
		build=false
	fi
	echo "release needed: $build" >&2
	# all platforms are built with the versions which are the latest ones now
	if [ "$build" = true ]; then
		docker/resolve-inputs.sh >> "$tmp/new"
	fi
	{
		echo "build=$build"
		echo "sources<<END_OF_SOURCES"
		cat "$tmp/new"
		echo "END_OF_SOURCES"
	} >> "${GITHUB_OUTPUT:-/dev/stdout}"
	rm -r "$tmp"
}

notes() {
	local new="$1" old="${2:-/dev/null}" macemu upstream upstream_old builder builder_old
	macemu=$(value MACEMU_REPO "$new")
	upstream=$(value UPSTREAM_COMMIT "$new"); upstream_old=$(value UPSTREAM_COMMIT "$old")
	builder=$(value BUILDER_COMMIT "$new"); builder_old=$(value BUILDER_COMMIT "$old")
	cat .github/AUTORELEASE.md
	cat <<-NOTES

		### Built from
		| | Version |
		|---|---|
		| Upstream macemu | [${upstream:0:8}](https://github.com/$UPSTREAM/commit/$upstream) |
		| With our changes | [$(value MACEMU_REF "$new")]($macemu/tree/$(value MACEMU_REF "$new")) ([what they are](https://github.com/$REPO/blob/$builder/docker/build/PATCHES.md)) |
		| This repository | [${builder:0:7}](https://github.com/$REPO/commit/$builder) |
		| SDL | $(value SDL_VERSION "$new") |
	NOTES
	if [ -n "$upstream_old" ]; then
		echo
		echo "### Changes since the previous build"
		if [ "$upstream_old" = "$upstream" ]; then
			echo "- Upstream macemu: none"
		else
			echo "- [Upstream macemu](https://github.com/$UPSTREAM/compare/$upstream_old...$upstream)"
		fi
		if [ "$(value MACEMU_COMMIT "$old")" != "$(value MACEMU_COMMIT "$new")" ]; then
			echo "- [macemu with our changes]($macemu/compare/$(value MACEMU_REF "$old")..$(value MACEMU_REF "$new"))"
		fi
		if [ "$builder_old" = "$builder" ]; then
			echo "- This repository: none"
		else
			echo "- [This repository](https://github.com/$REPO/compare/$builder_old...$builder)"
		fi
	fi
	cat <<-NOTES

		\`sources.txt\` lists the exact versions of everything used in the build. [Repeating the build](https://github.com/$REPO/blob/$builder/BUILD.md#repeating-the-build-of-a-release) with it results in identical AppImages.

		### Checking a download
		\`SHA256SUMS\` contains the checksums. The AppImages and \`sources.txt\`, which lists the exact source versions, also have a signed attestation, which shows that they were built by this repository on GitHub. Check them with the [GitHub CLI](https://cli.github.com/):
		\`\`\`
		gh attestation verify SheepShaver-x86_64.AppImage -R $REPO
		\`\`\`
	NOTES
}

case "${1:-}" in
	check) check ;;
	notes) shift; notes "$@" ;;
	*) echo "usage: release.sh check | notes NEW [ OLD ]" >&2; exit 2 ;;
esac
