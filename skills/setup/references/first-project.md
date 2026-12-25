# A first project

From nothing to a healthy Docker Swarm with connected workers. Check each step's result before the next: a step that half-worked costs more to untangle later than it does to check now.

`docs/site/README.md` says how servers are created and reached here. If the servers don't exist yet, create them the way it says first. That may be a mylab platform playbook, run with `labctl run <playbook> --platform`.

## 1. The project and its SSH key

```sh
labctl project create <project> --description "<what it's for>"
labctl project use <project>
labctl ssh-key create <key> --generate --description "the master signs in to <project>'s servers with it"
labctl ssh-key get <key> -o json | jq -r .public_key
```

mylab generates the key and keeps its private half. It never leaves the master. The public key has to be in the SSH user's `~/.ssh/authorized_keys` on each server, the way `docs/site/README.md` says: cloud-init, the provider, or someone who already has access. You may not have access yourself. Then hand the person the public key and the exact command, and wait.

## 2. The servers

Decide the roles first:
- **Managers:** 1 for a small cluster, or 3 to survive the loss of one. Never 2: two managers stop working when either one is down, which is worse than one.
- **The others are workers.**

For each server, check its host key before trusting it. That's the only defence against a machine in the middle:

```sh
labctl server probe <address> --ssh-user <user> --ssh-key <key>     # the fingerprint that the master sees
```

Compare that fingerprint with one obtained another way: the provider's console, the VM's creation output, or `ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub` run on the server by someone with access. Only if they match:

```sh
labctl server create <name> --address <address> --ssh-user <user> --ssh-key <key> \
  --cluster-role manager --expected-host-key-fingerprint SHA256:<…>
```

If they don't match, stop, and tell the person.

## 3. Swarm's ports, before the cluster

Swarm needs 2377/tcp to the managers, and 7946/tcp, 7946/udp and 4789/udp between all nodes. `swarm-cluster` doesn't open them, and says so in its description. Behind a host firewall that blocks them, `swarm-cluster` starts the swarm on the first manager, and then fails to join the others.

- **If the servers run ufw,** as Ubuntu images with a hardened cloud-init often do, open the ports between the project's servers only, with this skill's playbook. Ask first, as it changes the servers' firewall:

  ```sh
  labctl playbook validate -f skills/setup/assets/swarm-firewall.yml
  labctl playbook create swarm-firewall -f skills/setup/assets/swarm-firewall.yml \
    --description "Opens Swarm's ports between the project's servers, in ufw"
  labctl run swarm-firewall --follow
  ```

  Copy it to `projects/<project>/playbooks/swarm-firewall.yml` too, so it's in the project's files. Run it again after adding a server.
- **firewalld, or a cloud provider's firewall:** open the same ports between the servers there, the way `docs/site/README.md` says.

## 4. The cluster

```sh
labctl builtin-playbook get swarm-cluster              # its parameters, such as install_docker
labctl run swarm-cluster --builtin --check --follow    # a dry run first
labctl run swarm-cluster --builtin --follow
```

It installs Docker where it's missing, on Debian and Ubuntu, starts the swarm, and joins the other servers.

**If "Join the swarm" fails,** some versions of `swarm-cluster` hide the reason, and leave the node in swarm state `error`. The usual cause is the ports of step 3. Fix the ports first. Then, on that node, `sudo docker swarm leave --force`, and run `swarm-cluster` again: a node in state `error` is refused until it has left. If you can't reach the node, ask the person to run that command.

## 5. The workers

**If the master's certificate is from a private CA,** the servers must trust it first. The worker connects only to a master whose certificate its server trusts, and `worker-install` downloads the worker from the master. Store the CA's root, `site/master/root-ca.crt` (`skills/install-master/references/private-name.md`), as a platform variable, once, then install it with this skill's playbook:

```sh
labctl platform-variable create MASTER_ROOT_CA --value-file site/master/root-ca.crt \
  --description "The mylab master's root CA, which managed servers must trust"
labctl playbook create trust-master-ca -f skills/setup/assets/trust-master-ca.yml \
  --description "Makes the servers trust the mylab master's CA"
labctl run trust-master-ca --follow
```

Then the workers:

```sh
labctl run worker-install --builtin --follow
labctl worker list           # every server: connected, with the master's worker_version
```

## 6. Check

```sh
labctl cluster get           # Quorum: yes, and as many nodes ready as there are servers
labctl inventory             # Attention: empty, or each item explained
```

## 7. Record

Write the project's docs in `projects/<project>/docs/README.md`: its purpose, the servers and their roles, and that it has no stacks yet. Then a `README.md` in the project's folder, beside `docs/`, as a pointer to them: `projects/README.md` shows one. Write the setup's record in `docs/changes/<today>-setup/README.md`.

The next step is usually a reverse proxy, which `/deploy` sets up with its `references/reverse-proxy.md`.
