---
name: review-workflow
description: Explain or review an Arigato Automation workflow in a Shopify store, and check its setup before it is turned on. Use when someone asks "what does this workflow do", "is this workflow set up right", "is it safe to turn on", "what would happen if", wants a list or summary of their workflows, or wants a ready-made workflow for a task.
---

# Review a workflow

Read the workflow from the store, explain it in plain words, and check that it is set up to do it. All tools below are on the `arigato` MCP server and read only the connected store.

## Steps

1. **Find it.** `workflows_list` lists the store's workflows; filter by `enabled`, `trigger`, `tag` or `type`. A Classic workflow (`type` classic, the older kind) can be reviewed too: `workflows_get` gives all of it in `groups` (each group's conditions and its actions with their settings), `get_workflow_activity` gives its recent action results, and it has no steps, draft or run records. It is read-only: no tool changes, runs or schedules it, so say what the person changes in the app.

2. **Read it.** `workflows_get` gives the name, trigger, tags, variables and the outline of the steps: each step's number, kind, action and a one-line summary. `steps` is the live workflow, the version that runs. `draft` is not null when changes wait to be published: it is work in progress, with its own steps. Then call `workflows_get_step` for each step whose settings matter to the review (conditions, and actions that write, send or call out): it gives the settings in full, secrets hidden. Review the live steps, and say so when a draft differs.

3. **Read its notes.** `workflows_get` gives the workflow's notes when it has them. The person who built it (or an agent) may have written there how to use it and what to change. Say when the notes and the steps do not agree.

4. **Explain it.** Say what starts it, what it checks, and what it does, in the order it happens. Name each path of a condition. Use the store's own names for workflows and steps.

5. **Look for problems.** A loop's workflow that reads `enabled: true` under a workflow that is off is normal and is not a problem: it runs only when the workflow above starts it.
   - Twig in a step: run `check_twig` on it.
   - An action that needs an integration: `get_integrations` shows whether the store has it connected.
   - A condition that can never be met, or that is always met.
   - An action that changes many records or sends messages to customers, with no condition before it.
   - A schedule or bulk operation: `workflows_get_schedule` shows when it runs and which objects it is set to work on (filters, a segment, picked objects), and `workflows_find_objects` with `saved` lists what that matches now. It also shows the jobs (`jobs`).
   - A feature the plan does not have, or credits: `get_account_status`.

6. **Look at what it costs the store.** A workflow can do the right thing and still make the store's workflows late. The `build-optimized-workflows` skill has the reason for each of these (`get_how_to` with that topic). Check:
   - **After one run on an object, is its condition false for that object?** If the condition does not test what the action sets (or tests a product's metafield where the action sets a variant's), it runs again on every later update.
   - An "updated" trigger with no condition, or with one that nearly every object passes. Read "one or more tags do not equal X" as it is written: it is true for almost every object.
   - "Add if X, remove if not X" where no side tests for the value: it acts on every event.
   - A value removed and added back in one run.
   - The action that sets an object's fields with no condition, or a written value that Shopify saves in another form (a phone number, a handle, HTML): it writes every time.
   - A loop over every variant or image under a "product updated" trigger, with no condition before it.
   - A step that points at one fixed collection, variant or location (does it exist? `query_store`), a placeholder left in a setting, or a GraphQL field Shopify no longer has (`search_shopify_schema`).
   - A write that Shopify refuses for some objects, with no condition for them.
   - A condition that compares with "now".
   - A priority that was raised or lowered (`workflows_update_settings` with no setting shows it).
   - **The other workflows.** `workflows_list` with this workflow's `trigger`: does another one write the same field or tag, or read what this one writes? Are there several that differ in one value only? Each change this workflow makes starts every workflow on the object's "updated" trigger.

   Say each finding with its cost in plain words ("it runs again on every product update and changes nothing") and what to change. Not every late or failed run is the workflow's fault: a burst of updates from another system, or an account that is out of actions, does the same. Read the numbers (step 8) before you call a design wrong.

7. **Do not test by running it.** `workflows_run` is a real run that changes the store, so it is not a test: use it only when the person asks for a run, and the person is then asked to approve that run. To say what the workflow would do for one object, read the steps and their settings and reason from them, and say that it is your reading, not a test.

8. **Look at its history if it has run.** `get_workflow_activity` and `get_metrics` show what it did. Many runs that end in "Nothing to do", or many runs for few objects, mean the workflow runs far more often than it has work.

## Give the link

Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. Give it once with your review, with the workflow's name as its text, so the person can open what you reviewed. Do not repeat it on every mention.

## When the person wants a new automation

Call `search_workflow_library` first: there may be a ready-made workflow. Tell the person its name and what it does, and that they install it from the Library page in the app. When nothing fits, build it with the `build-optimized-workflows` skill.

## Changes need a yes

`workflows_set_enabled`, `workflows_run` and `workflows_import` change the store. A run makes real changes in the store and in connected apps and cannot be undone. Before any of them:

1. Say exactly what will happen and to what.
2. Wait for the person to agree.
3. Call the tool once. `workflows_run` then asks the person to approve the run, in their AI app or on a page in Arigato (`needs_approval` with `approval.approve_url`: give them the link and wait; `approvals_get` reads how it ended). If you do not get an answer, read the result first (`runs_list` for a run, `workflows_list` for an import) before you call it again: a second `workflows_run` runs the workflow a second time.

An imported workflow is saved off. Offer `workflows_set_enabled` (enabled true) as a separate step, after the person has looked at it.
