# mylab skillset

Where every mylab user starts: the skills that let an AI agent set up, deploy to and maintain [mylab](https://github.com/analitika-tech/mylab), and the place where your company's own knowledge about its infrastructure lives beside them.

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
| `/install-master` | Installs the mylab master on a Linux server of yours, over SSH: checks the server, picks the release, creates the encryption key and the mail password on the server so that neither passes through the agent, sets up TLS with a public or a private name, starts it and checks it from outside, has you create the first admin, takes a first backup, and records the installation and how it's upgraded | "install mylab on lab-1.example.com, as lab.example.com" |
| `/setup` | Gets someone started. With no master yet, it runs `/install-master` first. Then it installs `labctl` from your master, logs you in, writes your site's knowledge into `docs/site/README.md` with you, and, if you want, builds a first project with servers, a Swarm cluster and workers | "set me up with our mylab at https://lab.example.com" |
| `/deploy` | Deploys a service, or changes one that runs: writes its Compose file in `projects/`, creates its secrets, validates and previews it, deploys it, publishes it behind your proxy, checks that it really works, and records it | "/deploy Invoice Ninja at invoices.internal.example.com" |
| `/maintenance` | Compares `labctl`, the master and every project's workers with the versions available, updates what you approve, and reports what needs attention, such as expiring credentials | "check whether anything in mylab needs an update" |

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

2. **Open it in your agent,** from the repository's root, and run `/setup`. With Claude Code, that's `claude` in this folder.
   - **With no mylab yet,** setup runs `/install-master`, which installs it on a Linux server of yours that it reaches over SSH. It asks how mylab will be reached, which decides its TLS: a public name with Let's Encrypt, or a private one on your LAN or VPN. It creates the encryption key, which you keep in your password manager, and has you create the first admin in your browser. To only try mylab first, mylab's own README has a dev lab that runs on your machine.
   - **With a master,** it asks for its URL.

   Either way, it has you approve `labctl`'s login in your browser, and interviews you to fill in `docs/site/README.md`.

3. **Deploy something,** with `/deploy`, and read what it wrote in `docs/changes/`.

## The layout

```text
README.md            this file
AGENTS.md            the rules for agents working here, whatever the agent
CLAUDE.md            points Claude Code to AGENTS.md
skills/              the generic skills, from upstream: don't edit them in your copy
  install-master/  setup/  deploy/  maintenance/
.claude/skills       a link to skills/, which Claude Code reads
docs/                your company's docs, which mylab serves: folders, each with its README.md
  README.md          the docs' home page: what's where
  site/README.md     your site's knowledge, which /setup fills in with you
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

Each skill works with the master in front of it, not with a version that it assumes. It checks what `labctl` and the master offer before it relies on a command. When the skills of `main` need a newer mylab than yours, `/maintenance` says so.

## GitOps

mylab can follow your copy: an admin connects the repository, binds its folders, and each push, or a poll, syncs what changed. mylab's guide [Follow a git repository](https://github.com/analitika-tech/mylab/blob/main/docs/site/guides/gitops.md) has the steps, and `labctl git -h` the commands.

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

A changed stack becomes a revision, and, with auto-deploy on, a deployment. Then `/deploy` commits and opens a pull request instead of running `labctl stack apply`, and a merge deploys. What git manages is read-only in mylab, so it's changed here. Renaming a file or folder is a removal and an addition: mylab marks the old object missing, and deletes nothing.

## Other agents

`AGENTS.md` is read by most agents. The skills are plain Markdown, in the `SKILL.md` format with `name` and `description` in their front matter, which several agents read. An agent that doesn't load skills by itself can be told: "read `skills/deploy/SKILL.md` and follow it".

## Contributing

Improvements to the generic skills are welcome here, and must stay generic: nothing about one company's infrastructure, and no secrets. If you find a skill working around a problem in mylab, report the problem to mylab instead.

## License

To be decided.
