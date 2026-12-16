---
name: workflow-conflict-check
description: Check a new or changed Arigato Automation workflow against the Shopify store's other workflows before it is built or turned on - find another workflow that writes the same tag, field or metafield, one whose condition reads what this workflow writes, and how many workflows run on the same trigger. Use when a workflow you are building or changing writes a tag, a field or a metafield and the store has other workflows on the same trigger or the same object, or when someone asks "will this clash with my other workflows", "why does this value keep flipping", "why do these two workflows keep starting each other".
---

# Check a workflow against the store's other workflows

A new workflow shares the store's queue, and the store's objects, with every workflow that is there. Two workflows that write the same value fight, and one workflow's write starts the others. All tools below are on the `arigato` MCP server.

## What to read

- Call `workflows_list` with `trigger` set to the trigger of the workflow and `enabled` true. These workflows run on the same events. Call it also for the object's "updated" trigger when the workflow writes to the object.
- Read only the ones that touch the same fields, tags or metafields: `workflows_get`, then `workflows_get_step` for the conditions and the actions that write. Do not read a workflow whose name and outline show that it works on other values.
- Classic workflows (the older kind) are in the list too, with `type` classic. They run on the same objects, so read them with `workflows_get` (`groups`) when the job writes tags or fields. They are read-only: no tool changes one.

## The three checks

1. **Does another workflow write what yours writes?** For each object, one workflow sets a field, a tag or a metafield, to one value. When two workflows can set it for the same object, go through each mix of the tags and values their conditions test, and say what each workflow does with it. If two of them write different values for one mix, they fight: each write starts the other, and the value flips for as long as both are on. The common form is two workflows that each read "does not have my tag" as "clear the field". The cure is conditions that cannot both be true (each "does not have" side leaves out the other workflow's objects), or one workflow that owns the field.
2. **Does another workflow's condition read what yours writes?** Then your write makes it act. That can be what the person wants (one workflow hands on to the next): say that it happens. Check that it does not write back something your own condition reads, which is a circle.
3. **How many workflows are on this trigger, and on the object's "updated" trigger?** Each event starts all of them, and each write of yours to the object starts all the "updated" ones. Make your changes in as few writes as you can. When the store has several workflows that differ in one value only, do not add one more: say so, and offer one workflow with a list (rule 13).

The app stops a workflow from starting again on its own change. Do not count on that to make a design safe: it does nothing for a second workflow, for a run that is many hours late, or for another system that saves the same object. Build so that no circle exists.

When you see, on the way, a workflow that fails on every run, one that has waited for days, or one with a lowered priority, say it in one line and offer the `store-health-check` skill. Do not fix it as part of this job.

## What to do with a finding

**Tell the person before you build**, with the other workflow's name and the reason: "This will conflict with **Tag sale products**: both set the tag `sale`, and each one's change starts the other." Say what you would do about it, and that the other workflow should be dealt with too when it should. Do not build around a conflict without saying, and do not change another workflow without a yes. Say it too when you looked and found nothing.
