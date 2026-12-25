---
name: maintenance
description: Keep a mylab installation current and healthy. Compares labctl, the master and every project's workers with the versions available, updates labctl and the workers on approval, plans a master upgrade with the site's own procedure, and reports what needs attention across projects, such as inventory attention items, disconnected workers and credentials that expire soon. Use it whenever someone says "/maintenance", "check for updates", "are the workers up to date", "update labctl", "upgrade mylab", "is everything healthy", "what needs attention", or when labctl warns that the master's version differs from its own.
compatibility: Needs labctl logged in to a mylab master, curl and jq, and read access to the projects to check. Updating workers needs playbook_runs.execute and join_tokens.manage in each project.
---

# Maintenance

The aim is a short, true report of what's out of date or unhealthy, and then the updates the person approves, in a safe order. Gather everything first, change nothing until the person has seen the report, and check every update afterwards.

## 1. Gather, without changing anything

**The master and labctl:**

```sh
url=$(labctl context list -o json | jq -r '.items[] | select(.current) | .url')   # or docs/site/README.md
curl -fsS "$url/version"      # version, worker_version, min_worker_version, cli_version
labctl version                # this machine's labctl
labctl auth status            # the session, and when it ends
```

`labctl context list`, as a table, shows the URL too.

**Every project you may see:**

```sh
labctl project list -o json | jq -r '.items[].name'
# for each project:
labctl worker list --project <p> -o json | jq -r '.items[] | "\(.server_name) \(.worker_version) connected=\(.connected)"'
labctl inventory --project <p> -o json | jq -r '.attention.items[]? | "\(.code): \(.command // "")"'
labctl cluster get --project <p>
```

**The newest release:** from the source named in `docs/site/README.md` ("Where new versions come from"), such as a releases page or a registry's tags. Respect its policy on pre-releases. Note every release between the master's version and the newest: their notes decide whether the upgrade is routine.

**Credentials that expire:** `docs/site/README.md`'s table. Flag anything that expires within 60 days, and anything already expired.

## 2. Report, then ask

One table, then the details:

| Component | Now | Available | Action |
| --- | --- | --- | --- |
| master | 0.1.0 | 0.2.0 | upgrade, with the site's procedure (notes: the oldest worker it accepts changed) |
| labctl on this machine | 0.1.0 | 0.1.0 (the master's) | none |
| workers in `<project>` | 0.1.0 on 3 of 3 | 0.1.0 (the master's) | none |

Then the inventories' attention items, the clusters without quorum or with nodes down, and the credentials that expire soon. Rate each item: urgent (broken now, or breaks with the next upgrade), soon, or fine.

An attention item's command is a suggestion from the master, which doesn't know the project's intentions. Before you propose one, read the project's `docs/README.md`. A stack may be left undeployed on purpose, such as one whose deploy would run a one-off import again. When the README explains an item, report it as explained, not as work to do.

Ask which actions to take. The master's upgrade always needs an explicit yes.

## 3. Update, in order: master, workers, labctl

The master serves the workers and `labctl` of its own version, so they follow it, never the other way round.

### The master

Follow `docs/site/README.md`'s procedure: how the master is installed differs per site. Whatever the procedure, these hold:
1. **Read every release's notes** since the current version. Look for a change in the oldest worker that the master accepts (`min_worker_version`), and for steps of their own.
2. **Back up first.** The master's database can't be downgraded: an older master can't read what a newer one migrated, so the backup taken just before is the only way back. Reading a backup needs the KEK, which is kept apart from the backups.
3. **Upgrade,** then check: `curl -fsS <url>/version` shows the new version, and the web UI and `labctl auth status` work.
4. **If something fails,** go back only by restoring that backup with the old version. Tell the person before you do.

### The workers

For each project whose workers are older than the master's `worker_version`:

```sh
labctl run worker-install --builtin --follow --project <p>
labctl worker list --project <p>       # every worker connected, with the master's worker_version
```

This replaces the worker program, and restarts it. The workers keep their IDs, and the containers in the cluster keep running. Workers older than `min_worker_version` can't connect to the master at all, so after an upgrade that raises it, the projects' clusters can't be managed until this runs. Do those first.

### labctl

Reinstall it from the master, exactly as the `setup` skill's step 2 does, with the checksum. Then `labctl version` must equal the master's `cli_version`. Every person who uses `labctl` needs the same. Tell them, or say it in the record.

## 4. Check, and record

Gather again, as in step 1, and show that the report's actions are done.

Write `docs/changes/<today>-maintenance/README.md`, from `docs/changes/_template.md`: versions before and after, what was updated, what was postponed and why, and the checks. Update `docs/site/README.md` if a credential was renewed, or a procedure changed. When something is left undone, such as a credential to renew or an upgrade postponed, write a ticket with its date.
