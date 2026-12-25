# The master's files

A copy of what's this site's own in the mylab master's installation, so that it can be repeated and its upgrades reviewed. The files are in the repository's `site/master/`, not beside this page, which is served as docs:

- `.env`: the master's settings. It holds no secret: the KEK and the SMTP password are files in the host's `/opt/mylab/secrets/` only.
- the overrides beside the release's files in `/opt/mylab`, such as `compose.local.yaml` and `Caddyfile.local`, which upgrades leave alone;
- `root-ca.crt`: the master's root certificate, when it's from a private CA. It's public.

The `install-master` skill writes them when it installs the master (`skills/install-master/SKILL.md`, step 11). When one changes on the host, change it in `site/master/` in the same commit as its record. How the master is upgraded is in [the site's page](../), "The mylab master".
