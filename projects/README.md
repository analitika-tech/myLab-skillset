# Projects

One folder per mylab project, named after it:

```text
projects/<project>/
  README.md                 a pointer to docs/README.md, so the forge shows the way there
  docs/README.md            what runs here now: servers, stacks, where data lives, how to change it
  docs/<topic>/README.md    more pages, when docs/README.md grows
  <stack>/compose.yaml      a Swarm project's stack: one per folder, named after the folder
  <namespace>/<name>.yaml   a Kubernetes project's resource <name>, in the namespace <namespace>
  playbooks/<name>.yml      the project's playbooks, each named after its file
  scripts/<name>.sh         scripts for this project alone, as scripts/README.md says
```

- **The folder's name is the stack's name.** `labctl stack apply -f <stack>/compose.yaml`, run from the project's folder, names the stack after its folder, as Docker Compose does, and so does mylab when it reads the folder from git. A folder of another name would start a second copy of the stack. The name is 1 to 24 lower-case letters, digits and hyphens.
- **Files here are what runs.** Change a stack by editing its file here, then deploying it, never by editing it in the web UI alone. Otherwise the next deploy from here undoes the change. With GitOps, mylab reads this folder itself: `README.md`'s GitOps section says what it reads.
- **The project's docs** are in `docs/`, which mylab serves to the project's members, as `docs/README.md` at the repository's root says. `docs/README.md` says what can't be seen in the files: which node holds which data, what isn't backed up, which variables a stack needs, and anything a newcomer would trip over. The project's own `README.md` is only a pointer to it:

  ```markdown
  # <project>

  <What it's for, in a sentence.> Its docs, what runs here and how to change it, are in [docs/](docs/).
  ```
- **The project's scripts** are listed in its `docs/README.md`, with what each does and how to run it. `scripts/check.sh` fails on one that isn't listed.
- **Nothing else directly in the project's folder** is read by mylab, and `docs/` and `playbooks/` are never stacks or namespaces.
