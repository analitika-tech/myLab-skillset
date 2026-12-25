# When a deploy goes wrong

## It runs long, and prints the same progress again and again

`overall progress: 0 out of 1 tasks` for more than a minute or two usually means that a service's tasks start and crash, again and again. The deploy waits until its timeout. Look now, in another terminal:

```sh
labctl service tasks <stack>_<service> --history --project <project>   # each task's state, exit code and error
```

Several `failed` tasks with `task: non-zero exit (1)` is a crash loop. A task that stays `pending` can't be placed: a constraint that matches no node, or not enough memory.

## Reading the log of the right task

`labctl logs <stack>_<service>` mixes the lines of every task the service had, old crashes included. A fix can look as if it failed when you're reading the previous task. Read the newest task's lines alone:

```sh
labctl service tasks <stack>_<service> --project <project>     # the current task's ID
labctl logs <stack>_<service> --project <project> --tail 2000 -o json \
  | jq -r '.lines[] | select(.task_id | startswith("<first characters of the ID>")) | "\(.ts[11:19]) \(.text)"'
```

`labctl exec <stack>_<service> -- sh` opens a shell in a running container, for a closer look.

## Common causes

| What you see | Usually |
| --- | --- |
| The application says a password is empty, or "access denied (using password: NO)" | It doesn't read `*_FILE` at this version: `compose-rules.md` has the startup script |
| `network <name> not found`, or the deploy warns about an external network | The stack that owns the network isn't deployed yet: deploy it first |
| A task stays `pending`, with "no suitable node" | A placement constraint matches no node, or no node has the resources |
| `502` from the proxy | The upstream's name is wrong (use `<stack>_<service>`), the service isn't on the proxy's network, or it isn't up yet |
| An image can't be pulled | The registry's credentials aren't in mylab, or the digest doesn't exist for this platform |
| nginx, a script or Caddy misbehaves only under mylab | A `$` that wasn't written `$$`, so interpolation emptied it |
| The application exits at once, then works a minute later | Its database wasn't ready: normal at the first start |

## A global service that reports success too early

Some mylab versions report a global service's deployment as succeeded after its first node. Check every node:

```sh
labctl service tasks <stack>_<service> --project <project>      # one running task per node, all of the new spec
```

## Going back

```sh
labctl revision list <stack> --project <project>
labctl revision restore <stack> <number> --deploy --follow --project <project>
```

Then restore the file in `projects/` to match, so the next deploy doesn't undo the rollback.

## The cluster itself

```sh
labctl cluster get --project <project>      # quorum, and nodes ready
labctl worker list --project <project>      # every worker connected
```

A deploy goes through a manager's worker. With none connected, it's refused with `cluster_unavailable`.

## When it's the platform

When mylab hides an error, or reports something wrong, work around it, record the workaround, and write a ticket, so the platform gets fixed and the workaround can go.
