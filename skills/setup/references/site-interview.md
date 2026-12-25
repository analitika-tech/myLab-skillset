# Filling in docs/site/README.md

The goal is a file that lets an agent act correctly in this environment without asking the same questions again. It has facts and procedures, never secret values.

## How to interview

- **Look before you ask.** The person's answers are slower than reading what exists:
  - this repository: older records in `docs/changes/` and `docs/decisions/`, and each project's `docs/`;
  - `labctl inventory` of their projects;
  - their master's `/version`;
  - the address and certificate of the master itself: `curl -vI <url>` shows the issuer.

  Ask to confirm what you found, rather than asking from nothing.
- **Ask a section at a time,** with the questions below adapted to what you already know. Several questions at once are fine when they're about the same thing.
- **Write as you go,** and show the person each section when it's done. They'll correct it faster than they'd describe it.
- **Leave unknowns as placeholders,** and list them in the record. Never fill a section with a guess.
- **A topic that outgrows its section** gets a page of its own, in a folder below: `docs/site/network/README.md`, linked from its section. Only `README.md` files are pages in mylab, so never `docs/site/network.md`.
- **Never write a secret's value.** When the answer is a secret, write its name and where it's kept: "the VPN's API token, in mylab's platform variable `VPN_TOKEN`".

## The sections

**The mylab master**
- What's its URL? Does it have a public certificate, or one from a private CA? Where's that CA's root certificate?
- How was it installed, and how is it upgraded: a directory on a host, a repository, a script? Who may upgrade it?
- Where do its backups go, and how often? Where's the KEK kept? It's needed to read any backup, and must be kept apart from them.
- Where do new versions come from (a releases page or a registry), and do you take pre-releases?

**Reaching things**
- How do people reach the servers and the master: a VPN, the LAN, the internet? Which VPN?
- How is access to a new service granted? For example, a resource and a policy in the VPN. Who does it?
- Any known traps? For example, VPN users whose home network uses the same address range as the servers can't reach them.

**Names and DNS**
- Which zones do services live under? Where are their records managed, and how is one added: a playbook, a script, a provider's console, a pull request?
- How are servers, projects and stacks named?

**Servers**
- Where do servers come from: a hypervisor, a cloud, bare metal? How is a new one created? Is there a mylab platform playbook for it?
- What OS and SSH user do they have by default?
- How does a project's SSH key get onto a new server?
- Is there a host firewall, and what does it allow by default? Note that Docker's published ports bypass ufw and similar firewalls.

**TLS for services**
- Public names: ACME through HTTP, or through a DNS provider's API? Which provider?
- Private names: a private CA, or ACME through DNS? Where are the roots, and how do people's devices come to trust them?

**Registries**
- Which registries do images come from, and go to? Which of them need credentials in mylab?

**Secrets**
- Are there naming conventions for mylab variables, and platform or project scope?
- Which password manager do people use, and where should a generated password for a person go?

**Credentials that expire**
- Which tokens and certificates expire, where are they used, when, and who renews them? `/maintenance` warns about them ahead of time.

**Approvals**
- AGENTS.md lists what an agent asks about first. Is anything here different: stricter, or pre-approved?

**Projects**
- Which mylab projects exist, and what is each for? Each gets a folder in `projects/`, with its docs in `projects/<project>/docs/README.md`.
