# mylab's concepts, in short

A summary for explaining mylab, when its own Concepts page can't be read. The page is the authority: read it when you can (`SKILL.md`, step 2), and say which you used.

## The two programs

- **The master** is mylab itself: the API, the web UI, and `labctl`'s other end. It keeps everything in its database, runs Ansible against the servers over SSH, and talks to the workers. It runs as two containers, the master and Caddy for TLS, on one Linux host.
- **A worker** runs on each managed server, under systemd. It connects *out* to the master, reports how its host is doing, and runs what the master asks of it against the server's Docker or Kubernetes. The master never talks to Docker itself.

People use mylab three ways, which can all do the same things: the **web UI**, **`labctl`** in a terminal, and the **API**.

## Projects, and who may do what

- **A project** is a set of servers and what runs on them, and the unit of isolation: its servers, SSH keys, playbooks, variables, registries and cluster are its own, and only its members, and the admins, see it.
- **Roles** are sets of permissions, held per project: `owner`, `maintainer`, `operator` and `viewer` come with mylab. An **admin** acts as an owner everywhere.
- **The audit log** records everything that changes something, and every refused sensitive action: who, when, from where.

## Servers, workers and the cluster

- **A server** is a host that the master reaches over SSH, with one of the project's **SSH keys**. Its host key is checked once, and pinned.
- **The cluster:** each project has one, of a type chosen when it's created:
  - **Docker Swarm,** formed by the built-in playbook `swarm-cluster`, which deploys **stacks**: Compose files.
  - **Kubernetes,** either *formed* from the project's servers with k3s, by the built-in playbook `k3s-cluster`, or *connected*: a cluster that exists already, where mylab's workers run as pods. It deploys **resources**, files of Kubernetes objects, into the project's **namespaces**.
- **A new server, in order:** add it to the project, run `worker-install` (the worker is the first thing on a bare server), then `swarm-cluster` or `k3s-cluster`. Then the project can deploy to it.

## Deploying

- **A stack or a resource** is a file with **revisions**: each change saves one, which never changes afterwards, and an older one can be restored.
- **A deployment** applies the latest revision to the cluster. A preview shows what it would change first.

## Playbooks, runs and jobs

- **A playbook** is an Ansible playbook that the master runs against the project's servers: the project's own, the **platform's** (an admin's, for every project, such as one that creates VMs at a provider), or a **built-in** one that comes with mylab.
- **A run** is one execution, applied or as a dry run, with its output kept.
- **A job** is a run on a schedule, such as a backup every night.

## Variables and secrets

- **A variable** is a named value that stacks, resources and playbooks reference by name. A project has its own, and admins define **platform variables** for every project.
- **A secret** variable can be written but never read back, and mylab masks its value in what it shows, as `[masked:NAME]`.
- **A registry** holds a container registry's credentials, so that the cluster can pull private images.

## Watching it

- **The inventory** lists what a project has, its state now, and an "Attention" section of what needs a look.
- **Alerts** fire on what's wrong, such as a disk filling up or a worker gone, and can notify by email or webhook.
- **Logs and terminals** of services and pods, in the web UI and with `labctl`.

## Git, and the company's docs

mylab can follow a git repository, **GitOps**: its folders are **bound** to the platform and to projects, and each push syncs them. The repository's `docs/` become the **company docs**, served to every signed-in user beside mylab's own, and a project's playbooks, stacks and resources follow their files, deployed on each push with auto-deploy. This repository is laid out for exactly that.
