# Our docs

This company's own docs about its mylab infrastructure. They're written next to what they describe, and change in the same commits. When mylab follows this repository, it serves this folder to every signed-in user as the company docs, and each project's `projects/<project>/docs/` to the project's members.

| Page | What's there |
| --- | --- |
| [site](site/) | How this site works: the master, the network, DNS and VPN, the servers, TLS, registries, secrets, and what needs a person's approval. The skills read it before they act, so that generic steps fit this environment |
| [site/master](site/master/) | The master's installation, whose files are in the repository's `site/master/` |
| [changes](changes/) | A record of each change, by a person or an agent: what, why, and how it was checked |
| [decisions](decisions/) | Decisions that had real alternatives, with their reasons |

A project's own docs, what runs there and how to change it, are in its `projects/<project>/docs/`.

## How they're laid out

mylab shows them the way the forge does:

- **Only `README.md` files are pages.** Other Markdown files aren't shown, searched or served. The records' `_template.md` files are the only others here, on purpose. `scripts/check.sh` refuses any other Markdown file under `docs/` and `projects/*/docs/`.
- **A folder is a navigation item,** nested as the folders are, and sorted by name, so the records stay oldest first. Its `README.md` is its page.
- **A new page is a new folder:** `site/network/README.md` rather than `site/network.md`, and `changes/<YYYY-MM-DD-what>/README.md` for a record. Its images go beside it: PNG, JPEG, GIF or WebP, never SVG, which mylab doesn't show.
- **Link to a page by its folder,** such as `[the network](site/network/)`, or by its `README.md`. A link to any other file, such as a `compose.yaml`, goes to the forge. `scripts/check.sh` fails on a relative link to a file or folder that doesn't exist.

## Keeping them current

`site/README.md` is filled in as the skills go: `install-master` writes "The mylab master", `gitops` writes "GitOps", and the rest is asked of the person when a task first needs it. When something changes, the record of that change updates it in the same commit. When it grows, give a topic a page of its own below it, such as `site/network/README.md`, and link it from `site/README.md`, which the skills read first.
