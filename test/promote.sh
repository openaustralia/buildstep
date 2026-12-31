#!/usr/bin/env bash
# Checks script/promote against a throwaway registry, so nothing real is touched.
set -euo pipefail
cd "$(dirname "$0")/.."

registry=$(docker run --detach --publish 127.0.0.1::5000 registry:2)
trap 'docker rm --force --volumes "$registry" >/dev/null' EXIT
host=$(docker port "$registry" 5000/tcp)
for _ in $(seq 30); do curl -fsS "http://$host/v2/" >/dev/null 2>&1 && break; sleep 1; done

publish() { # <ref> <content>
  printf 'FROM scratch\nLABEL content=%s\n' "$2" | docker build --quiet --tag "$1" - >/dev/null
  docker push --quiet "$1" >/dev/null
  docker rmi "$1" >/dev/null
}
digest() { docker buildx imagetools inspect "$1" --format '{{.Manifest.Digest}}'; }
tags() { curl -fsS "http://$host/v2/$1/tags/list"; }
check() { # <description> <expected> <actual>
  [ "$2" = "$3" ] || { echo "FAIL: $1: expected '$2', got '$3'"; exit 1; }
  echo "PASS: $1"
}
tagged() { tags "$1" | grep -oE "\"$2-[0-9]{8}-[0-9]{6}\"" | tr -d '"'; }

image=$host/replace
publish "$image:heroku-24" old
publish "$image:heroku-24-rc" new
old=$(digest "$image:heroku-24")
new=$(digest "$image:heroku-24-rc")
script/promote "$image" heroku-24 "$new"
check "the live tag is now the release candidate" "$new" "$(digest "$image:heroku-24")"
check "the promoted image has a dated tag" "$new" "$(digest "$image:$(tagged replace heroku-24)")"
check "the replaced image is kept" "$old" "$(digest "$image:$(tagged replace heroku-24-replaced)")"

image=$host/first
publish "$image:heroku-26-rc" first
script/promote "$image" heroku-26 "$(digest "$image:heroku-26-rc")"
check "a platform with no live tag yet can be promoted" "$(digest "$image:heroku-26-rc")" "$(digest "$image:heroku-26")"

image=$host/missing
publish "$image:heroku-24" live
live=$(digest "$image:heroku-24")
if script/promote "$image" heroku-24 "$live"; then echo "FAIL: promoting without a release candidate succeeded"; exit 1; fi
check "with no release candidate the live tag is left alone" "$live" "$(digest "$image:heroku-24")"
check "with no release candidate no other tags are added" '{"name":"missing","tags":["heroku-24"]}' "$(tags missing)"

image=$host/moved
publish "$image:heroku-24" live
publish "$image:heroku-24-rc" tried
tried=$(digest "$image:heroku-24-rc")
publish "$image:heroku-24-rc" untried
live=$(digest "$image:heroku-24")
if script/promote "$image" heroku-24 "$tried"; then echo "FAIL: promoting a release candidate that has since changed succeeded"; exit 1; fi
check "a release candidate that changed since it was tried is not promoted" "$live" "$(digest "$image:heroku-24")"
check "a refused promotion adds no tags" 2 "$(tags moved | grep -oE '"heroku-24[^"]*"' | wc -l | tr -d ' ')"

image=$host/unsaved
publish "$image:heroku-24" live
publish "$image:heroku-24-rc" new
live=$(digest "$image:heroku-24")
new=$(digest "$image:heroku-24-rc")

promote_failing_on() ( # <docker arguments to fail, as a glob>
  export FAIL_ON=$1
  docker() {
    if [[ $* == $FAIL_ON ]]; then echo "forced failure: docker $*" >&2; return 1; fi
    command docker "$@"
  }
  export -f docker
  script/promote "$image" heroku-24 "$new"
)

if promote_failing_on "* inspect $image:heroku-24"; then echo "FAIL: promoting when the live tag can't be read succeeded"; exit 1; fi
check "an unreadable live tag is left alone" "$live" "$(digest "$image:heroku-24")"
if promote_failing_on "* create *:heroku-24-replaced-*"; then echo "FAIL: promoting when the live image can't be kept succeeded"; exit 1; fi
check "a live image that can't be kept is left alone" "$live" "$(digest "$image:heroku-24")"
check "a promotion that fails part way adds no tags" 2 "$(tags unsaved | grep -oE '"heroku-24[^"]*"' | wc -l | tr -d ' ')"
