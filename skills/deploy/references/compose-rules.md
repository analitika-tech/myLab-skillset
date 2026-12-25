# Compose files for mylab

mylab deploys a stack's Compose file with `docker stack deploy`, after its own checks. Most of the Compose specification works. These are the differences, and the patterns that keep deploys predictable.

## What mylab refuses or changes

- **No `build`, `env_file`, `file` in configs or secrets, or bind mounts of relative paths.** Images are built elsewhere, in CI, and the master has no files of yours.
- **Configs take their content inline:**

  ```yaml
  configs:
    site_conf:
      content: |
        server { listen 80; }
  ```

  mylab names a config after its content, so editing the content rolls the services that use it by itself.
- **Secrets come only from secret variables, as Swarm secrets:**

  ```yaml
  secrets:
    db_password:
      environment: APP_DB_PASSWORD      # the project's (or the platform's) secret variable
  services:
    app:
      secrets: [db_password]            # mounted at /run/secrets/db_password
  ```

  A secret variable can't be interpolated as `${APP_DB_PASSWORD}`: mylab refuses that, so a secret never ends up in an environment that `docker inspect` shows. Non-secret variables can be interpolated: `${APP_HOSTNAME}`.
- **Every `$` is interpolated,** in configs' content too. Write `$$` for a literal `$`: nginx's `$$uri`, a shell script's `$$1`. `labctl stack validate` warns about a variable that isn't set, and that warning is usually a `$` that should have been `$$`.
- **Names:** the stack's name is 1 to 24 lowercase letters, digits and hyphens. `<stack>_<service>` must fit in 63 characters.
- **Jobs** (`mode: replicated-job` or `global-job`) run again on every deploy, even when nothing changed.

## Images: pin them to a digest

```yaml
image: nginx:1.30-alpine@sha256:f0727776f9401cbf050049551a438f4a5343b007220b14c9432af54a0bb9a849
```

Publishers rebuild tags, and every deploy resolves tags again, so an unpinned image can change on a deploy that changed nothing else. Get the digest with `docker buildx imagetools inspect <image>:<tag> --format '{{json .Manifest}}' | jq -r .digest`. Keep the tag in front of it, so people can read which version it is.

## Secrets that the application reads

Many images read `VAR_FILE=/run/secrets/<name>` in place of `VAR`. Check the entrypoint of the exact version you pin, not the README. Support is sometimes added after a release, and the README already describes it.

When the image doesn't read `*_FILE`, a small entrypoint exports the files as variables, then runs the image's own entrypoint:

```yaml
services:
  app:
    image: <image>@sha256:<…>
    entrypoint: ["/usr/local/bin/secrets-env"]
    command: ["<the image's CMD>"]          # setting entrypoint drops the image's CMD: repeat it
    configs:
      - source: secrets_env
        target: /usr/local/bin/secrets-env
        mode: 0555
    secrets: [app_key, db_password]

configs:
  secrets_env:
    content: |
      #!/bin/sh
      set -eu
      for pair in APP_KEY:app_key DB_PASSWORD:db_password; do
        var=$${pair%%:*} file=/run/secrets/$${pair#*:}
        [ -s "$$file" ] || { echo "secrets-env: $$file is missing or empty" >&2; exit 1; }
        export "$$var=$$(cat "$$file")"
      done
      exec <the image's entrypoint> "$$@"
```

`docker buildx imagetools inspect <image> --format '{{json (index .Image "linux/amd64").Config}}'` prints the image's entrypoint and CMD. Remove the script once a release of the image reads `*_FILE`.

## Placement and data

- **Data on a node's disk stays on that node.** Without shared storage, pin every stateful service, and everything that shares its volumes, to one node:

  ```yaml
  deploy:
    placement:
      constraints: ["node.hostname == <node>"]
  ```

  Otherwise Swarm may start it on another node, where it starts empty.
- **Nothing backs up a volume by itself.** Say so in the project's `docs/README.md`, and write a ticket, unless the site has backups.
- **A database that isn't ready yet** makes the application exit at its first start, and Swarm restarts it. That's normal for a minute, not for ten.

## Networks between stacks

A stack's networks are named `<stack>_<network>`. To share one, such as the reverse proxy's, give it a fixed name in the stack that owns it, and declare it external in the others:

```yaml
# in the proxy's stack
networks:
  proxy:
    name: proxy
    driver: overlay

# in an application's stack
networks:
  default:
  proxy:
    external: true
```

Deploy the owning stack first: an external network must exist. Across stacks, call services by their full name, `<stack>_<service>`. A short name like `app` is an alias in every network the service joins, and another stack's `app` on the shared network would answer too.

## Ports and firewalls

A port that a service publishes is open to the whole network the node is on. Docker's rules come before ufw's, and similar firewalls', so `ufw deny` doesn't close it. Publish only what must be reached from outside the cluster, usually only the proxy's 80 and 443, and keep everything else on overlay networks.

For a proxy on every node, publish in host mode, with a global service:

```yaml
ports:
  - {target: 443, published: 443, mode: host}
deploy:
  mode: global
```
