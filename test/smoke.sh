#!/usr/bin/env bash
# Build and run one sample scraper on a platform image, the way morph.io does.
# Usage: test/smoke.sh <image> <language>
set -euo pipefail

image=$1
language=$2
src="$(cd "$(dirname "$0")/scrapers/$language" && pwd)"
work=$(mktemp -d)
name="buildstep-smoke-$language-$$"

cleanup() {
  docker rm -f "$name" >/dev/null 2>&1 || true
  docker rmi "$name" >/dev/null 2>&1 || true
  rm -rf "$work"
}
trap cleanup EXIT

# morph.io compiles with only the config files and adds the code at run time
mkdir -p "$work/build"
cp -R "$src" "$work/build/app"
mkdir "$work/code"
mv "$work"/build/app/scraper.* "$work/code/"

printf 'FROM %s\nADD app /app\nENV CURL_TIMEOUT 180\nRUN /bin/herokuish buildpack build\n' "$image" >"$work/build/Dockerfile"
docker build --platform linux/amd64 -t "$name" "$work/build"

docker create --platform linux/amd64 --name "$name" "$name" /bin/herokuish procfile start scraper >/dev/null
docker cp "$work/code/." "$name:/app"
docker start --attach "$name"
docker cp "$name:/app/data.sqlite" "$work/data.sqlite"

actual=$(sqlite3 "$work/data.sqlite" 'select name from data')
if [ "$actual" != "hello from $language" ]; then
  echo "FAIL $language: expected 'hello from $language', got '$actual'" >&2
  exit 1
fi
echo "PASS $language on $image"
