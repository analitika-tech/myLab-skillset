---
name: onboarding
description: Onboard someone to mylab and to this repository. Finds out where they stand, explains mylab's concepts (the master and its workers, projects and roles, servers, Swarm and Kubernetes clusters, stacks and resources, playbooks and jobs, variables and secrets, GitOps and the company docs) at the depth that they want, explains how this repository keeps their infrastructure's knowledge beside the skills, briefs them on what comes next and what to have ready, and ends by starting the install-master skill. Use it whenever someone is new to mylab or to this repository, says "/onboarding", "onboard me", "get started", "where do I start", "what is mylab", "explain mylab", "set me up", "first run", or opens this repository for the first time, or when docs/site/README.md still has all of its <...> placeholders.
argument-hint: "[what they want to run, or what they know already]"
---

# Onboarding

By the end, the person knows:
- what mylab is, and the handful of concepts that they'll meet first;
- what this repository is for, and what an agent here may and mayn't do;
- what comes next, in order, and what to have ready for it;

and the installation of their master has started, or they know exactly what's missing to start it.

This skill explains and asks: it changes nothing until it hands over to `install-master`. Keep it a conversation, not a lecture. Explain a part, check that it landed, and go on. Someone who knows Docker and Kubernetes needs a minute where a newcomer needs ten.

## 1. Where they stand

Look before you ask:

```sh
git remote -v                                 # upstream and origin: is this their private copy?
grep -c '<' docs/site/README.md               # placeholders left in the site's page
labctl version 2>/dev/null; labctl auth status 2>/dev/null
ls docs/changes/ projects/
```

Then ask what you couldn't see, in one go:
- **What do they want mylab for?** Apps on a few servers, a Kubernetes cluster, servers to provision, a team's shared platform. It decides which concepts matter most, and the examples you use.
- **What do they know already?** Docker, Compose, Kubernetes, Ansible. Skip what they know.
- **Do they have a mylab master?** If `docs/site/README.md` names one, check that it answers: `curl -fsS <url>/version`.

**If this repository isn't their private copy yet,** its `origin` being the public skillset, say so first: their infrastructure's knowledge will be written here, so it belongs in a private repository of their own. `README.md`, "Getting started", step 1, has the commands. They can go on with the explanation meanwhile.

## 2. Explain mylab

Read mylab's own Concepts page, of the version that they'll run, rather than explaining from memory:
- **With a master:** `labctl docs getting-started/concepts --url <master URL>`. mylab's own docs are public, so it needs no login.
- **Without one:** the page in mylab's repository, `docs/site/getting-started/concepts.md`, at `https://github.com/analitika-tech/mylab`.
- **If neither can be read,** `references/concepts.md` is a summary. Say that you used it.

Explain, in this order, with their use for the examples:
1. **The master and the workers:** one master that they use through the web UI, `labctl` or the API; a worker on each server, which connects out to the master.
2. **Projects and roles:** a project is a set of servers and what runs on them, isolated from the others; members hold roles in it.
3. **Servers and the cluster:** Docker Swarm, which deploys Compose files as stacks, or Kubernetes, formed with k3s or connected, which deploys resources into namespaces. Help them choose, if they're unsure: Swarm when Compose files are what they have, and Kubernetes when they run it already or need it.
4. **Deploying:** files with revisions, a preview, then a deployment.
5. **Playbooks, runs and jobs,** for what happens on the servers themselves.
6. **Variables and secrets:** a secret is written, never read back, and masked in output.
7. **GitOps and the company docs:** mylab can follow a repository, and this one is laid out for it.

Draw it, when it helps:

```text
 people ──web UI / labctl / API──▶ master ◀──── workers, one per server
                                     │            (they connect out, on 443)
                                     └── SSH + Ansible ──▶ the servers
```

Stop after each part for questions. Point to the web UI's pages, or to `labctl <command> -h`, when they'd rather see it than hear it.

## 3. Explain this repository

In a few sentences, from `README.md` and `AGENTS.md`:
- **Three layers:** the generic skills in `skills/`, from upstream; *their* infrastructure's knowledge in `docs/` and `projects/`, which only they have; the live state and the exact commands, which the master answers and which are never copied here.
- **Records:** every change that an agent makes is written in `docs/changes/`, with what was checked, in the same commit as the change.
- **Secrets never land here:** they're in mylab's secret variables, or their password manager.
- **What an agent asks first:** changes outside mylab, such as DNS and firewalls, deleting anything, and upgrading the master.
- **The skills:** `/onboarding`, this one; `/install-master`; `/gitops`; `/upgrade-master`.

## 4. What's next

Brief the path, with what each step needs from them:

| Step | What happens | What they need ready |
| --- | --- | --- |
| 1. `/install-master` | The master on a Linux server of theirs, its first admin, a first backup, and `labctl` logged in on this machine. Under an hour, mostly waiting | A Linux server, amd64 or arm64, with 2 vCPUs and 4 GB, reachable over SSH with a user who may use `sudo`; a domain name whose DNS they can change, or a private name on their LAN or VPN; an SMTP account, or placeholders for a trial; a password manager, for the master's encryption key |
| 2. A first project | Servers added, their workers installed, a Swarm or a Kubernetes cluster formed or connected, following mylab's guides in the web UI or with `labctl` | The servers, with the project's SSH key on them |
| 3. `/gitops` | mylab follows this repository: it serves `docs/` as the company's docs, and takes the playbooks, stacks and resources from `projects/` on each push | This repository on a forge that the master reaches: GitHub, GitLab, Forgejo or Gitea |
| Later: `/upgrade-master` | A new release, with a backup first, and the workers and `labctl` after it | A moment when a minute of the master's downtime is fine |

**They have a master already?** Then step 1 is only `labctl` on this machine: run `skills/install-master/references/labctl.md` with them, and go on to step 2 or `/gitops`. Don't start `install-master`.

**Only trying mylab first?** mylab's README, "Quick start", has a dev lab that runs the master and servers to manage on their machine, in containers. Then this onboarding ends here, and they come back to `/install-master` for a master that stays up.

## 5. Start the installation

Ask whether they're ready to install now, with step 1's checklist in front of them.
- **Ready:** say that you're starting `install-master`, then read `skills/install-master/SKILL.md`, and follow it from its step 0. Hand it what you learned here, such as the host, the name and their use, so that it doesn't ask again.
- **Not ready:** list exactly what's missing, from the checklist, and how to get each. They run `/install-master` once they have it.

Nothing is recorded for the onboarding itself: it changed nothing. `install-master` writes its own record.
