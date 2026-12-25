# Platform playbooks

mylab's platform playbooks: an admin writes them, every project can run them, and they're the only playbooks that may run tasks on the master, such as one that creates a VM through a provider's API. A playbook for one project's servers goes in `projects/<project>/playbooks/` instead.

- **One file each,** directly in this folder: `<name>.yml` or `<name>.yaml`. The playbook is named after the file, without its extension: `create-vm.yml` is `create-vm`. Two files of one name, `x.yml` and `x.yaml`, are both refused.
- **Support files,** such as a cloud-init file that a playbook copies, go in a subfolder, such as `create-vm/`. mylab ignores subfolders, and this README.
- **With GitOps,** mylab's platform playbooks' binding reads this folder, and a push updates the playbooks. A push never runs one. Without it, update one in mylab after a change here, in the same commit as its record:

  ```sh
  labctl platform-playbook validate -f playbooks/<name>.yml
  labctl platform-playbook update <name> -f playbooks/<name>.yml
  ```

| Playbook | In mylab as | What it does |
| --- | --- | --- |
