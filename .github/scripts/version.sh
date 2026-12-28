#!/usr/bin/env bash
# The version to release: the newest entry in CHANGELOG.md, checked.
#   version.sh        prints version=… and release=true|false
# config.yaml still has the last released version, because release.yml raises it
# only once the image is out. When the two are equal, there is nothing to release.
set -euo pipefail
image=dimitrmok/phirepass-ha
cd "$(dirname "$0")/../../phirepass-daemon-ha"
fail() { echo "::error::$1" >&2; exit 1; }

version=$(sed -n 's/^## *//p' CHANGELOG.md | head -1)
released=$(sed -n 's/^version: *//p' config.yaml)
agent=$(sed -n 's|^FROM dimitrmok/phirepass-agent:\([^ ]*\).*|\1|p' Dockerfile)

[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+-[0-9]+$ ]] ||
    fail "The newest entry in CHANGELOG.md is '$version'; expected a version such as 1.3.21-438."
[ "${version#*-}" = "${agent##*.}" ] ||
    fail "CHANGELOG.md says $version, but the Dockerfile has agent $agent: the version should end in -${agent##*.}."

if [ "$version" = "$released" ]; then
    echo "::notice::$version is already released. To release this change, add a new version at the top of CHANGELOG.md." >&2
    release=false
else
    [ "$(printf '%s\n' "$released" "$version" | sort -V | tail -1)" = "$version" ] ||
        fail "CHANGELOG.md says $version, which is older than the released $released."
    status=$(curl -s --retry 3 -o /dev/null -w '%{http_code}' \
        "https://hub.docker.com/v2/repositories/$image/tags/$version/")
    case $status in
        404) ;;
        200) fail "$image:$version is already published, and a published version is never overwritten." ;;
        *) fail "Could not ask Docker Hub about $image:$version (HTTP $status)." ;;
    esac
    release=true
fi
echo "version=$version"
echo "release=$release"
