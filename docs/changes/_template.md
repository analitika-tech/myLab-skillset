# <YYYY-MM-DD>: <what changed, in a few words>

- **Asked by:** <who>, <how: "/deploy Invoice Ninja", a ticket>
- **Done by:** <who, or which agent and skill>
- **Project:** <project>, on <master URL>

## What was asked

<The request, in a sentence or two.>

## What changed

- <files in this repository: `projects/<project>/<stack>/compose.yaml`, `projects/<project>/docs/README.md`>
- <in mylab: stack <stack> revision <n>, deployment <ID>; playbook runs and their IDs>
- <variables created or changed, by name only: `APP_DB_PASSWORD` (secret)>
- <outside mylab: DNS records, VPN rules, firewall rules>
- <scripts and playbooks added or changed, and how they were run: `scripts/add-dns.sh invoices 192.0.2.21 --apply`>

## Decisions

- <what was chosen, the alternatives, and why: "data pinned to node X, as the project has no shared storage">

## What went wrong

- <what failed, why, and how it was fixed. "Nothing" is fine>

## How it was checked

```text
<the commands, and what they showed>
```

## Follow-ups

- <tickets written, things left for later, risks: "no backups of its database yet: tickets/<file>">
