---
name: schedules-and-bulk-runs
description: Run an Arigato Automation workflow on many store objects - set up, change, turn on or stop a schedule (hourly, daily, weekly, monthly, once), start or cancel a bulk operation run, and choose which products, orders or customers it works on with filters, a search query, a customer segment, the Arigato Database or hand-picked items. Use when someone wants a workflow to run "every night", "each Monday", "once on the 1st", "on all products tagged sale", "on these 12 orders", "on my VIP customers", asks what a schedule or bulk run will touch, or wants one paused, changed or stopped.
---

# Schedules and bulk runs in Arigato

A workflow with a trigger runs once for one object when Shopify sends an event. A **schedule** and a **bulk run** are different: they run the workflow on many objects that are in the store already. A schedule does it again and again at set times. A bulk run does it once, now. Both make real changes to a live store, on every object they are given. All tools below are on the `arigato` MCP server.

## Which one

- **Schedule:** the job repeats ("every night", "each Monday at 9"), or runs once at a later time.
- **Bulk run:** the job runs once, now ("tag every draft product", "fix these 40 orders").
- **`workflows_run`:** an On-Demand workflow on a few objects by id, or an HTTP request workflow. It is not a bulk run, and it takes no filters.

## Steps

1. **Read what is there.** `workflows_get_schedule` gives the schedule and the bulk run as they are saved: on or off, the times, the objects, the job that is running. `can_schedule` and `can_bulk_run` say whether the workflow has the trigger for each.

2. **Add the trigger when it is missing.** `workflows_update_triggers` adds a schedule trigger or a bulk operation trigger (`triggers_list` gives the ids for the object type). A trigger that is not an event is the workflow's only trigger.

3. **Learn what can be picked.** `workflows_get_filters` gives, for this workflow's object type: its filters with their operators and values, whether it takes a search query, the store's customer segments, and the Arigato Database's keys. Call it before you write filters. Do not guess a filter's name, an operator or a value.

4. **Choose the objects** (see "Which objects"). Ask when the request does not say which objects: "all products" and "all active products" are different jobs.

5. **Look before you run.** `workflows_find_objects` lists what a selection matches now, with each object's id and title, and `matches` gives the count of all. Nothing is saved and nothing runs. Show the person the count and a few of the objects.

6. **Say what will run.** Say what will run, on how many objects, and when. Then make the call: the person is asked to approve it, in their AI app or on a page in Arigato.

7. **Start it.**
   - Schedule: `workflows_update_schedule` saves the times and the objects. `workflows_enable_schedule` turns it on.
   - Bulk run: `workflows_start_bulk_run`. Call it first with `count_only` true when you have not counted yet; a count works when the workflow is off, and it asks nobody.
   - `workflows_enable_schedule` and the real `workflows_start_bulk_run` never run on your call alone. Either the answer comes back as the call's result, or the call answers `needs_approval` with `approval.approve_url`: give the person that link, say what they will be asked, and wait. `approvals_get` reads how it ended. Do not call again to hurry it, and do not say it started before an answer says so.

8. **Watch it.** `workflows_get_schedule` gives the waiting or running job (`job`, with `total` and `processed`) and, when that one has ended, the result as `last_job`. Its `jobs` is the Jobs page: the active jobs and the last ten. `get_workflow_activity` gives what each action did for each object. `runs_list` does not list the runs of a schedule or a bulk run.

## Which objects

Send **one** way in a call. Each way replaces the one before, also the one a person set on the app's page.

- **Filters and a query.** `filters` is a list of the object type's own filters:
  `[{"filter": "tag", "operator": "equals", "value": "sale"}, {"filter": "created_at", "operator": "gt", "value": "-7 days"}]`.
  `query` is a Shopify search query: `tag:sale vendor:Acme`. An object must match every filter, and the query too when both are sent.
  - Use a filter when `workflows_get_filters` has one for the need. A person can read and change it on the app's page.
  - Use `query` for what no filter has (a field with no filter, OR between terms).
  - A tag, a vendor or a product type that is not in the listed values can still be sent: the list holds only the first of the store's values.
  - A date filter takes a date (`2027-01-15`) or a time counted from the start of each run (`-7 days`, `first day of this month`). On a schedule, use the second kind: "orders of the last 7 days" then moves with each run.
  - `saved_searches` takes the name of a search the person saved in Shopify. `search` is the plain search box.
  - For "has any tag" or "has no vendor", use the operator `not_empty` or `empty` with no value.
- **Picked objects.** `object_ids` is a list of ids, at most 250. The run works on these only, and the filters are not used. Get the ids from `workflows_find_objects`, never from memory. Use it when the person chose some of what a filter matched.
- **A customer segment.** A customer workflow takes no filters and no query. Send `segment` (a segment saved in Shopify, by name) or `segment_query` (Shopify's segment language: `customer_tags CONTAINS 'vip'`). An empty `query` is every customer.
- **The Arigato Database.** `database_filters` runs on the objects that have values saved by the workflow action that saves to the Arigato Database: `[{"key": "loyalty_tier", "type": "string", "operator": "equals", "value": "gold"}]`. An empty list is every object with a value saved. The operator `exists`, with no value, is every object that has that key: `[{"key": "care_notes", "operator": "exists"}]`. The answer lists ids, with no titles, and the ids are not checked against the store: one can be of an object that was deleted. Read one or two of them (`query_store`) before you tell the person how many real objects it is.
- **Every object.** For a schedule, an empty `query` with nothing else. For a bulk run, `all` true: a bulk run on everything is never started by leaving the selection out.

When a filter or a query matches nothing, a bulk run is refused (`nothing_matches`). Check the query's spelling and the filter's values before you try another.

## Schedules

- `frequency` is `hourly` (with `every_hours`, and `start`: `now` or a date and time), `daily`, `weekly` or `monthly` (with `times`), or `once` (with `start`). A time's minutes are 00, 15, 30 or 45.
  - daily: `"times": ["9:00 AM", "5:30 PM"]`
  - weekly: `"times": [{"day": "Monday", "time": "9:00 AM"}]`
  - monthly: `"times": [{"day": 1, "time": "9:00 AM"}]`. `day` is 1 to 28, or `last`.
- Times are in the schedule's `timezone`. Left empty, it is the store's own. Say the timezone when you tell the person the times.
- An hourly schedule counts its next run from the end of the last one. With `start` `now`, it runs at once when it is turned on.
- `workflows_update_schedule` saves only. Nothing runs until `workflows_enable_schedule`.
- **A schedule that is on cannot be changed.** Turn it off (`workflows_disable_schedule`), change it, and turn it on again. Tell the person it was off for a moment.
- A schedule picks its objects again at each run. New objects that match are included; ones that no longer match are not.
- `workflows_disable_schedule` cancels the waiting job, and a job that is running stops before its next object. The settings stay.

## Bulk runs

- One bulk run at a time for a workflow. A second call is refused (`bulk_run_running`) until the first ends or is cancelled.
- `workflows_cancel_bulk_run` stops the objects not reached yet. The runs that are done stay done, with the changes their actions made. There is no pause and no resume.
- To run again after a cancel, start a new bulk run. It works on every object the selection matches, the ones already done too. When that would do harm (a second email, a second tag), narrow the selection first.
- `variables` sets the workflow's variables for this run only.

## Before it can start

Both a schedule and a bulk run are refused until all of these are true. The answer names the one that is not.

- The workflow is on (`workflow_off`). A workflow whose only trigger is a schedule or a bulk operation does nothing by itself when it is on, so the person's yes to the schedule or the run covers turning it on: say that you did. A workflow that also has event triggers starts to run on those events: ask first.
- It has no unpublished changes (`unapplied_changes`). The person publishes or discards them in the app, or you ask with `workflows_publish` or `workflows_discard` and they approve it.
- It has at least one action (`no_actions`).
- The store's plan has schedules or bulk operations (`plan_feature_missing`), and today's limit is not used up (`usage_limit`).

Starting either one raises the workflow's priority, so its jobs are worked before the store's other queued work.

## Care

- A schedule that is turned on, and a bulk run, cannot be taken back: a run that is done stays done. Count first, show the person, and get a yes each time. A yes for one run is not a yes for the next.
- Do not ask to publish, widen a selection, or turn on a workflow that has event triggers, to make a refused call pass. Say what blocks it.
- A wide selection on a workflow that sends email or SMS reaches real customers. Say how many before you start.
- When a schedule exists already, read it first and say what will change. `workflows_update_schedule` gives the old settings back as `was`.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Say what will run, on which objects (the filter in plain words, and the count), and when (the times, with the timezone).
- After a start, give the job's state and where to watch it: the workflow's Jobs tab.
- Say what you did not do: a schedule saved but not turned on, a bulk run counted but not started.
- When the tools cannot pick the objects the person asked for, say so. Do not run on a wider set in its place.
