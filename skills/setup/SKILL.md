---
name: setup
description: First-time setup of mylab. When there's no master yet, it has the install-master skill install one first. Then it installs labctl from the master, logs the person in, fills docs/site/README.md with their infrastructure's facts by interview, and, if they want, creates a first project with servers, a Docker Swarm cluster and connected workers. Use it whenever someone starts with mylab, wants to connect a new machine to a master, or says "/setup", "set me up", "get started", "first run", "onboard me", "connect to our lab", or when labctl is missing or logged out, or docs/site/README.md still has its <...> placeholders, even if they don't say "setup".
compatibility: Needs curl and jq. Installing labctl may need sudo, or a directory in PATH that the person owns. Installing a master is the install-master skill's, with its own needs.
---

# Setup

By the end, the person has:
- a mylab master, installed now or already there;
- a `labctl` that matches it, with a session on it;
- a `docs/site/README.md` that describes their infrastructure;
- if they asked for one, a first project whose cluster is healthy and whose workers are connected.

All of it is recorded.

Setup is often someone's first contact with mylab and with this repository. Explain briefly what each phase is for as you start it. Don't run commands silently.

## 0. Find out what's done already

Check before you change anything. Every phase can be skipped when it's already done:

```sh
labctl version 2>/dev/null || echo "labctl: not installed"
labctl context list 2>/dev/null
labctl auth status 2>/dev/null
grep -c '<' docs/site/README.md   # placeholders left in the site's page
```

If you know the master's URL, ask it what it is: `curl -fsS <url>/version` prints `version`, `cli_version`, `worker_version` and `min_worker_version`. If you don't, ask the person whether they have a mylab master already, which is the address of its web UI, or whether to install one.

Tell the person what you found, and which phases you'll run.

## 1. Install the master, if there's none

Skip this when a master answers. Otherwise, run the `install-master` skill (`skills/install-master/SKILL.md`), and come back here once it's handed over. It decides with the person where the master runs and how it's reached, installs it, has them create the first admin and store the encryption key (the KEK), takes a first backup, and writes "The mylab master" in `docs/site/README.md`.

To only try mylab, without a master that stays up, the dev lab of mylab's README ("Quick start") is quicker, and needs no setup.

## 2. Install labctl from the master

The master serves the `labctl` of its own version, which always fits it. Download it rather than reuse one from elsewhere.

```sh
os=$(uname -s | tr A-Z a-z)                                      # darwin or linux
arch=$(uname -m); case $arch in x86_64) arch=amd64;; aarch64|arm64) arch=arm64;; esac
url=<master URL>
curl -fsSo labctl "$url/api/v1/cli/downloads/$os/$arch"
curl -fsS "$url/api/v1/cli/downloads/$os/$arch/sha256" | shasum -a 256 -c   # Linux: sha256sum -c
sudo install -m 0755 labctl /usr/local/bin/labctl && rm labctl
labctl version          # must equal the master's cli_version
```

- **Without sudo,** install it into a directory of the person's own that's in their `PATH`, such as `~/.local/bin`.
- **On Windows,** use the PowerShell command from mylab's CLI guide. The web UI's **Command line** page shows it with the URL filled in.
- **A certificate error** means that the master uses a private CA. Find its root certificate (`docs/site/README.md`, or ask), and have the device trust it, rather than skipping verification with `-k`. A binary installed without TLS verification could be anyone's. On macOS, `sudo security add-trusted-cert -d -r trustRoot -k /Library/Keychains/System.keychain root.crt`. On Debian and Ubuntu, copy it to `/usr/local/share/ca-certificates/<name>.crt`, then `sudo update-ca-certificates`.
- **A checksum that doesn't match:** stop, and tell the person. Don't install it.

## 3. Log in

```sh
labctl login <master URL>
```

It opens the person's browser, and waits. Only they can approve it: tell them to sign in, check that the page shows the code that `labctl` printed, and choose **Approve**. Without a browser, such as over SSH, add `--no-browser`, and give them the URL to open anywhere.

Then:

```sh
labctl auth status          # who they are, and what they may do
labctl project list
labctl project use <their main project>     # if they have one
```

What they may do decides what's possible later: creating projects, running playbooks and deploying each need their own permissions. If something is missing, say which permission, and who could grant it. The platform's admins can.

## 4. Write down the site

`docs/site/README.md` is how every later skill learns how this company's infrastructure works. Fill it in with the person: follow `references/site-interview.md`, which says what each section needs and where to look before you ask.

Skip what they don't know yet: leave its placeholder, and list it at the end. A section filled with guesses is worse than one left open.

## 5. A first project, if they want one

Ask whether they want one now, unless they already said so. If they do, follow `references/first-project.md`:
- the project and its SSH key;
- the servers, with their host keys checked;
- Swarm's ports opened between the servers;
- the cluster and the workers;
- a check that everything is healthy.

It ends with an empty cluster, ready for a reverse proxy. That's the `deploy` skill's `references/reverse-proxy.md`.

## 6. Check, and record

```sh
labctl inventory --project <project>      # "Attention" should be empty, or each item explained
```

Write `docs/changes/<today>-setup/README.md` from `docs/changes/_template.md`: what was installed and created, the versions, what's still open in `docs/site/README.md`, and what the checks showed. If you created a project, write its docs too, in `projects/<project>/docs/README.md`, with a `README.md` beside `docs/` as a pointer to them (`references/first-project.md`, step 7). Then run `scripts/check.sh`: mylab serves the docs, and it checks their layout and links.

Finish with a short summary for the person: what works now, what's left, and the next step, usually `/deploy`.
