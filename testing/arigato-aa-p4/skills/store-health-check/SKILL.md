---
name: store-health-check
description: Check how a whole Arigato Automation account is doing in a Shopify store - plan and action usage against the limit, schedule and bulk operation credits, workflows with failed actions, items stuck in queues, disconnected integrations and missing Shopify permissions - and report it worst problem first. Use when someone asks "is everything running OK", "are my workflows working", "why is everything slow or stuck", "am I going to run out of actions", "anything failing this week", "why did I get this limit email", or wants a regular check-up without naming one workflow.
---

# Check the health of an Arigato account

This is a check of the whole account, not of one workflow. It reads only: nothing here changes the store. When the question is about one workflow or one run that went wrong, use the `debug-workflow-run` skill (or `get_how_to` with that topic). All tools below are on the `arigato` MCP server.

## Steps

1. **Start with the account.** `get_account_status` gives the plan and what it includes, the actions used this month against the limit with the projected total and the reset date, today's schedule and bulk operation credits, the limit and failure emails that were sent, how many workflows are on and off, and which workflows had failed actions or have items waiting. `days` is how far back to count failures, 1 to 14 (7 when left out). Most answers start here.

2. **Look at the load.** `get_metrics` with `workflow_id` 0 gives the whole store's Metrics page: the task queue banner, the Overview table (each workflow that is on, with its backlog, deferred tasks, actions run and time in queue), and each chart's totals. Use the `time_range` that fits the question: 24 Hours for "today", 7 Days for "this week".

3. **Go one level down only where step 1 or 2 points.** Do not read every workflow.
   - A workflow with items waiting: `get_workflow_queue` says how many, at which steps, and what holds them (the workflow is off, the store is out of actions, a step cannot run, recent errors).
   - A workflow with failed actions: `get_workflow_activity` with `status` failed gives the workflow's error log: the latest failed runs and each action's message.
   - A schedule or bulk operation cancelled by an error: `workflows_get_schedule`.

4. **Check what the workflows depend on**, when failures point there.
   - `get_integrations` lists the services and whether this store has each one on. Name one integration to get the errors its actions logged in the last 14 days. A key that stopped working is fixed by the person on the integration's settings page (`settings_url`): never ask for the key.
   - `get_permissions` lists the Shopify permissions that are on and any default the store is missing. An "access denied" or "requires the read_x scope" error is a permission.

5. **When the store is behind, find what fills the queue.** The workflow that is late is often not the cause: it waits behind others. A store's queue is one line, so read the Overview rows of step 2 together:
   - **Who takes the most?** Add up `actions_run` for the store and say each workflow's share. A few workflows usually take most of it.
   - **Who waits?** The rows with a `total_task_backlog` or a long `task_time_in_queue_seconds`. When these are not the ones that take the most, they are waiting behind those.
   - **Is the work for something?** `actions_per_item` far above the workflow's count of actions means it works on the same objects again and again. Many `high_latency_conditions_queued` for few `actions_run` is checks for nothing. `failed_actions` near `actions_run` is a step that can only fail.
   - **Is the store busier than usual?** The Incoming Webhooks chart has the events by object and event; name the chart for it day by day.

   Then say the cause, who waits, and the number between: "**Stock urgency** took 80% of the store's work this week; **New customer tags** is 12 hours late behind it." Do not offer to raise the late workflow's priority: that moves the wait to another workflow.

   What to look for in the workflows that take the most:
   - **Much work for little change.** The tools count actions that ran, and one that found nothing to change counts as run. `get_workflow_activity` on the workflow shows the latest runs: count the ones that end in "Nothing to do", and say it as what you saw in those runs.
   - **Many workflows on one trigger.** `workflows_list` with `enabled` true: several workflows with the same trigger whose names differ in one value (a tag, a location, a category) each take a task for every event. One workflow with a list does the same work.
   - **A workflow that fails on every run with the same message.** It points at something that is gone (a collection, a variant), was never filled in, or that Shopify always refuses. It does no work and uses the queue.
   - **Workflows that write to the same objects.** Each write makes Shopify send an "updated" event, which starts every workflow on that trigger. Two that set the same field or tag can keep each other running.
   - **A workflow with items waiting and no runs for days**, or one whose priority was lowered: busier workflows are taken first.
   - **A jump in events from outside**: an import, a nightly sync, a sale. The charts show the day it began. The workflows are then not wrong, but one that acts on every update turns a burst into days of backlog.

   The `workflow-health-check` skill reads every workflow's steps and finds the ones that conflict or run on every event; this skill reads the numbers only. The `review-workflow` skill checks one workflow's design, and `build-optimized-workflows` has the rules and the reasons (`get_how_to` with either topic).

6. **Decide what matters.** In this order:
   - Out of actions, or the projected total is over the plan's limit before the reset date. Workflows stop when actions run out.
   - Schedule or bulk operation credits used up for today.
   - Many workflows failing at once: look for one shared cause (an integration, a permission, the limit) before you list them one by one.
   - A queue that grows and does not drain. Name the workflows that fill it (step 5), not only the ones that wait.
   - One workflow that fails again and again.
   - Workflows that are off with items waiting: turning one on works through its queue.
   - Everything else is a note, not a problem.

## Care

- Say numbers with their period: "212 failed actions in the last 7 days", not "many failures".
- A failed action is not always a fault of the workflow: an order with no email cannot be emailed. Read a message or two before you call it broken.
- Do not turn workflows on or off, run anything, or change a plan to make a number look better. This skill only reads. Say what the person can do, and where.
- When the person wants a backlog gone, not worked through, `workflows_empty_queue` drops every item waiting in one workflow's queue. It cannot be undone, and it runs only after the person approves that one call (in their AI app, or at the link the answer gives). Offer it only after you said what filled the queue, with the count, and only when they do not want those runs. Turning the workflow off keeps the items; say that choice too.
- Customer details are never in these answers. Do not ask for them.
- The plan is changed by the person in the app (My Account). Give the steps, not a promise that a higher plan fixes it: say what the limit is and what the use is.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Lead with one line: all is well, or the worst problem.
- Then at most five findings, worst first. For each: what is wrong, the number that shows it, the workflow's name and id, and the next step.
- Say what you checked and found fine, in one line, so the person knows it was looked at.
- Say what you could not see (customer and order values, a period longer than 14 days for failures, 30 days for metrics).
- Offer the next step by name: "I can look at why workflow 123 fails" is the `debug-workflow-run` job.
