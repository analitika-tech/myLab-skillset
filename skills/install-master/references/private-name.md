# A private name, with Caddy's own CA

For a master that's reached on a LAN or a VPN only, whose name Let's Encrypt can't check. Caddy then issues the master's certificate from a CA of its own, `tls internal`. Everything that talks to the master must trust that CA: people's browsers and `labctl`, every managed server's worker, and the workers of a connected Kubernetes cluster.

The name must still resolve, for people and for the managed servers, on the LAN's or the VPN's DNS. `docs/site/README.md`, "Names and DNS", says how a record is added here.

## The overrides

Upgrades replace `compose.yaml` and `Caddyfile`, so the change goes in two files of the site's own, beside them in `/opt/mylab`:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'bash -s' <<'EOF'
set -euo pipefail
cd /opt/mylab
cat >Caddyfile.local <<'CADDY'
# The name is private, so Let's Encrypt can't check it: Caddy issues the
# certificate from its own CA, whose root the managed servers trust.
{$MYLAB_DOMAIN} {
	tls internal
	reverse_proxy {$MYLAB_UPSTREAM:master:8080}
}
CADDY
cat >compose.local.yaml <<'YAML'
services:
  caddy:
    volumes:
      - ./Caddyfile.local:/etc/caddy/Caddyfile:ro
YAML
grep -q '^COMPOSE_FILE=' .env || echo 'COMPOSE_FILE=compose.yaml:compose.local.yaml' >>.env
EOF
```

Compose merges the volumes by their path in the container, so `Caddyfile.local` takes the place of the release's `Caddyfile`. Check what it makes of them before you start: `docker compose config | grep -A1 Caddyfile`. If `.env` sets `COMPOSE_FILE` already, add `compose.local.yaml` to its list instead.

Keep the release's `Caddyfile` in mind at each upgrade: when a release changes it, bring the change into `Caddyfile.local`.

## The CA's life

Caddy keeps the CA in its `caddy-data` volume. Its root lasts about ten years, and the certificates that it issues renew by themselves. Losing the volume means a new CA, which every device and server must trust again, so back the volume up with the host, or at least keep the root's fingerprint, which tells you when it changed.

## Trusting the CA

Once the master runs, fetch the root, which is public:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'cd /opt/mylab && docker compose exec -T caddy cat /data/caddy/pki/authorities/local/root.crt' >site/master/root-ca.crt
openssl x509 -in site/master/root-ca.crt -noout -subject -enddate -fingerprint -sha256
```

Note its SHA-256 fingerprint in `docs/site/README.md`, "The mylab master". Then:

- **This machine,** for `curl` and `labctl`: ask first, as it changes what the machine trusts. On macOS, `sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain site/master/root-ca.crt`. On Debian and Ubuntu, copy it into `/usr/local/share/ca-certificates/` with a `.crt` name, then `sudo update-ca-certificates`. Until then, check with `curl --cacert site/master/root-ca.crt`.
- **People's devices:** each must trust it the same way, for the browser and `labctl`. Firefox keeps its own list: import it in its certificate settings. Tell the person, and write it in `docs/site/README.md`, "TLS for services", for whoever joins later.
- **Managed servers:** each must trust it before `worker-install`, which downloads the worker from the master. `SKILL.md`, step 11, stores the root as the platform variable `MASTER_ROOT_CA`. Then, in each project, before its first `worker-install`, and again after adding a server, this skill's playbook installs it on the project's servers. Debian and Ubuntu only; running it again changes nothing:

  ```sh
  labctl playbook create trust-master-ca -f skills/install-master/assets/trust-master-ca.yml \
    --description "Makes the servers trust the mylab master's CA" --project <project>
  labctl run trust-master-ca --follow --project <project>
  ```

  Copy it to `projects/<project>/playbooks/trust-master-ca.yml` too, so that the project's files have it, and GitOps keeps it.
- **A connected Kubernetes cluster:** `labctl cluster connect --ca-file site/master/root-ca.crt` gives it to the workers in the cluster.

Never work around a certificate error with `-k`, `--allow-insecure` or a checksum skipped: a binary or a session that wasn't verified could be anyone's.
