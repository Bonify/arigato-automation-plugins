---
name: workflow-health-check
description: Check all of a Shopify store's Arigato Automation workflows together, by how they are built - find workflows that conflict (two that set the same field or tag, or that start each other), workflows that run on every event because nothing turns the event away, workflows that are never done with an object, copies that could be one workflow, and steps that can only fail - and report them worst first with what to change. Use when someone asks "are my workflows set up well", "do any of my workflows conflict", "which workflows are wasteful or slow everything down", "audit my workflows", "clean up my workflows", "why do my workflows keep falling behind", or wants every workflow looked at, not one.
---

# Check the health of a store's workflows

This is a check of how the workflows are built, all of them together. It reads only: nothing here changes the store. It finds problems before they show: a badly built workflow looks fine on a quiet day and is days behind after an import or a sale. All tools below are on the `arigato` MCP server.

- "Is my account OK now?" (usage, failures, queues) is the `store-health-check` skill. It reads numbers, and is quick.
- One workflow, in depth, is the `review-workflow` skill.
- The reason for each rule below is in the `workflow-efficiency` skill, and for conflicts in the `workflow-conflict-check` skill (`get_how_to` with those topics). Read it once before a first check.

## What to know first

- **A store has one queue.** It is worked one task at a time. A workflow that takes a task for every event makes every other workflow late, so the workflow that is late is often not the one at fault.
- **Each change a workflow makes to a product, an order or a customer makes Shopify send an "updated" event.** That event starts every workflow the store has on that object's "updated" trigger. So workflows are not separate: one that writes often makes all the others run often.
- **Many actions skip themselves when they would change nothing.** "Add tags" does not run on an object that has the tags already, and "Remove tags" does not run on an object that does not have them. A skipped action writes nothing, so Shopify sends no new "updated" event. An action of this kind with no condition is thus not a loop, and it does not write on every event: do not report it as one. It writes one time for each object, then it is skipped. The workflow can still take a task in the queue for the event, so a condition that turns the event away is still worth a note, as a small saving and not as a fault. Actions that always run do not have this protection: an HTTP request, an email or other message, a log message, a custom action. For those, a missing condition is a real finding. When you are not sure that an action skips itself, say that you are not sure; do not call it a loop.
- Most trouble comes from several workflows together. Read them as a set.

## Steps

1. **List them.** `workflows_list` with `enabled` true, every page (`next_page_token`). Workflows that are off cost nothing: leave them out unless the person asks. Say how many there are. Classic workflows (`type` classic, the older kind) are in the list: include them, because they share the same queue and the same objects. Read one with `workflows_get` (`groups`). They are read-only: no tool changes one, so a cure for a Classic workflow is a change the person makes in the app.

2. **Group them by object and trigger.** Write the groups down: "product updated: 9 workflows", "order created: 3". The large groups on "updated" triggers are where to look first. "Product updated" is the busiest event a store has.

3. **Read each workflow in the groups that matter.** `workflows_get` for the outline, then `workflows_get_step` for each condition and each action that writes. For a store with many workflows, read the "updated" groups in full and the first condition of the rest. Say which ones you did not read.

4. **Make a table as you read.** One line for each workflow:
   - its trigger;
   - what turns an event away (the first condition, in a few words, or "nothing");
   - what it **reads** (the tags, fields and metafields its conditions test);
   - what it **writes** (the tags, fields and metafields its actions set, and messages it sends);
   - whether it has a loop, and over what.

   This table is the check. The findings below come from reading across its lines.

5. **Look for conflicts, across workflows.**
   - **Two workflows write the same thing.** The same field, tag or metafield, for objects that both can match. Go through each mix of the values their conditions test and say what each workflow does. When they write different values for one mix, they fight: each write starts the other, and the value flips for as long as both are on. The common form: each one reads "does not have my tag" as "clear the field".
   - **A circle.** Workflow A writes what B's condition reads, and B writes what A's condition reads. Follow each write to the workflows that read it.
   - **A chain.** A writes what B reads, and it ends there. This may be meant. Say that it happens, as a note.
   - **Undoing.** One workflow adds what another removes.

6. **Look for copies.** Several workflows on one trigger that differ in one value only (a tag, a location, a category, a vendor): the names often show it. Each one takes a task for every event. One workflow that holds the list does the same work.

7. **Look at each workflow by itself.** The `review-workflow` skill has this list in full. The ones that cost the most:
   - An "updated" trigger and nothing that turns an event away, or a condition nearly every object passes ("one or more tags do not equal X").
   - **Never done.** After one run on an object, the condition is still true for it, because the condition does not test what the action sets. It runs again on every later update.
   - "Add if X, remove if not X" where no side tests for the value: it acts on every event.
   - A value removed and added back in one run.
   - A loop over every variant or image under "product updated", with no condition before it.
   - A step that can only fail: a collection, variant or location that is gone (`query_store`), a placeholder left in a setting, a field Shopify no longer has (`search_shopify_schema`).
   - A message sent on every update.
   - A priority that was raised or lowered (`workflows_update_settings` with no setting shows it).

8. **Put the numbers beside the table.** The design says what a workflow can cost. The numbers say what it costs now, and who pays. `get_metrics` with `workflow_id` 0 and `time_range` 7 Days gives the Overview, one row for each workflow that is on. Add to each line of your table:
   - `incoming_webhooks`: how many events started it.
   - `actions_run`, and `actions_per_item`: a workflow with 3 actions that runs once for each object reads 3. A number far above the workflow's count of actions means it works on the same objects again and again: never done, a fight with another workflow, or a loop over every variant.
   - `high_latency_conditions_queued` beside `actions_run`: many checks for few actions is work for nothing.
   - `failed_actions` beside `actions_run`: nearly all failed is a step that can only fail.
   - `total_task_backlog` and `task_time_in_queue_seconds`: what waits now, and for how long.

   The Incoming Webhooks chart in the same answer has the store's events by object and event: that is how busy each trigger is.

9. **Join them: the cause, who waits, and the number between.** A store's queue is one line, so read the rows together, not one at a time.
   - **Who takes the most?** Add up `actions_run` (and the queued checks) for the store, and say each workflow's share. A few workflows usually take most of it.
   - **Do they earn it?** For the ones that take the most, look at your table: is there a design finding (steps 5 to 7)? A workflow that takes a large share and has one is a **cause**.
   - **Who waits?** A workflow with a backlog or a long time in queue and no design finding is a **victim**: it waits behind the causes. Do not report it as the problem, and do not offer to raise its priority.
   - **Say the link in one line**: "The 10 **Stock urgency** workflows took 80% of the store's work this week. **New customer tags** is 12 hours late because it waits behind them."
   - The tools count actions that ran, not actions that changed something: an action that found nothing to change counts as run. To say how much was for nothing, read the latest runs of a cause (`get_workflow_activity`) and count the ones that end in "Nothing to do". Say it as what you saw in those runs, not as a total.
   - `get_workflow_queue` on a cause or a victim says at which steps its tasks wait and what holds them.

   A design finding with numbers behind it comes first. One with none is still a finding, on a store that is quiet now: say "this will cost you when many products change at once".

## Care

- Read, and report. Do not turn off, change or delete a workflow as part of the check. Each fix is its own job, with its own yes: use the `build-optimized-workflows` skill for it. A copy or a dead workflow the person wants gone is deleted with `workflows_delete`, one workflow per call, and each delete waits for the person's approval.
- A workflow that is built badly may still do what the person needs. Say the cost and the other way. Do not call their work wrong.
- Not everything late is a workflow's fault. A burst of updates from another system, or an account out of actions, looks the same in the numbers: `store-health-check` tells them apart.
- Do not count on the app's stop against a workflow starting on its own change to call a circle safe. It does nothing for a second workflow.
- Say what the check cannot see: the run records of Classic workflows (they keep none), other apps that write to the same objects, and what a step with code does beyond what you can read in it.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Lead with one line: how many workflows you read, and the worst finding, or that you found none.
- Then the findings, worst first. A cause with numbers behind it and workflows waiting on it comes before everything; then conflicts, workflows that run on every event, copies, steps that can only fail, and notes. Name the workflows that are late only because they wait, and say that they are not at fault. At most seven; say how many more there are.
- For each: the workflows by name and id, what happens in plain words ("each time **A** sets the shipping text, **B** clears it, and that starts **A** again"), the number that shows it when there is one, and what to change.
- When several findings share one cure (one workflow in place of ten), say it once.
- Say what you read and found fine, in one line.
- Offer the next step by name: "I can change **A** so the two stop fighting" is the `build-optimized-workflows` job.
