#!/usr/bin/env bash
# Fail if a built program could open a network connection: it must not import any system call or
# framework that reaches one, nor name a web client.
#
#   scripts/check-offline.sh <program>…
set -euo pipefail

calls='_(connect|connectx|getaddrinfo|gethostbyname2?|sendto|res_n?query|res_9_n?query|nw_connection_create|CFSocketConnectToAddress|CFStreamCreatePairWithSocketToHost|CFHTTPMessageCreateRequest|SSL_connect|curl_easy_init)$'
frameworks='/(CFNetwork|Network|WebKit|libcurl[^/]*|libssl[^/]*|libnetwork[^/]*)( |\.dylib| \()'
clients='(reqwest|hyper|rustls|ureq|isahc|curl)-[0-9]+\.[0-9]+|NSURLSession|NSURLConnection'

failed=0
for program in "$@"; do
  for check in "calls:$(nm -u "$program" | grep -E "$calls" || true)" \
    "frameworks:$(otool -L "$program" | grep -E "$frameworks" || true)" \
    "clients:$(strings -a "$program" | grep -oE "$clients" | sort -u || true)"; do
    found="${check#*:}"
    if [[ -n "$found" ]]; then
      echo "$program: ${check%%:*}: $found" >&2
      failed=1
    fi
  done
done
[[ "$failed" == 0 ]] && echo "No way to open a connection: $*"
exit "$failed"
