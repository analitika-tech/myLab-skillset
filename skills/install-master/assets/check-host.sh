#!/usr/bin/env bash
# check-host: checks a Linux host before a mylab master is installed on it,
# and changes nothing. It prints one line per check: "ok:", "warn:" or
# "fail:", then what to do about it.
#
# Usage, from the repository's root, over SSH, once the host's key is checked:
#
#   ssh -o StrictHostKeyChecking=yes <user>@<host> bash -s -- <domain> \
#     < skills/install-master/assets/check-host.sh
#
# or on the host itself: bash check-host.sh <domain>
#
# Changes: nothing. It reads the system, and makes one HTTPS request, to
# Let's Encrypt's directory, which Caddy will reach anyway.
# Needs: bash, and what a Linux server has. It uses sudo -n only where it
# helps, and never asks for a password.
# Safe to run again: yes.
set -euo pipefail

domain="${1:-}"
ok() { echo "ok:   $*"; }
warn() { echo "warn: $*"; }
fail() { echo "fail: $*"; }
have() { command -v "$1" >/dev/null 2>&1; }

# The system.
os="$(uname -s)" arch="$(uname -m)"
case "$os/$arch" in
Linux/x86_64 | Linux/aarch64) ok "$os $arch" ;;
*) fail "$os $arch: the master's image is for Linux on amd64 or arm64" ;;
esac
if [[ -r /etc/os-release ]]; then
	# shellcheck disable=SC1091
	ok "$(. /etc/os-release && echo "${PRETTY_NAME:-unknown distribution}")"
fi
cpus="$(nproc 2>/dev/null || echo 0)"
mem_mb="$(awk '/^MemTotal:/ {print int($2 / 1024)}' /proc/meminfo 2>/dev/null || echo 0)"
if ((cpus >= 2 && mem_mb >= 3500)); then
	ok "$cpus CPUs, $mem_mb MB of memory"
else
	warn "$cpus CPUs, $mem_mb MB of memory: 2 CPUs and 4 GB run a small installation well"
fi
for dir in / /var/lib/docker; do
	[[ -d "$dir" ]] || continue
	free_gb="$(df -Pk "$dir" | awk 'NR == 2 {print int($4 / 1048576)}')"
	if ((free_gb >= 10)); then
		ok "$free_gb GB free on $dir"
	else
		warn "$free_gb GB free on $dir: the image, the database and the backups need room"
	fi
done
if have timedatectl; then
	if [[ "$(timedatectl show -p NTPSynchronized --value 2>/dev/null)" == yes ]]; then
		ok "the clock is synchronized"
	else
		warn "the clock isn't synchronized: TLS needs it (timedatectl set-ntp true)"
	fi
fi

# Docker.
if have docker; then
	if server="$(docker version --format '{{.Server.Version}}' 2>/dev/null)"; then
		ok "Docker Engine $server, usable by $(id -un)"
	elif sudo -n docker version >/dev/null 2>&1; then
		warn "Docker runs, but only with sudo: add $(id -un) to the docker group, or run docker with sudo"
	else
		fail "the docker CLI is here, but its engine doesn't answer $(id -un)"
	fi
	if compose="$(docker compose version --short 2>/dev/null)"; then
		ok "Docker Compose $compose"
	else
		fail "no Docker Compose v2 plugin (docker compose version)"
	fi
	if docker buildx version >/dev/null 2>&1; then
		ok "buildx, which a development build needs"
	else
		warn "no buildx: only a development build needs it"
	fi
else
	fail "no Docker: install Docker Engine and its Compose plugin from Docker's repository"
fi
for tool in git openssl curl; do
	if have "$tool"; then ok "$tool"; else fail "no $tool"; fi
done
if have make; then ok "make"; else warn "no make: only a development build needs it"; fi

# Ports 80 and 443, which Caddy publishes.
if have ss; then
	busy="$(ss -Hltun 2>/dev/null | awk '{print $1, $5}' | grep -E '[:.](80|443)$' || true)"
	if [[ -z "$busy" ]]; then
		ok "nothing listens on 80 or 443"
	else
		fail "something listens on 80 or 443, which Caddy needs: $(echo "$busy" | tr '\n' ' ')"
	fi
fi

# The compose network's default subnet.
if have ip; then
	if ip -4 route 2>/dev/null | grep -q '^172\.30\.'; then
		warn "a route of the host is in 172.30.0.0/24: set MYLAB_SUBNET to another range"
	else
		ok "172.30.0.0/24, the compose network's default, is free"
	fi
fi

# A firewall on the host. Docker's published ports bypass ufw, so it doesn't
# block Caddy, but say what's there.
if have ufw && sudo -n ufw status >/dev/null 2>&1; then
	ok "ufw: $(sudo -n ufw status | head -1)"
fi

# Where an earlier attempt left files.
if [[ -e /opt/mylab ]]; then
	warn "/opt/mylab exists already: look before you copy anything over it, and never replace its secrets/"
else
	ok "/opt/mylab doesn't exist yet"
fi

# The domain.
if [[ -n "$domain" ]]; then
	resolved="$(getent ahosts "$domain" 2>/dev/null | awk '{print $1}' | sort -u | tr '\n' ' ' || true)"
	mine="$(ip -o addr show 2>/dev/null | awk '{sub(/\/.*/, "", $4); print $4}' | tr '\n' ' ' || true)"
	if [[ -z "$resolved" ]]; then
		fail "$domain doesn't resolve here: add its DNS record first"
	else
		ok "$domain resolves to $resolved"
		echo "      the host's own addresses: $mine"
		echo "      behind NAT, compare with the public address that the provider shows"
	fi
fi

# Let's Encrypt, for a public name.
if have curl; then
	if curl -fsS -o /dev/null --max-time 10 https://acme-v02.api.letsencrypt.org/directory; then
		ok "Let's Encrypt answers, for a public name's certificate"
	else
		warn "Let's Encrypt doesn't answer from here: a public name's certificate needs it"
	fi
fi
