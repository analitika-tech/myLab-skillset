---
name: gitops
description: Connect this repository to a mylab master, so that mylab follows it. Checks that it's the company's private copy and fit to be followed, connects it in mylab with a read-only deploy key or a token, sets up the forge's webhook without the secret passing through the conversation, binds docs/ as the company docs, playbooks/ as the platform's playbooks, and each projects/<project>/ to its project, syncs and fixes what the first sync refused, turns auto-deploy on per project once the files match what runs, and records it. Use it whenever someone says "/gitops", "connect this repo to mylab", "make mylab follow this repository", "serve our docs in mylab", "deploy on push", "turn on auto-deploy", "bind a project", or after install-master, once this repository is on a forge.
compatibility: Needs labctl logged in as a mylab admin (git_repositories.manage), this repository pushed to a forge (GitHub, GitLab, Forgejo or Gitea) that the master reaches over SSH or HTTPS, and someone who may add deploy keys and webhooks there. A forge CLI (gh, glab or tea), when it's logged in, saves steps.
argument-hint: "[which projects to bind, or nothing for all of them]"
---

# GitOps

When it's done, mylab follows this repository: each push, through the webhook or a poll, syncs `docs/` into the company docs, `playbooks/` into the platform's playbooks, and each bound `projects/<project>/` into its project's docs, playbooks, and stacks or Kubernetes resources, which auto-deploy, where it's on, deploys. From then on a commit to the branch is how those things change, and, with auto-deploy, a push is a deploy.

mylab's guide "Follow a git repository" (`labctl docs guides/gitops`) is the authority on what a sync reads and does. `AGENTS.md`, "What mylab reads from git", is its short form for this repository.

## 1. The ground

```sh
labctl auth status                 # an admin? Connecting a repository takes git_repositories.manage
git remote -v                      # origin: the company's private copy, on its forge
git status --short && git log --oneline -1 origin/main
labctl git repo list               # connected already?
labctl git binding list
```

- **Not logged in,** or `labctl` doesn't fit the master: `skills/install-master/references/labctl.md`.
- **Not an admin:** connecting the repository and binding `docs/` and `playbooks/` are an admin's. A project's maintainer may bind only their project's folder, once an admin connected the repository. Say who could do the rest.
- **`origin` is the public skillset,** not a private copy: stop. The company's knowledge doesn't go there. `README.md`, "Getting started", step 1, makes the copy.
- **Connected already:** look at what's bound, and do only what's missing.

**The repository must be fit to be followed,** since mylab reads it as it is:
- `scripts/check.sh` passes: mylab serves the docs the way it checks them.
- No secret in it. If `gitleaks` is installed, `gitleaks detect --no-banner`; otherwise look at what the history holds, and say that no scanner ran. A secret that mylab syncs ends up in its company docs.
- Each Kubernetes folder, `projects/<project>/<namespace>/`, names one of the project's namespaces: `labctl namespace list --project <p>`. mylab never creates one from git.

## 2. Decide, with the person

Take the defaults, say which, and ask once:

| Decision | Default | Otherwise |
| --- | --- | --- |
| **Credentials** | An SSH key of mylab's own, whose public half goes on the forge as a **read-only deploy key**: `ssh://` or `git@host:org/repo.git` | An HTTPS token that can only read the repository, when the forge's SSH isn't reachable from the master |
| **Branch** | `main` | The branch that the company deploys from |
| **Syncs** | A webhook, which syncs each push within seconds, plus polling every 5 minutes | Polling alone, when the forge can't reach the master, as a cloud forge can't reach a master on a private network |
| **Bindings** | The company docs, `docs/`; the platform's playbooks, `playbooks/`; and each mylab project that has a folder in `projects/` | Fewer: some projects may stay out of git |
| **Auto-deploy** | Off at the first sync, then on, project by project, once step 6 shows that the files match what runs | Off for good, where deploys stay a person's act |

Binding a project **adopts** what has the same name: a stack, resource or playbook of a file's name is git's from then on, read-only in mylab's web UI and API, and gets a new revision when its file differs. List what each project has that the files would adopt or change, and show it in the question:

```sh
labctl stack list --project <p>        # Swarm projects
labctl resource list --project <p>     # Kubernetes projects
labctl playbook list --project <p>
```

## 3. Connect the repository

`labctl git repo create` prints the webhook's **secret**, once. It's a credential, so it mustn't pass through this conversation. Two ways:

**With a forge CLI that's logged in,** pipe the secret straight from `labctl` into the forge, printing nothing. On GitHub, for example:

```sh
f=$(mktemp)          # mode 0600
labctl git repo create --url <ssh url> --branch main --name <name> -o json >"$f"
jq '{name: "web", active: true, events: ["push"], config: {url: .webhook_url, content_type: "json", secret: .webhook_secret}}' "$f" \
  | gh api repos/<owner>/<repo>/hooks --input - --jq .id
jq -r .deploy_key "$f"      # public: the person adds it, read-only
rm -P "$f" 2>/dev/null || shred -u "$f"
```

Do the same with `glab` or `tea` on their forges, and delete the file at once. Have the person add the deploy key in the forge's settings, read-only, rather than with the CLI: GitHub removes a deploy key that `gh` added when `gh`'s token is revoked, which would stop the syncs.

**Otherwise,** have the person run the create in their own terminal, so that the secret shows only there:

```sh
labctl git repo create --url <ssh url> --branch main --name <name>
```

Then they add, on the forge, under the repository's settings:
- **Deploy keys:** the **Deploy key** that it printed, read-only. You can show it again with `labctl git repo get <name>`: it's public.
- **Webhooks:** the **Webhook URL**, content type JSON, push events only, and the **Webhook secret** that it printed. On Forgejo and Gitea, choose the Forgejo or Gitea webhook type, which signs deliveries.

`labctl git repo rotate-secret <name>` makes a new secret, if the first one was lost or shown where it shouldn't be.

**With an HTTPS token:** `--auth https --https-username <user> --https-token-file -`, with the token on stdin, typed by the person or piped from their password manager, never on the command line.

**Polling alone:** skip the webhook, and shorten the interval if a push should sync faster: `labctl git repo update <name> --poll-interval-seconds 60`.

## 4. Bind the folders

Without auto-deploy, for now:

```sh
labctl git docs-binding create --repo <name>
labctl git playbooks-binding create --repo <name>
labctl git binding create --repo <name> --project <p>      # for each project
```

`docs/` and `playbooks/` are the defaults, and so is `projects/<project's name>/`: give `--path` only for another folder.

## 5. Sync, and fix what it refused

```sh
labctl git repo sync <name>          # answers once the sync ends, with its commit or why it failed
labctl git repo get <name>           # Last error, and the pinned host key
labctl git binding list
labctl git binding get --project <p> -o json | jq '.errors'
labctl git docs-binding get -o json | jq '.errors'
labctl git playbooks-binding get -o json | jq '.errors'
```

Fix each error in this repository, commit, push, and sync again. By the codes, the guide's troubleshooting has the rest:
- `auth_failed`, `repository_unavailable`: the deploy key isn't on the repository, or the URL's path is wrong.
- `host_key_changed` at a later sync: check the forge's fingerprint another way before `labctl git repo host-key accept`.
- `namespace_unknown`: create the namespace in mylab first, or rename the folder, on purpose and in the record.
- A file that fails validation names its line: fix the file.

Then check what each binding brought:
- **The company docs:** `labctl docs --company` lists the pages, and the web UI's **Docs → Company** shows them. Every page of `docs/` should be there, and none with problems.
- **Playbooks:** `labctl platform-playbook list` and `labctl playbook list --project <p>` show the files' playbooks as managed by git.
- **Stacks and resources:** `labctl stack list --project <p>` or `labctl resource list --project <p>`, managed by git, each with a revision of the source `git`.
- **The webhook:** push a commit, such as the record of step 7, and `labctl git delivery list <name>` shows its delivery, accepted. A `bad_signature` is another secret: rotate it, and set the new one on the forge.

## 6. Turn auto-deploy on, project by project

With auto-deploy, each push that changes a stack's or a resource's file deploys it, on behalf of the binding's user. Before turning it on, make sure the next deploy of each one changes only what's intended, as what the cluster runs may differ from the latest revision:

```sh
labctl stack diff <stack> --project <p>        # Swarm: what a deploy of its latest revision would change
labctl resource diff <resource> --project <p>  # Kubernetes: the same for a resource
labctl deployment list <stack|resource> --project <p>   # whether the latest revision is the one deployed
```

`stack diff` exits with 0 when a deploy would change nothing, and 2 when it would change something.

Show the person anything that would restart or change a service that nobody meant to change, and resolve it first. Then, with their yes:

```sh
labctl git binding update --project <p> --auto-deploy
```

Tell them what changes for everyone from now on:
- a push to the branch deploys: protect the branch on the forge, and review changes in pull requests, so that a merge is the deploy;
- stacks, resources and playbooks that git manages are read-only in mylab: they change here;
- restoring an older revision, in an emergency, pauses that one stack's or resource's auto-deploy until its file changes again; `labctl stack detach` hands one back to people for longer;
- renaming a file or a folder is a removal and an addition: the old object is marked missing, nothing is deleted, and nothing is removed from the cluster.

## 7. Record

- **`docs/site/README.md`, "GitOps":** the repository's name in mylab, the branch, the credentials (a deploy key, or a token and where it's kept), the webhook or polling, the bindings, and which projects auto-deploy. The webhook's secret lives on the forge alone: say so, and that `rotate-secret` replaces it.
- **`docs/changes/<today>-gitops/README.md`,** from `docs/changes/_template.md`: what was connected and bound, what the first sync adopted or refused and how it was fixed, auto-deploy's state per project, and the checks with what they showed.
- **Each project's `docs/README.md`:** that its folder is bound, and whether a push deploys.
- **Tickets,** for what's left: a project kept out of git, a branch protection that the person will set up later.

Run `scripts/check.sh`, then commit and push the record: that push is also the webhook's first real delivery, which step 5 checks.
