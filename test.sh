#!/bin/sh
set -eu
url=${1:?Передайте адрес frontend, например http://127.0.0.1:8081}
i=0
while [ "$i" -lt 12 ]; do
  i=$((i + 1))
  body=$(curl -fsS --max-time 5 "${url%/}/hello?n=$i")
  printf '%s\n' "$body"
  printf '%s' "$body" | grep -Fq '"pod": "backend-' || exit 1
  printf '%s' "$body" | grep -Fq "\"path\": \"/hello?n=$i\"" || exit 1
done
