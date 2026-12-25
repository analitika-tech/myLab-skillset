# labctl on this machine

`labctl` is mylab's command-line client, and the skills' way to talk to a master. The master serves the `labctl` of its own version, which always fits it: download it from there, rather than reuse one from elsewhere. `install-master` runs this once the first admin exists, and `gitops` and `upgrade-master` run it when `labctl` is missing, logged out or older than the master.

## What's there

```sh
labctl version 2>/dev/null || echo "labctl: not installed"
labctl context list 2>/dev/null
labctl auth status 2>/dev/null
curl -fsS https://<domain>/version      # cli_version: the labctl that this master serves
```

`labctl version` must equal the master's `cli_version`. Skip to the login when it does.

## Install it

```sh
os=$(uname -s | tr '[:upper:]' '[:lower:]')                       # darwin or linux
arch=$(uname -m); case $arch in x86_64) arch=amd64;; aarch64|arm64) arch=arm64;; esac
url=https://<domain>
curl -fsSo labctl "$url/api/v1/cli/downloads/$os/$arch"
curl -fsS "$url/api/v1/cli/downloads/$os/$arch/sha256" | shasum -a 256 -c   # Linux: sha256sum -c
```

The checksum's line names the file `labctl`, so run it where you downloaded it. **A checksum that doesn't match:** stop, and tell the person. Don't install it.

Then install it, which may need `sudo`: ask first. Without `sudo`, use a directory of the person's own that's in their `PATH`, such as `~/.local/bin`:

```sh
sudo mkdir -p /usr/local/bin && sudo install -m 0755 labctl /usr/local/bin/labctl && rm labctl
labctl version          # must equal the master's cli_version
```

- **On Windows,** use the PowerShell command of mylab's "Install labctl" page. The web UI's **Command line** page shows it with the URL filled in.
- **A certificate error** means that the master's certificate is from a private CA that this machine doesn't trust yet: `private-name.md`, "Trusting the CA". Never skip verification: a binary downloaded without it could be anyone's.

## Log in

```sh
labctl login https://<domain>
```

It prints a code, opens the person's browser, and waits. Only they can approve it: tell them to sign in, check that the page shows the same code, and choose **Approve**. Without a browser on this machine, such as over SSH, add `--no-browser`, and give them the URL to open anywhere. With two-factor authentication on, the browser asks for the code, not `labctl`.

Then:

```sh
labctl auth status          # who they are, what they may do, and when the session ends
labctl project list
```

The session ends after 7 days without use, and 30 days after the login in any case. What the person may do decides what the skills can do for them: connecting a repository, for example, takes an admin. When something is missing, say which permission, and that an admin can grant it.
