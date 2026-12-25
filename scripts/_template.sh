#!/usr/bin/env bash
# <What it does, in a sentence: "Adds a DNS record for a service on the gateway.">
#
# Usage: scripts/<name>.sh <ARGS> [--apply]
#   Without --apply, it checks everything and prints what it would change.
#
# Changes:  <what it changes, and where: "a record in dnsmasq on gw-1, after a backup">
# Needs:    <tools and credentials: "jq; the VPN token in $VPN_TOKEN_FILE">
# Re-runs:  <safe: running it again changes nothing>
set -euo pipefail

die() { echo "error: $*" >&2; exit 1; }

[ $# -ge 1 ] || die "usage: scripts/<name>.sh <ARGS> [--apply]"
name=$1 apply=0
[ "${2:-}" != --apply ] || apply=1

command -v jq >/dev/null || die "jq is missing"

# A secret comes from a file outside the repository, named by an environment
# variable, and goes on through stdin: never as an argument, never printed.
TOKEN_FILE=${TOKEN_FILE:-$HOME/.config/<company>/<service>-token}
[ -r "$TOKEN_FILE" ] || die "no token in $TOKEN_FILE: set TOKEN_FILE, or put it there"

api() {   # api METHOD PATH [JSON]
  printf 'Authorization: Bearer %s\n' "$(tr -d ' \r\n' < "$TOKEN_FILE")" |
    curl -sS -m 20 --fail-with-body -X "$1" -H @- -H 'Accept: application/json' \
      ${3:+-H 'Content-Type: application/json' --data "$3"} "https://<api>$2"
}

existing=$(api GET "/things?name=$name" | jq -r '.[0].id // empty')
if [ -n "$existing" ]; then
  echo "already there: $name"
elif [ "$apply" = 0 ]; then
  echo "DRY RUN: would add $name"
else
  api POST /things "$(jq -n --arg n "$name" '{name: $n}')" >/dev/null
  echo "added: $name"
fi
