# Our site

<!--
The skills read this page before they act. It says how *this* company's
infrastructure works, which no generic skill can know. The skills fill it in
with you as they go: install-master the master, gitops the GitOps section,
and the rest when a task first needs it. Until then, the <...> placeholders
tell the skills to ask.

Facts and procedures only: never a secret's value. Name a secret, and say
where it lives. Keep it current: a wrong fact here is worse than a missing one.
When it grows, give a topic a page of its own, in a folder below this one,
such as network/README.md, and link it from here.
-->

## The mylab master

- **URL:** <https://lab.example.com>
- **Where it runs:** <the host, such as lab-1 in our cloud, reached as `ssh admin@lab-1`; or a VM on a laptop, for a trial>
- **Its TLS:** <a public certificate, or a private CA: its root is the repository's `site/master/root-ca.crt`, with SHA-256 fingerprint <…>, and the platform variable `MASTER_ROOT_CA`>
- **Its files:** <`/opt/mylab`: the release's deploy/, .env and our overrides, such as compose.local.yaml, copied in the repository's `site/master/`, as [master](master/) describes>
- **How it's upgraded:** <the procedure: a backup, the new version in .env, the release's deploy/ copied over, docker compose pull and up -d, /version, then the release notes' steps, such as worker-install in every project. Who may do it>
- **Where its backups go:** <where, how often, and where the KEK is kept, apart from them>
- **Where new versions come from:** <the releases page or registry that /upgrade-master compares with>
- **Which releases we take:** <stable only, or pre-releases too>

## GitOps

- **The repository in mylab:** <its name in mylab, its URL and branch, and its credentials: a read-only deploy key, or a token and where it's kept>
- **Syncs:** <a webhook, whose secret is on the forge alone, and polling every N seconds; or polling alone>
- **Bindings:** <docs/ as the company docs, playbooks/ as the platform's, and each bound project, with whether its pushes deploy>

## Reaching things

- **How people reach the servers and the master:** <a VPN, such as Netbird or Tailscale, a LAN, or the internet>
- **How access to a new service is granted:** <for example, a resource and a policy in the VPN, by whom>
- **Known pitfalls:** <for example, home networks that use the same range as the servers>

## Names and DNS

- **Zones:** <internal.example.com, and where its records are managed>
- **How a record is added:** <the playbook, script, provider's console or pull request>
- **Naming:** <how servers, projects and stacks are named>

## Servers

- **Where they come from:** <a Proxmox host, a cloud, bare metal, and how a new one is created>
- **The default OS and SSH user:** <Ubuntu 24.04, `ubuntu`>
- **How a project's SSH key reaches a new server:** <cloud-init, the provider, or a person with access>
- **Host firewall:** <ufw allows only SSH from the LAN, for example. Docker's published ports bypass ufw>

## TLS for services

- **Public names:** <ACME through HTTP or a DNS provider's API, and which>
- **Private names:** <a private CA per project, or ACME through DNS: where the roots are, and how devices trust them>

## Registries

- <registry.example.com: what it holds, and which mylab registry entry has its credentials>

## Secrets

- **mylab variables:** <the conventions: names, platform or project scope>
- **The password manager:** <which one, and where generated passwords for people go>

## Credentials that expire

| What | Where it's used | Expires | Who renews it |
| --- | --- | --- | --- |
| <the VPN's API token> | <mylab's platform variable `VPN_TOKEN`> | <2027-12-09> | <name> |

## Approvals

Agents ask before anything in AGENTS.md's "Asking first". Differences for this site:
- <for example: DNS records under `dev.` don't need a yes>

## Projects

- <project>: <what it's for. Its docs are in `projects/<project>/docs/`>
