---
name: install-master
description: Install a mylab master on a Linux server. Checks the server, picks the release, lays out /opt/mylab from the release's deploy/, creates the encryption key and the mail password on the host so that neither passes through the conversation, sets up TLS (a public name with Let's Encrypt, or a private one with Caddy's own CA), starts the master and checks it from outside, has the person create the first admin, takes a first backup, installs labctl here and logs the person in, and records the installation and its upgrade procedure in this repository. The onboarding skill ends by starting it. Use it whenever someone wants to install, deploy, self-host or set up a mylab master, says "/install-master", "install mylab on <host>", "deploy the master", "put mylab on our server", or "let's install it". Not for upgrading a master that runs (/upgrade-master).
compatibility: Needs a Linux host, amd64 or arm64, that it reaches over SSH with a user who may use sudo, or that it runs on. The host needs Docker Engine with the Compose v2 plugin, which it installs on approval. The person needs a domain name, an SMTP account (or placeholders for a trial) and a password manager. Uses ssh, curl and openssl here.
argument-hint: "[the host, and the master's domain]"
---

# Install the master

By the end, the person has:
- a master at `https://<domain>`, healthy, which answers from outside the host over its real name and TLS;
- a first admin, which they created themselves, so that its password never passed through you;
- the master's encryption key (the KEK) in their password manager;
- a first backup, off the host;
- this repository describing it: `docs/site/README.md`'s "The mylab master", the master's files in `site/master/`, and a record.

**The release's own guide is the authority.** mylab's `docs/site/operations/install.md`, in the clone of the version that you install, has the exact steps of that version. This skill adds the decisions, the checks and the recording around it. Where the two differ, follow the guide, and say so in the record.

Explain each phase briefly as you start it. Installing the master is often the person's first contact with mylab.

## 0. What's there already

- **A master already?** If `docs/site/README.md` names a master's URL, ask it: `curl -fsS <url>/version`. One that answers is installed: this skill isn't for it. Upgrades are `/upgrade-master`'s, and `references/labctl.md` connects this machine to it.
- **Only trying mylab?** Point the person to the dev lab instead: mylab's README, "Quick start", runs the master, servers to manage and a mail catcher in containers on their machine, with `make lab-up`. This skill is for a master that stays up.
- **The host and the name:** if the request doesn't give them, ask. When `/onboarding` started this skill, it has the person's answers already: don't ask again.

## 1. Decide, with the person

Ask once, with what you'll do. Take the defaults where they say nothing, and say which you took.

| Decision | Default | Otherwise |
| --- | --- | --- |
| **Where it runs** | A Linux server of theirs, over SSH. 2 vCPUs and 4 GB run a small installation well. Every managed server's worker connects *to* the master, so they must all reach it on 443 for as long as they're managed | This machine, when it's that server: the same steps, without `ssh` |
| **How it's reached, and its TLS** | A public name, with a certificate from Let's Encrypt: a DNS record that points at the host, and 80/tcp, 443/tcp and 443/udp open to the internet. The release's files do this as they are | A private name, on a LAN or a VPN, with Caddy's own CA: `references/private-name.md` |
| **Mail** | Their SMTP account: host, port, user, TLS (`starttls`, or `tls` on 465), and the sender. The master sends invites and sign-in links with it | For a trial, placeholders. The master starts, and the first admin needs no mail, but nobody else can be invited. The record says so |
| **The version** | The newest release: `git ls-remote --tags --refs https://github.com/analitika-tech/mylab 'v*'`. A stable one, unless `docs/site/README.md` says that the site takes pre-releases | With no release yet, `main`'s development build, built on the host. Tell the person that no release vouches for it |
| **The image's registry** | GitHub's container registry: `ghcr.io/analitika-tech/mylab/platform`, `compose.yaml`'s default, which anyone pulls without a login | A mirror of the site's own, in `MYLAB_IMAGE` |

Write the decisions into `docs/site/README.md`, "The mylab master", as you go.

Then ask the one approval that covers the install: what you'll change on the host (Docker if it's missing, `/opt/mylab`, the containers on 80 and 443), and what the person will do themselves: type the SMTP password, store the KEK, create the admin. DNS records and firewall rules outside the host reach beyond mylab: list them in the same question, or leave them to the person.

## 2. Check the server

**Its host key first.** That's the only defence against a machine in the middle:

```sh
ssh-keyscan -t ed25519 <host> 2>/dev/null >known_host && ssh-keygen -lf known_host
```

Compare the fingerprint with one obtained another way: the provider's console, the VM's creation output, or the person running `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` on the host. Only if they match, add it to `~/.ssh/known_hosts`, and connect with `-o StrictHostKeyChecking=yes` from then on. If they don't match, stop, and tell the person.

**Then the host itself,** with this skill's read-only check:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> bash -s -- <domain> < skills/install-master/assets/check-host.sh
```

Act on each `fail:` before going on:
- **No Docker:** install Docker Engine and its Compose plugin from Docker's apt repository, the way Docker's documentation shows for the distribution. It's in the approval of step 1.
- **Docker only with sudo:** adding the user to the `docker` group makes it root-equivalent: ask, or run `docker` with `sudo` throughout.
- **Something on 80 or 443:** stop, and ask. Caddy needs both.
- **The domain doesn't resolve, or not to this host:** the DNS record comes first. Let's Encrypt fails, and counts the failures against a rate limit, while it's wrong.

The check can't see a cloud provider's firewall. For a public name, ask the person whether 80 and 443 are open to the internet there.

`sudo` over SSH may ask for a password, which you can't type: `ssh <user>@<host> sudo -n true` tells you. If it fails, give the person the commands that need `sudo`, to run in their own terminal, and wait.

## 3. Lay out the files

Copy the release's `deploy/` to `/opt/mylab`. Without a release, leave out `--branch`, and keep the clone: step 6 builds the image from it.

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'bash -s' <<'EOF'
set -euo pipefail
test ! -e /opt/mylab || { echo "/opt/mylab exists already" >&2; exit 1; }
rm -rf /tmp/mylab && git clone --depth 1 --branch v<version> https://github.com/analitika-tech/mylab.git /tmp/mylab
sudo mkdir -p /opt/mylab && sudo cp -R /tmp/mylab/deploy/. /opt/mylab/ && sudo chown -R "$USER" /opt/mylab
EOF
```

If `/opt/mylab` exists, look at it with the person before anything else. Never write over its `secrets/`: a KEK that's replaced loses every secret that it encrypted.

Don't edit `compose.yaml` or `Caddyfile`: upgrades replace them. What's this site's own goes in overrides beside them, such as `compose.local.yaml`, named in `.env`'s `COMPOSE_FILE`, which upgrades leave alone.

## 4. The secrets

They're written on the host, so that they never pass through this conversation or this repository.

**The KEK,** which you create without ever reading it:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'cd /opt/mylab && mkdir -m 0700 secrets && (umask 077 && openssl rand -base64 32 >secrets/mylab_kek)'
```

**The SMTP password,** which the person types. Give them these steps, to run in a terminal of their own: `ssh -t <user>@<host>`, then `cd /opt/mylab`, then the prompt block of the release's install guide, which asks `SMTP password:` without echo. For a trial without mail, write a placeholder yourself: `(umask 077 && echo unused >secrets/smtp_password)`.

**Then both belong to uid 10001,** the master's:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'cd /opt/mylab && sudo chown 10001:10001 secrets/mylab_kek secrets/smtp_password && ls -ln secrets/'
```

Each shows as `-rw-------`, owned by `10001 10001`.

**The KEK's copy.** It encrypts the keys of every secret in the database, and is needed to read every backup: lose it, and they're lost. Have the person copy it into their password manager now, from their own terminal, with `ssh -t <user>@<host> sudo cat /opt/mylab/secrets/mylab_kek`. Don't print it yourself. Don't go on until they say that it's stored. Record *where* it's kept, never its value, and keep it apart from the backups: whoever has both has every secret.

## 5. Configure it

Write `.env` from `.env.example`. It never holds a secret, so you may write it, and show it to the person:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'bash -s' <<'EOF'
set -euo pipefail
cd /opt/mylab && cp .env.example .env
sed -i \
  -e 's|^MYLAB_VERSION=.*|MYLAB_VERSION=<version>|' \
  -e 's|^MYLAB_DOMAIN=.*|MYLAB_DOMAIN=<domain>|' \
  -e 's|^MYLAB_SMTP_HOST=.*|MYLAB_SMTP_HOST=<smtp host>|' \
  -e 's|^MYLAB_SMTP_PORT=.*|MYLAB_SMTP_PORT=<587 or 465>|' \
  -e 's|^MYLAB_SMTP_USERNAME=.*|MYLAB_SMTP_USERNAME=<smtp user>|' \
  -e 's|^MYLAB_SMTP_TLS=.*|MYLAB_SMTP_TLS=<starttls or tls>|' \
  -e 's|^MYLAB_MAIL_FROM=.*|MYLAB_MAIL_FROM=<sender>|' \
  .env
cat .env
EOF
```

- **The sender** is a name and an address, such as `mylab <mylab@example.com>`. A value with `|` or `&` needs escaping in `sed`: write that line in an editor instead.
- **`MYLAB_SUBNET`:** change it when `check-host.sh` warned that `172.30.0.0/24` overlaps one of the host's networks.
- **A private name:** add the overrides of `references/private-name.md` now.
- **Any other setting** of the release's Configuration page goes in the master's `environment` in `compose.local.yaml`, never in `compose.yaml`.

## 6. The image

**A release:** `docker compose pull`, in `/opt/mylab`.

**Without a release,** build `main`'s image on the host, from the clone of step 3. It needs GNU Make, Git and buildx, and takes a few minutes:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'make -C /tmp/mylab image && cd /opt/mylab && sed -i -e "s|^MYLAB_VERSION=.*|MYLAB_VERSION=dev|" -e "s|^# *MYLAB_IMAGE=.*|MYLAB_IMAGE=mylab-platform|" .env && grep -E "^MYLAB_(IMAGE|VERSION)=" .env'
```

## 7. Start it, and check it from outside

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'cd /opt/mylab && docker compose up -d && sleep 30 && docker compose ps'
```

The master turns `healthy` within a minute. Then check it from here, not from the host, the way people and servers will meet it. Never with `-k`: with a private CA, give `--cacert site/master/root-ca.crt` after step 9.

```sh
curl -fsS https://<domain>/readyz       # {"status":"ok",...}
curl -fsS https://<domain>/version      # the version that you chose
curl -sSI http://<domain>/ | head -1    # a redirect to https
echo | openssl s_client -connect <domain>:443 -servername <domain> 2>/dev/null | openssl x509 -noout -issuer -enddate
```

The issuer is Let's Encrypt for a public name, and Caddy's local authority for a private one. If something fails, `references/troubleshooting.md`.

## 8. The first admin

Until an admin exists, setup is open to whoever holds the setup token, which the master prints in its log. So the token doesn't go through the conversation either: have the person fetch it themselves, in their own terminal:

```sh
ssh <user>@<host> "cd /opt/mylab && docker compose logs master | grep -o 'setup token mlb_[a-z2-7]*'"
```

Then they open `https://<domain>/setup`, and create the admin with their own email address and password. Setup closes for good once they have. Check it:

```sh
curl -fsS https://<domain>/api/v1/setup    # {"open":false}
```

A restart of the master before that makes a new token. Suggest that the admin turns on two-factor authentication, on their account page, right away: this account can do everything.

## 9. A private CA: its root

Only for a private name: `references/private-name.md`, "Trusting the CA". It saves the root as `site/master/root-ca.crt`, and has this machine and the person's devices trust it. The managed servers' part comes once `labctl` is logged in, in step 11.

## 10. A first backup

Take one now, so that the procedure is known to work before it's needed:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'bash -s' <<'EOF'
set -euo pipefail
cd /opt/mylab
name="mylab-$(date -u +%Y%m%dT%H%M%SZ).db"
docker compose exec -T master mylab-master backup --out "/tmp/$name"
docker compose cp "master:/tmp/$name" "./$name"
docker compose exec -T master rm "/tmp/$name"
ls -l "$name"
EOF
```

Move it off the host, to where `docs/site/README.md` says backups go. If there's no plan for regular backups yet, ask where this one goes, and write a ticket. A backup holds the secrets encrypted, so it's useless without the KEK, but keep it as private as the KEK all the same. A master without backups loses every project's settings, keys and secrets with its disk.

## 11. labctl on this machine

Install `labctl` from the new master, and have the person approve its login in their browser: `references/labctl.md`. The person is the master's only admin, so `labctl auth status` shows them holding every permission.

**A private CA:** store its root as a platform variable now, so that every project's servers can trust it before their workers are installed, with this skill's `trust-master-ca` playbook (`references/private-name.md`, "Trusting the CA"):

```sh
labctl platform-variable create MASTER_ROOT_CA --value-file site/master/root-ca.crt \
  --description "The mylab master's root CA, which managed servers must trust"
```

## 12. Record

- **`docs/site/README.md`, "The mylab master":**
  - the URL, the host and its SSH user, and the TLS;
  - the files: `/opt/mylab`, and which overrides it has;
  - the backups, and where the KEK is kept, apart from them;
  - where new versions come from, `https://github.com/analitika-tech/mylab/releases`, and which releases the site takes;
  - how it's upgraded, which `/upgrade-master` follows. Take it from the release's upgrade guide, for this host: a backup; the new version in `.env`; the new release's `deploy/` copied over `/opt/mylab`, which leaves the overrides alone; `docker compose pull && docker compose up -d`; `/version`; then the release notes' steps, such as `worker-install` in every project. Without a release: build `main` again, as the upgrade guide's "Before the first release" says.
- **`site/master/`:** copies of `.env` and of each override, such as `compose.local.yaml` and `Caddyfile.local`, fetched with `scp`, and the private CA's root. Never anything from `secrets/`. `docs/site/master/README.md` says what's there.
- **`docs/changes/<today>-install-master/README.md`,** from `docs/changes/_template.md`: the decisions, the version, what you changed on the host, what the person did themselves, and every check with what it showed.
- **`docs/decisions/<today>-master-tls/README.md`,** when the TLS was a real choice between a public and a private name.
- **Tickets,** for what's left: regular backups, real mail settings after placeholders, the first release after a development build.

Then `scripts/check.sh`.

## 13. Hand over

Finish with a short summary: the URL, the version, where the KEK and the backup are (the places, never the values), and what's left. Then what's next:
- **A first project,** in the web UI or with `labctl`: mylab's Concepts page, "A new server, in order", and its guides to forming a Swarm or a Kubernetes cluster, or connecting one. The project's files and docs go in `projects/<project>/`, as `projects/README.md` says.
- **`/gitops`,** once this repository is on a forge that the master reaches: mylab then serves `docs/` as the company's docs, and follows the playbooks, stacks and resources here.
- **`/upgrade-master`,** when a new release is out.
