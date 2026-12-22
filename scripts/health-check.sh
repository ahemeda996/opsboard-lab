#!/usr/bin/env bash
set -euo pipefail
URL="${1:?usage: health-check.sh http://host/}"
code=$(curl -s -o /dev/null -m 5 -w "%{http_code}" "$URL" || echo 000)
echo "$URL -> $code"
[ "$code" = "200" ]
