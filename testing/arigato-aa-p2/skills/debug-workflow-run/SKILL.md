---
name: debug-workflow-run
description: Find out why an Arigato Automation workflow did not run, failed, was skipped, or did the wrong thing in a Shopify store. Use when someone says a workflow "didn't run", "didn't fire", "failed", "stopped working", "skipped my order", "sent the wrong thing", asks what a workflow did for a given order, customer or product, or asks whether there are logs to check, or to see the logs, the error log or the activity of a workflow.
---

# Debug a workflow run

Find the cause from the store's own records before you explain anything. Do not guess from the workflow's name. All tools below are on the `arigato` MCP server and read only the connected store.

## Where the logs are

No tool has "log" in its name. These are the logs:

- **A workflow's log of runs**: `get_workflow_activity` (the totals, the latest runs with each step's result, and each action's message and error), `runs_list` (every run, up to 14 days back) and `runs_get` (one run, step by step). This is the workflow's Activity page and its error log.
- **The log of a schedule's or a bulk operation's jobs**: `get_workflow_jobs`.
- **What waits, and why**: `get_workflow_queue`.
- **The store's event log**: `get_metrics` with `part` set to `events`.
- **An integration's error log**: `get_integrations` with the integration's name.

When someone asks "are there logs we can check", say yes and read them.

## Steps

1. **Find the workflow.** If the person gave a name and not an id, call `workflows_list` and match the name. If more than one matches, ask which one.

2. **Read what it is.** Call `workflows_get` with the `workflow_id`. Note whether it is on or off, its trigger, and its steps. `steps` is the live workflow, which is what ran. If `draft` is not null, changes wait to be published and are not running yet: say so when the change the person expects is only in the draft. A workflow that is off does not run: say so first.

3. **Read what it did.** Call `get_workflow_activity` with the `workflow_id`. Use `object_id` when the person names an order, customer or product, and `status` when they ask about failures. It gives counts of runs that succeeded, failed or were skipped, the latest runs with each step's result, and what waits in the queue.

4. **Open the run.** For the run in question, call `runs_list` (filter by `status` or `object_id`) and then `runs_get` with the `run_id`. Read it step by step: each condition shows the field, the value, and whether it was met; each action shows done, error or skipped, with the reason and its message.

5. **Open the step that went wrong.** Call `workflows_get_step` with the `workflow_id` and the step's number to see what is saved in it: a condition's operator and value, or an action's settings and Twig code. `step` is the live step, which is what ran. `draft` is the same step with changes that are not published yet.

6. **Check the likely cause.**
   - No run at all: the trigger did not match, the workflow is off, or the items still wait in the queue (`get_workflow_queue`). A loop's workflow (one with a `parent_id`) has no trigger of its own: it runs only when the workflow above reaches its loop step, so look at that workflow's run. It reads `enabled: true` when the one above is off; that is normal. For a scheduled or bulk workflow, read `get_workflow_jobs`, and check what it is set to work on: `workflows_get_schedule` gives the saved filters, and `workflows_find_objects` with `saved` lists the objects they match now. A job that matched nothing has nothing to run.
   - A condition was not met: compare the value in the run with the value saved in the step. Say both values.
   - An action gave an error: quote its message. If the step holds Twig, run `check_twig` on the code. If it is a Custom Action, read `get_custom_action_spec` for the action it calls.
   - An integration action failed: call `get_integrations` with the integration's name to see whether it is connected and what errors its actions logged.
   - A permission error from Shopify: call `get_permissions`.
   - The account ran out of credits or the plan lacks a feature: call `get_account_status`.

7. **Do not run the workflow to confirm.** `workflows_run` is a real run that changes the store. Confirm from the run's activity and the step's settings.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Lead with the cause in one or two sentences, then the evidence: the run, the step, the values.
- Quote ids, values and error messages exactly as the tools returned them.
- Say what to change and where in the app. Use `search_docs` when a help article explains the fix.
- If the records do not show the cause, say what you checked and what is still unknown. Do not invent one.
- Runs are kept for 14 days. Say so if the person asks about an older run.

## Changes need a yes

`workflows_run`, `workflows_enable` and `workflows_disable` change the store, and a run cannot be undone. Never call them to "see what happens". Propose the action, wait for the person to agree, then call it once. `workflows_run` also asks the person to approve the run itself, in their AI app or on a page in Arigato.
