# Scripts

Scripts that people and agents keep and run again, for this site. Agents write many scripts while they work, and most should be thrown away. This file says which to keep, where they go, how they look, and lists every one.

## Script, playbook, or neither?

| The work | Use |
| --- | --- |
| Runs on servers that a mylab project manages | **A playbook** in `projects/<project>/playbooks/`, run with `labctl run`. mylab runs it with the project's SSH key and variables, records and audits it, and nobody needs SSH access of their own |
| Acts on something that mylab doesn't manage: a VPN's API, DNS on a gateway, a hypervisor's API, the master's host | **A script** here, or in `projects/<project>/scripts/` when it belongs to one project |
| Happens once, such as an investigation or a measurement | **Neither:** keep it outside the repository, in the agent's scratch space or `tmp/`, which git ignores. Its result goes into the record, not the script |

When a script keeps being run against a project's servers, turn it into a playbook. When a one-off is needed a second time, keep it, following the rules below.

## Where

- `scripts/`: for the whole site, such as DNS, VPN access, or the master's host.
- `projects/<project>/scripts/`: for one project, listed in that project's `docs/README.md`.
- A script that runs on a remote host is a pair: `<name>.sh` runs locally, and sends `<name>.remote.sh` to the host with `ssh ... bash -s`. The remote part is then reviewed like any file, rather than hidden in a quoted string.

## How a script looks

Start from `_template.sh`. The rules, and why:

1. **`#!/usr/bin/env bash` and `set -euo pipefail`.** Agents often run in zsh or on macOS, where unquoted variables aren't split and `sed -i` differs. One shell, and stopping at the first error, avoid surprises.
2. **A header:** what it does, its usage, what it changes, what it needs (tools, credentials), and whether running it again is safe. The header is its documentation, and `check.sh` reads it.
3. **Verb-noun names,** for one job each: `add-dns.sh`, `grant-vpn-access.sh`, `rotate-registry-token.sh`.
4. **A dry run unless `--apply` is given.** Without `--apply`, it checks everything and prints what it would change. A person, or an agent, can see the effect before it happens.
5. **Idempotent:** running it again changes nothing, and says `already there:` for what exists.
6. **One line per change:** `added: …`, `already there: …`, `DRY RUN: would …`. Errors go to stderr, through `die`, with what to do.
7. **Secrets never as arguments or in files here.** Arguments show in `ps` and in shell history. Read a secret from a file outside the repository, named by an environment variable with a default, or from the password manager's command line, and pass it on through stdin (`curl -H @-`, `ssh ... bash -s`). Never print it.
8. **Strict about who's on the other end:** `ssh -o StrictHostKeyChecking=yes`, `curl` without `-k`. Trusting an unknown host or certificate once makes it the norm.
9. **Its tools checked first:** `command -v jq >/dev/null || die "jq is missing"`.

## Referencing a script

A README that tells people to run a script links to it, and shows the command with `--apply` and without. Every kept script is in the index below, or in its project's `docs/README.md`, so none is orphaned.

## Checking

```sh
scripts/check.sh
```

It checks every script under `scripts/` and `projects/*/scripts/`:
- its first lines and its header;
- that the index lists it;
- shellcheck, when it's installed.

And, as mylab serves the docs:
- that `docs/` and each `projects/<project>/docs/` hold no Markdown file but `README.md` and `_template.md`;
- that each project has its `docs/README.md`, and a `README.md` that links to it;
- that every relative link in a Markdown file, to a script or anything else, leads to a file or folder that exists.

Run it before committing, and in CI.

## Index

| Script | What it does | Changes | Needs |
| --- | --- | --- | --- |
| [`check.sh`](check.sh) | Checks the scripts against this file's rules, the docs' layout, and the Markdown files' links | nothing | bash, awk; shellcheck if installed |
