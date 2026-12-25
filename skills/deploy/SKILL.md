---
name: deploy
description: Deploy a service or application to a mylab project's Docker Swarm cluster, or change one that already runs. Writes its Compose file in projects/<project>/<stack>/, creates its secrets as mylab variables, validates and previews it, deploys it with labctl, publishes it behind the project's reverse proxy with DNS, VPN access and TLS as docs/site/README.md says, checks that it really works, and records the change. Use it whenever someone says "/deploy", "deploy X", "run X on the cluster", "self-host X", "add a service", "update the image of", "expose X", "put X behind the proxy", "set up a reverse proxy", or wants any app, such as Invoice Ninja, Grafana or a company app, running on mylab, even without the word "deploy".
compatibility: Needs labctl logged in to a mylab master, with a project whose cluster and workers are up (the setup skill does that). Uses jq, curl and, for image digests, docker buildx imagetools.
argument-hint: "[what to deploy, and where]"
---

# Deploy

A deploy is done when the service works for its users, the way they'll reach it, and the repository says what runs and why. A deployment that only reports "succeeded" isn't done.

## 1. Understand the request and the ground

Read, in this order:
1. **`docs/site/README.md`:** how names, VPN access, TLS and approvals work here.
2. **`projects/<project>/docs/README.md`:** what runs already, where data lives, which proxy the project uses.
3. **The live state:**

   ```sh
   labctl inventory --project <project>       # Attention, stacks, services and the ports they take
   labctl cluster get --project <project>     # quorum, and nodes ready
   labctl stack -h                            # which commands this labctl has, such as a preview
   ```

If the request names no project and there's more than one, ask which. If the cluster has no quorum, or the workers are disconnected, fix that first: deploys go through a manager's worker.

## 2. Plan, and agree on what matters

Settle these before writing anything. Ask the person only about real trade-offs, take the obvious defaults yourself, and say which you took:
- **The stack's name:** lowercase, 1 to 24 characters. It's also the folder's name.
- **Where its data lives.** A stateful service on a cluster without shared storage must be pinned to one node, and its data has no backup unless someone sets one up. Say that plainly, and write a ticket for the backups.
- **How it's reached:** the name, and whether it's behind the project's reverse proxy. If the project has no proxy yet, that's a stack of its own, which comes first: `references/reverse-proxy.md`.
- **Its secrets:** which values, under which variable names, and whether a person needs one of them, such as a first admin password.

## 3. Learn the application's container

Read the image's own documentation and, more importantly, its entrypoint at the version you'll pin. Documentation describes the newest image, which may be newer than the one you deploy. Check:
- its environment variables;
- which secrets it can read from files (`*_FILE`): mylab passes secrets only as files;
- the ports, the volumes, what it needs before it starts (a database), and how it creates its first user.

When the image ignores `*_FILE`, use the small startup script in `references/compose-rules.md`.

## 4. Write the Compose file

Write `projects/<project>/<stack>/compose.yaml`, following `references/compose-rules.md`. That file covers what mylab accepts, how secrets and configs work, why every `$` in a config is written `$$`, pinning images to digests, and placement.

## 5. Create the variables

```sh
openssl rand -hex 24 | labctl variable create APP_DB_PASSWORD --secret --value-file - \
  --description "<what it's for>" --project <project>
```

A secret's value comes from a generator piped into `labctl`, so it never appears in a file, a command line or your output. Non-secret settings can be ordinary variables, or written in the Compose file. When a person needs a generated value, give it to them the way `docs/site/README.md` says, such as their password manager.

## 6. Validate, and preview

```sh
labctl stack validate -f projects/<project>/<stack>/compose.yaml --project <project>
```

Treat its warnings as errors until you understand them. A warning about a variable that isn't set is often a `$` that should have been `$$`.

If `labctl stack -h` lists `diff`, or `stack apply` has `--dry-run`, preview the change against the live cluster. It shows which services would be created, updated or restarted. Show the person anything that restarts a service they didn't ask to change.

## 7. Deploy

If GitOps deploys this project from the repository (`docs/site/README.md` and the project's `docs/README.md` say so), commit, push and open a pull request. The merge deploys. Otherwise, from the project's folder, so the stack takes the folder's name:

```sh
cd projects/<project>
labctl stack apply -f <stack>/compose.yaml --project <project> \
  --message "<what this revision changes>" --deploy --follow --timeout 10m
```

If it runs long, or fails, don't wait for the timeout: `references/troubleshooting.md`.

## 8. Publish

Behind the project's reverse proxy: add the site's route, then the DNS record and the VPN access that `docs/site/README.md` describes. `references/reverse-proxy.md` covers the proxy, and its TLS. DNS, VPN and firewall changes reach outside mylab: ask first.

## 9. Check that it works

Check what a user would meet, not what the deploy reported:

```sh
labctl stack services <stack> --project <project>            # every service: running as many tasks as desired
labctl service tasks <stack>_<service> --project <project>    # the current tasks: running, not restarting
curl -sS -o /dev/null -w '%{http_code}\n' https://<name>/     # over the real name and TLS, without -k
```

Then exercise the application itself: log in, call its API, or load its main page. Read the newest task's log, filtered as `references/troubleshooting.md` shows: the service's log mixes every task's lines, old crashes included.

## 10. Record

- `docs/changes/<today>-<stack>/README.md`, from `docs/changes/_template.md`: what changed, the variables by name, the decisions, what went wrong and how it was fixed, and the checks with their results.
- `projects/<project>/docs/README.md`: the stack, where its data lives, its backups or their absence, its variables by name, and anything the next person would trip over. A project's first stack also gets a `README.md` in the project's folder, beside `docs/`, as a pointer to it: `projects/README.md` shows one.
- Scripts you wrote that will be needed again, such as one that adds a site's DNS record: keep them as `scripts/README.md` says. Leave one-offs out of the repository.
- A ticket in `tickets/` for each follow-up: backups, mail settings, a workaround that the platform should make unnecessary.
- Then `scripts/check.sh`, which checks the scripts, the docs' layout and their links.

Finish with a short summary for the person: the address, how to log in (without the password), and what's left.
