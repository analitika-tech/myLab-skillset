# mylab skillset

Where every mylab user starts: the skills that let an AI agent introduce [mylab](https://github.com/analitika-tech/mylab), install its master, connect your infrastructure's repository to it and upgrade it, and the place where your company's own knowledge about its infrastructure lives beside them.

mylab itself, its code and its docs, is at [github.com/analitika-tech/mylab](https://github.com/analitika-tech/mylab). Its served docs, such as [Install the master](https://github.com/analitika-tech/mylab/blob/main/docs/site/operations/install.md), are the reference that these skills follow: a skill adds the decisions, the checks and the records around them.

You don't use this repository as it is. You make your own private copy of it. The generic skills come from here, and stay up to date. Your knowledge of your network, servers, conventions and decisions is added in your copy, and never leaves it. An agent that works in your copy knows both. Every change it makes is recorded in your copy too, so you can always see what was done, why, and how it was checked.

## What's in it

Three kinds of knowledge, kept apart, because they change for different reasons:

| Layer | Where | Changes when |
| --- | --- | --- |
| How mylab is operated: generic, the same for everyone | `skills/` | mylab changes. Updated from this repository |
| How *your* infrastructure works: network, DNS, VPN, servers, TLS, approvals, and what changed and why | `docs/`, and each project's `projects/<project>/docs/` | your infrastructure changes. Yours alone |
| The exact commands, flags and live state | your mylab master: `labctl -h`, `labctl inventory`, `/version` | you upgrade mylab. Never copied here |

The skills read `docs/site/` before they act, and ask the master for anything exact. So they stay generic, and still do the right thing in your environment.

## The skills

| Command | What it does | Say, for example |
| --- | --- | --- |
| `/onboarding` | Where everyone starts. It finds out where you stand, explains mylab's concepts at the depth you want (the master and its workers, projects, clusters, stacks and resources, playbooks, variables, GitOps), explains this repository, briefs you on what comes next and what to have ready, and ends by starting `/install-master` | "onboard me", or "what is mylab, and where do I start?" |
| `/install-master` | Installs the mylab master on a Linux server of yours, over SSH: checks the server, picks the release, creates the encryption key and the mail password on the server so that neither passes through the agent, sets up TLS with a public or a private name, starts it and checks it from outside, has you create the first admin, takes a first backup, installs `labctl` here and logs you in, and records the installation and how it's upgraded | "install mylab on lab-1.example.com, as lab.example.com" |
| `/gitops` | Connects this repository to your master, so that mylab follows it: a read-only deploy key, the forge's webhook, `docs/` as your company docs, `playbooks/` as the platform's playbooks, and each `projects/<project>/` bound to its project, with auto-deploy turned on once the files match what runs | "make mylab follow this repository" |
| `/upgrade-master` | Upgrades the master to a newer release: compares the master, the workers and `labctl` with the newest release, reads the notes, plans and asks, backs up first, upgrades with your site's procedure, checks it, then upgrades the workers and `labctl`, and records it | "is there a new mylab release? Upgrade us" |

The skills are folders in `skills/`, each with a `SKILL.md` and the references that it reads when needed. They ask before anything that's hard to undo: changes outside mylab, such as DNS, VPN rules and firewalls; deletions; and upgrades of the master.

## Getting started

1. **Make your private copy,** on your own forge, and keep this repository as `upstream`, so the skills keep updating:

   ```sh
   git clone https://github.com/analitika-tech/mylab-skillset.git company-infra
   cd company-infra
   git remote rename origin upstream
   git remote add origin <your private repository>
   git push -u origin main
   ```

   Don't use your forge's "template" button: it drops the history that updates need.

2. **Open it in your agent,** from the repository's root, and run `/onboarding`. With Claude Code, that's `claude` in this folder. It explains mylab and this repository, tells you what to have ready, and then starts `/install-master`:
   - **With no mylab yet,** `/install-master` installs it on a Linux server of yours that it reaches over SSH. It asks how mylab will be reached, which decides its TLS: a public name with Let's Encrypt, or a private one on your LAN or VPN. It creates the encryption key, which you keep in your password manager, has you create the first admin in your browser, and logs `labctl` in, which you approve there too. To only try mylab first, mylab's own README has a dev lab that runs on your machine.
   - **With a master,** onboarding only installs `labctl` from it, and logs it in.

3. **Build a first project,** in the web UI or with `labctl`, with mylab's guides: servers, their workers, and a Swarm or a Kubernetes cluster. Its files and docs go in `projects/<project>/`.

4. **Connect this repository,** with `/gitops`, and read what it wrote in `docs/changes/`.

## The layout

```text
README.md            this file
AGENTS.md            the rules for agents working here, whatever the agent
CLAUDE.md            points Claude Code to AGENTS.md
skills/              the generic skills, from upstream: don't edit them in your copy
  onboarding/  install-master/  gitops/  upgrade-master/
.claude/skills       a link to skills/, which Claude Code reads
docs/                your company's docs, which mylab serves: folders, each with its README.md
  README.md          the docs' home page: what's where
  site/README.md     your site's knowledge, which the skills fill in as they go
  site/<topic>/      more pages about the site, such as site/network/README.md
  site/master/       the page about the master's installation, whose files are in site/master/ below
  changes/           a record of each change that an agent or a person made: <date>-<what>/README.md
  decisions/         decisions, with their reasons and the options left out: <date>-<what>/README.md
site/master/         the master's own files: its .env, your overrides, a private CA's root
playbooks/           the platform's playbooks: <name>.yml
projects/            one folder per mylab project
  <project>/
    README.md        a pointer to docs/README.md
    docs/README.md   what runs there now, and how to change it
    <stack>/compose.yaml   a stack: the folder's name is the stack's name
    playbooks/       the project's playbooks
    scripts/         scripts for this project alone
scripts/             scripts kept for the whole site, their rules, index and checker
tickets/             work to do, as Markdown
```

The docs are written to be served by mylab, the way the forge shows them: the folders are the navigation, and only `README.md` files are pages. So a record, or a new page, is a folder with a `README.md`, and other Markdown files under `docs/` and `projects/<project>/docs/` would be shown nowhere. `docs/README.md` has the rules, and `scripts/check.sh` checks them.

## Records

Each run of a skill that changes something writes a record in `docs/changes/`: a folder named `YYYY-MM-DD-<what>/`, with its `README.md` from `docs/changes/_template.md`, and its images, if any, beside it:
- what was asked;
- what changed: files, revisions and deployments;
- which variables were created, by name only;
- what was decided, and why;
- what went wrong, and how it was fixed;
- how the result was checked, with the commands and what they showed.

The record goes in the same commit as the change, so `git log` ties every change to its reason. A project's `docs/README.md` describes what runs *now*, and is updated in that same commit. A record isn't edited afterwards: a later change writes its own.

## Scripts

Agents write scripts as they work. One-offs stay out of the repository. The ones worth running again are kept, structured, so anyone can run and review them:
- **Where:** in `scripts/`, or in a project's `scripts/`.
- **How they look:** a header that says what each one does and changes, a dry run unless `--apply` is given, and secrets through stdin only.
- **Listed:** in an index, and linked from the READMEs that use them.

`scripts/README.md` has the rules, and when a playbook run by mylab is better than a script. `scripts/check.sh` checks every script against them.

## Secrets

No secret is ever in this repository, in your copy either: no password, token, private key or connection string. Secret values live in mylab's secret variables, which nobody can read back, or in your password manager. Files here name them, and say where they are. `.gitignore` refuses the usual secret files, but a scanner in a pre-commit hook and in CI, such as gitleaks, catches the rest.

## Updating

The generic skills change with mylab. To take the new ones:

```sh
git fetch upstream
git merge upstream/main
```

Updates merge cleanly as long as `skills/` is left as it is in your copy. When an update changes the layout, as the move of the docs into folders did, run `scripts/check.sh` after the merge: it names what in your copy doesn't fit yet. Move it with `git mv`, so that each file keeps its history. To change what a skill does in your environment, write it in `docs/site/README.md`, which the skills read first: "our DNS changes go through a pull request on the infra repository". Your own skills go in `skills/` too, under names of your own.

Each skill works with the master in front of it, not with a version that it assumes. It checks what `labctl` and the master offer before it relies on a command. When the skills of `main` need a newer mylab than yours, `/upgrade-master` upgrades it.

## GitOps

mylab can follow your copy: an admin connects the repository, binds its folders, and each push, or a poll, syncs what changed. `/gitops` does it with you. mylab's guide [Follow a git repository](https://github.com/analitika-tech/mylab/blob/main/docs/site/guides/gitops.md) has the details, and `labctl git -h` the commands.

| Binding | Its folder | What it becomes in mylab |
| --- | --- | --- |
| The company's docs | `docs/` | the platform's company docs, for every signed-in user |
| The platform's playbooks | `playbooks/` | the platform's playbooks |
| A project | `projects/<project>/` | the project's docs (`docs/`) for its members, its playbooks (`playbooks/`), and its stacks or Kubernetes resources |

`site/`, `skills/`, `scripts/` and `tickets/` aren't read. In the bound folders, mylab reads:
- **Docs:** only `README.md` files are pages, and the folders are the navigation.
- **Playbooks:** each `*.yml` or `*.yaml` directly in `playbooks/` or `projects/<project>/playbooks/`, named after its file without the extension. Subfolders are ignored, so they hold support files. Two files of one name, `x.yml` and `x.yaml`, are both refused. A push never runs a playbook.
- **A Swarm stack:** each folder of `projects/<project>/` with a `compose.yaml`, named after the folder: `caddy-stack/compose.yaml` is the stack `caddy-stack`, of 1 to 24 lower-case letters, digits and hyphens. A stack's other files aren't read, and a folder without `compose.yaml`, such as `scripts/`, isn't a stack.
- **A Kubernetes resource:** each `*.yaml` or `*.yml` directly in `projects/<project>/<namespace>/`, named after its file, where the folder is one of the project's namespaces. mylab never creates a namespace from git. Two files of one name in two folders are both refused.
- `docs/`, `playbooks/` and hidden folders are never stacks or namespaces, and files directly in `projects/<project>/` aren't read.

A changed stack becomes a revision, and, with auto-deploy on, a deployment: a commit is the change, and a push, or a merged pull request, the deploy. What git manages is read-only in mylab, so it's changed here. Renaming a file or folder is a removal and an addition: mylab marks the old object missing, and deletes nothing.

## Other agents

`AGENTS.md` is read by most agents. The skills are plain Markdown, in the `SKILL.md` format with `name` and `description` in their front matter, which several agents read. An agent that doesn't load skills by itself can be told: "read `skills/onboarding/SKILL.md` and follow it".

## Contributing

Improvements to the generic skills are welcome here, and must stay generic: nothing about one company's infrastructure, and no secrets. If you find a skill working around a problem in mylab, report the problem to mylab instead.

## License

To be decided.
