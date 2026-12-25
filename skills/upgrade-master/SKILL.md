---
name: upgrade-master
description: Upgrade a mylab master to a newer release, safely. Compares the master, every project's workers and labctl with the newest release that the site takes, reads every release's notes in between, plans the upgrade and gets a yes, takes a backup first, upgrades the master with the site's own procedure (the new release's deploy/ files, the version, pull, restart), checks it from outside, then does what the notes ask afterwards (workers, connected clusters, k3s clusters, Ansible packages, roles) and updates labctl, and records it. Also rebuilds a master that runs main's development build. Use it whenever someone says "/upgrade-master", "upgrade mylab", "update the master", "is there a new mylab release", "are the workers up to date", or when labctl says that the master's version differs from its own. Not for installing a master (/install-master).
compatibility: Needs SSH to the master's host with a user who may run docker there, as docs/site/README.md says, and labctl logged in as an admin (or someone who may run worker-install in each project). Uses curl, jq, git and ssh here.
argument-hint: "[the version to upgrade to, or nothing for the newest]"
---

# Upgrade the master

An upgrade is done when the master runs the new release, every project's workers can still connect and do their work, `labctl` fits the master, and the record says what changed and how it was checked. Gather everything first, change nothing until the person has seen the plan and said yes, and back up before the master is touched.

**The new release's own upgrade guide is the authority:** `docs/site/operations/upgrade.md`, in mylab's repository at the new release's tag, with the notes of every release in between. This skill adds the order, the checks and the record around it. Where they differ, follow the guide, and say so in the record.

## 1. The ground

Read `docs/site/README.md`, "The mylab master": the URL, the host and its SSH user, the files (`/opt/mylab` and its overrides), how it's upgraded here, where backups go, where the KEK is kept, and which releases the site takes. If the master was installed another way than `install-master` did, its procedure here wins over this skill's commands. If it's missing, ask, and write it down at the end.

Then make sure `labctl` is logged in, and fits the master, with `skills/install-master/references/labctl.md`'s first block.

## 2. Gather, without changing anything

**The master, and this machine:**

```sh
curl -fsS https://<domain>/version     # version, commit, worker_version, min_worker_version, cli_version
labctl version
```

**The newest release,** from where `docs/site/README.md` says new versions come from, by default mylab's tags:

```sh
git ls-remote --tags --refs https://github.com/analitika-tech/mylab 'v*' | sed 's|.*/v||' | sort -V | tail -5
```

A version with a hyphen, such as `0.9.0-rc.1`, is a pre-release: take one only when the site takes them. A master that runs `main`'s development build, with a version such as `0.8.0-dev.312`, has no release to compare with: see "Before the first release" below.

**What changed:** the notes of every release after the master's version, up to the one you'll take, on `https://github.com/analitika-tech/mylab/releases`, and the files of `deploy/` that changed between the two tags:

```sh
rm -rf /tmp/mylab-new && git clone --quiet https://github.com/analitika-tech/mylab.git /tmp/mylab-new
git -C /tmp/mylab-new diff --stat v<current> v<new> -- deploy/
git -C /tmp/mylab-new show v<new>:docs/site/operations/upgrade.md
```

Look for:
- a change of `min_worker_version`, the oldest worker that the new master accepts: older workers can't connect until `worker-install` upgrades them;
- steps of a release's own, such as running `k3s-cluster` again, or connecting a cluster again;
- changes to `compose.yaml` or `Caddyfile`, which an override of the site's, such as `Caddyfile.local`, may have to follow;
- permissions that the release gives the seeded roles.

**The projects:**

```sh
labctl project list -o json | jq -r '.items[] | "\(.name) \(.cluster_type) \(.cluster_source)"'
# for each project:
labctl worker list --project <p> -o json | jq -r '.items[] | "\(.server_name) \(.worker_version) connected=\(.connected)"'
```

Check the field names against `-o json` the first time: they're the API's, and the master may be newer than this skill.

**What's running now:** a restart waits up to 30 seconds for runs and deploys, then stops them. `labctl playbook-run list --status running --project <p>` in each project shows what would be cut short.

## 3. Plan, then ask

Show one table, then the details:

| Component | Now | After | Action |
| --- | --- | --- | --- |
| master | 0.2.0 | 0.3.0 | upgrade (notes: min_worker_version is now 0.3.0) |
| workers in `web` | 0.2.0 on 3 of 3 | 0.3.0 | `worker-install`: required, as they'd be refused |
| connected cluster in `shop` | 0.2.0 | 0.3.0 | `labctl cluster connect` again, by its cluster's admin |
| labctl here | 0.2.0 | 0.3.0 | reinstall from the master |

Say what the person will notice: the web UI and the API are down for about a minute while the master restarts, workers reconnect by themselves, and the services in the clusters keep running throughout.

The master's upgrade always needs an explicit yes (`AGENTS.md`). Ask once, for the whole plan, and agree on a moment when nothing important runs.

## 4. Back up

The master's database can't be downgraded: an older master can't read what a newer one migrated, so the backup taken now is the only way back.

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'bash -s' <<'EOF'
set -euo pipefail
cd /opt/mylab
name="mylab-$(date -u +%Y%m%dT%H%M%SZ)-before-upgrade.db"
docker compose exec -T master mylab-master backup --out "/tmp/$name"
docker compose cp "master:/tmp/$name" "./$name"
docker compose exec -T master rm "/tmp/$name"
ls -l "$name"
EOF
```

Move it off the host, where `docs/site/README.md` says backups go, and check that the person knows where the KEK is: restoring the backup needs it. Don't go on without both.

## 5. Upgrade

With the site's procedure. For a master that `install-master` installed:

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'bash -s' <<'EOF'
set -euo pipefail
rm -rf /tmp/mylab-new && git clone --quiet --depth 1 --branch v<new> https://github.com/analitika-tech/mylab.git /tmp/mylab-new
cd /opt/mylab
diff -ru --exclude=.env --exclude=secrets --exclude='*.local*' --exclude='*.db' . /tmp/mylab-new/deploy/ || true
cp -R /tmp/mylab-new/deploy/. /opt/mylab/
sed -i 's/^MYLAB_VERSION=.*/MYLAB_VERSION=<new>/' .env
docker compose pull
docker compose up -d
EOF
```

Copying `deploy/` replaces the release's own files, `compose.yaml`, `Caddyfile` and `.env.example`, and leaves `.env`, `secrets/` and the site's overrides alone. Read the `diff` before the copy: when the release changed `Caddyfile` and the site has a `Caddyfile.local`, bring the change into it.

The master migrates its database when it starts.

## 6. Check the master

```sh
ssh -o StrictHostKeyChecking=yes <user>@<host> 'cd /opt/mylab && sleep 30 && docker compose ps && docker compose logs --since 5m master | grep -iE "level\":\"(error|warn)" | tail -20'
curl -fsS https://<domain>/readyz       # {"status":"ok",...}
curl -fsS https://<domain>/version      # the new version
labctl auth status                      # the session still works
```

Have the person sign in to the web UI, too. With a private CA, add `--cacert site/master/root-ca.crt` to `curl`, never `-k`.

**If it doesn't come up:** read the master's log first. `skills/install-master/references/troubleshooting.md` covers the usual causes. If it can't be fixed, the way back is to restore the backup of step 4 with the old version in `.env`, as the release's backup guide says. That loses everything since the backup: tell the person, and do it only with their yes.

## 7. After the master

In the order of the plan:

1. **Workers,** in every project whose workers are older than the new `worker_version`. Required first where the notes raised `min_worker_version`, since those workers can't connect, and their clusters can't be managed, until it runs. Otherwise optional, but the workers mask better and fit the master when they match:

   ```sh
   labctl run worker-install --builtin --follow --project <p>
   labctl worker list --project <p>     # every worker connected, at the new worker_version
   ```

   It replaces the worker program, and restarts it. The containers in the cluster keep running.
2. **Connected Kubernetes clusters:** the cluster's admin runs `labctl cluster connect` again, with their kubeconfig, so that the workers inside the cluster run the new version. It's their kubeconfig, so it's their command: give it to them.
3. **Release steps,** such as running `k3s-cluster` again in the projects whose cluster it formed, when the notes say so.
4. **Ansible packages:** if the master's log says that installed Python packages are missing (`docker compose logs master | grep 'ansible sync'`), run `docker compose exec master mylab-master ansible sync` on the host.
5. **Roles:** when the notes say that the seeded roles got new permissions, show the person what each holds now: `labctl role get <role>`.
6. **labctl:** reinstall it here from the master, with `skills/install-master/references/labctl.md`. Everyone else who uses `labctl` needs the same: an older one says when it no longer fits. Say it in the record.

## 8. Record

- **`docs/changes/<today>-upgrade-master-<new>/README.md`,** from `docs/changes/_template.md`: the versions before and after, the release notes' points that mattered, the backup's name and where it went, what was run after the master, what was postponed and why, and every check with what it showed.
- **`site/master/`:** the new `.env`, and any override that changed.
- **`docs/site/README.md`:** when the procedure changed, or something in it was wrong.
- **Tickets,** for what's left, such as a connected cluster whose admin hasn't reconnected it yet.

Then `scripts/check.sh`.

## Before the first release

A master that runs `main`'s development build has no release to upgrade to: it's rebuilt from a newer `main`, as the upgrade guide's "Before the first release" says. The same steps hold, with these differences:
- **What changed:** `git log <commit>..origin/main` in a new clone, from the `commit` that `/version` shows, and the same with `-- deploy` for its files. There are no notes: read the commits that touch `docs/site/operations/` and the built-in playbooks.
- **Step 5:** build the image on the host from the new clone, then restart:

  ```sh
  ssh -o StrictHostKeyChecking=yes <user>@<host> 'rm -rf /tmp/mylab && git clone --quiet https://github.com/analitika-tech/mylab.git /tmp/mylab && make -C /tmp/mylab image && cd /opt/mylab && docker compose up -d'
  ```

  Copy the files of `deploy/` that changed into `/opt/mylab` first, as above.
- **Once there's a release,** move to it, but only to one that holds the build's commit, `git merge-base --is-ancestor <commit> v<new>` in the clone: a release cut before the build would be older than the database that the build migrated, and refuse it. Then set `MYLAB_VERSION` to it, remove `MYLAB_IMAGE=mylab-platform` from `.env`, and upgrade as above. Say in the record that the master now runs a release.
