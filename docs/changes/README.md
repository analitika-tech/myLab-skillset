# Changes

A record of each change made to this company's mylab infrastructure, by a person or an agent: one folder per change, `YYYY-MM-DD-<what>/`, whose `README.md` is written from `_template.md`. Its images, such as a screenshot of what was checked, go beside it. mylab shows each record as a page, oldest first.

- It's written in the same commit as the change, so that `git log` ties the change to its reason.
- It's not edited afterwards. A later change writes its own record, and links this one if it matters, by its folder: `../YYYY-MM-DD-<what>/`.
- It never holds a secret's value: variables are named, and their values live in mylab or the password manager.
