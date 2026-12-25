# When the install goes wrong

Read the logs before you change anything. Every command runs in `/opt/mylab`, on the host:

```sh
docker compose ps
docker compose logs --tail 50 master
docker compose logs --tail 50 caddy
```

The release's `docs/site/operations/running.md` and `troubleshooting.md` cover the running master. This page covers the first start.

| What you see | Usually |
| --- | --- |
| `docker compose up` refuses, with `set MYLAB_… in .env` | A required setting is missing from `.env`: the version, the domain, the SMTP host or the sender |
| `manifest unknown` when pulling | No image of that tag: `MYLAB_VERSION` is a release's version *without* the `v`, such as `0.2.0`. Without a release, build the image (`SKILL.md`, step 6) |
| `denied` or `unauthorized` when pulling | From `ghcr.io/analitika-tech/mylab/platform`, which needs no login: the tag isn't a release's, or the release's package isn't public yet, which is for mylab's maintainers to fix. From a mirror in `MYLAB_IMAGE`: it wants a login, `docker login <registry>` on the host, by the person, with a read-only token, never stored here |
| `Pool overlaps with other one on this address space` | The compose network's subnet is taken: set `MYLAB_SUBNET` to a free `/24` |
| `address already in use` on 80 or 443 | Another web server runs on the host. Stop it only with the person's yes |
| The master restarts, or stays `unhealthy` | Its log names the reason, usually a secret file: `ls -ln secrets/` must show `-rw-------` and `10001 10001` for each. The KEK must be 32 random bytes in base64, as `openssl rand -base64 32` writes them |
| `/readyz` answers 503 | The body names the failed check. `kek`: the KEK file is wrong, or isn't the one that wrapped the database's keys. Worker binaries: pull the image again, and recreate the container |
| Caddy logs ACME errors, and `https://` fails | For a public name: the DNS record doesn't point at the host yet, or 80 or 443 is closed in the provider's firewall. Fix that, then `docker compose restart caddy` once. Every failed attempt counts against Let's Encrypt's rate limits, so don't restart in a loop |
| It works on the host, but times out from outside | A firewall between them: the provider's, or the network's. Docker's published ports bypass ufw, so the host's own firewall is rarely the cause |
| A certificate error from outside, with a private name | This machine doesn't trust Caddy's CA yet: `references/private-name.md`, "Trusting the CA". Never `-k` |
| No setup token in the log | Setup is closed already, when `GET /api/v1/setup` answers `{"open":false}`, or the log rotated. While it's open, `docker compose restart master` prints a new one |
| `/setup` answers `invalid_setup_token` | The token of an earlier start. The newest line of the log is the one that counts |
| Runs fail with `runner_unavailable` later | `compose.yaml`'s capabilities were changed. Keep its `cap_drop` and `cap_add` as the release has them |
| The admin's password is lost, or the account locked | The person runs, on the host, `docker compose exec master mylab-master admin reset-password --email <their email> --generate`. It prints a new password once, to them |

## Starting over

A first install that went wrong, before anyone relied on it, can start over. Ask first, as it deletes the master's database:

```sh
docker compose down -v
```

`-v` deletes the volumes: the database, and Caddy's certificates and CA. Keep `secrets/` and `.env` as they are, and start again from `SKILL.md`, step 6. Don't delete `/opt/mylab` itself: its KEK is the one that the person stored.

Once anyone relies on the master, never start over: restore a backup, as the release's backup guide says.
