---
name: build-optimized-workflows
description: Build a new Arigato Automation workflow, or add steps to one, for a Shopify store, so that it runs only when it has work to do and does not conflict with the store's other workflows - choose the trigger, conditions, actions, loops and variables, check them against the workflows the store already has, and put them together with the workflows_create and workflows_add tools. Use when someone describes something they want to happen in their store ("when an order comes in, tag it and email the team", "move orders to the right location", "every night, check stock"), asks for a workflow to be made, extended or made faster, asks how a job should be split into steps, or asks whether a new workflow will slow down or clash with the ones they have.
---

# Build a workflow in Arigato

A workflow is a trigger, then steps: conditions, actions, waits, loops and parallel paths. Build it so that it runs only when it has work to do, fits the store's other workflows, and is something the merchant can read and change. All tools below are on the `arigato` MCP server.

This skill is the order to work in, and the rules for every build. The detail for a part of a job is in a skill of its own: read it only when the job has that part (see "Read more, when the job needs it"). A simple job (a trigger, a condition, one or two built-in actions) needs this skill only.

## Steps

1. **Understand the job before you build.** You need: what starts it, which object it is about (order, product, customer and so on), when it must not run, and what must change at the end. If the request leaves one of these open, ask. Do not guess a business rule.

2. **Look at what exists, before you design.** A new workflow shares the store's queue, and the store's objects, with every workflow that is there.
   - `workflows_list` shows the store's workflows: the job may be a change to one of them. `search_workflow_library` finds ready-made workflows for common jobs.
   - Call `workflows_list` again with `trigger` set to the trigger you plan to use and `enabled` true. These workflows run on the same events as yours. From their names and summaries, decide which ones can touch the same fields, tags or metafields as your workflow.
   - **When your workflow writes something (a tag, a field, a metafield) and one or more of them can touch the same thing, do the full check in the `workflow-conflict-check` skill before you build.** When your workflow writes nothing to the store's objects (it only logs, sends a message or calls another service), or none of them is related, say in one line that you looked and found nothing, and go on. Do not read every workflow in full for that.

3. **Choose the trigger.** `triggers_list` gives the object types and each one's triggers. The object type cannot change after the workflow is made, so choose it with care: put the workflow on the object the decision is about. Take the narrowest trigger that carries the change: "created" for a value that is set once, an "updated" trigger only when the workflow must act on a change. For a job that runs at set times or once on many objects ("every night", "all products tagged sale"), the trigger is a schedule or a bulk operation: build the steps here, then use the `schedules-and-bulk-runs` skill to set the times and choose the objects.

4. **Design the steps, in this order of preference.**
   1. A **condition step** for each "only when" and each "if this, else that". The first one turns away every object the workflow has no work for.
   2. A **built-in action** for each change. `get_action_docs` with `object_type` lists the actions for an object, and `search` finds one by what it does.
   3. A **loop** when the change is on each item of a list of the object (each fulfillment order of an order, each line item, each variant of a product). Read the `workflow-loops` skill first.
   4. A **workflow variable** for a value the merchant will want to change later, or one that is not known yet (the `variables-and-storage` skill).
   5. A **Custom Condition** or a **Custom Action** for the part that is real logic: a calculation over many values, a decision with many inputs, a lookup. Keep it to that part, and let condition steps and built-in actions do the plain checks and changes, so the merchant can see and change them. Read the `workflow-custom-code` skill first.

   Say the design to the person in a few lines before you build it, when it has more than a few steps. Mark each step that is code, with the reason no plain step does it.

5. **Build it.**
   1. `workflows_create` makes the workflow. It is off and has no steps.
   2. Make the variables (`workflows_save_variable` (create true)).
   3. Add the steps from top to bottom. Call each add tool once with no settings first: its answer (`can_set`) gives the setting names and the values each one takes. Do not guess a name or a value.
   4. Add each loop's own steps to the loop's workflow.
   5. Pass every block of Twig through `check_twig`. A token or a short expression in an action's own setting (an email body, a tag such as `{{ order.name }}`) is normal use of a built-in action, not a code step. Use the `write-twig` skill for more than that.

6. **Read it back.** `workflows_get` gives the outline. Check the order of the steps and which path each one is on. Then go through "The rules for every build" once more against what you built, the first rule above all: after one run on an object, is there anything left for the workflow to do there?

7. **Write the workflow's notes.** `workflows_update_settings` with `notes` (Markdown). The editor shows the notes with the workflow, so they are where the person, and the next agent, learn how to use it without reading every step. Write them for the merchant, short, in plain words:
   - What the workflow does, in one or two lines.
   - **What to change, and where.** Name each variable by its label and say what it controls. A person should never need to open a step or read code to change a setting.
   - What any step with code does, in one line each. The person cannot read Twig: say what it checks, and which variable it reads.
   - A loop: say what its steps do for each item.
   - What is not obvious from the steps: what counts and what does not ("exactly $150 is not over $150"), and anything you could not prove.
   - What to check before it is turned on.

   Notes apply at once and change nothing about what the workflow does. When you change a workflow later, read its notes first (`workflows_get`) and update them in the same job: notes that are wrong are worse than none.

8. **Leave it off, and say what is not proven.** No tool tests a workflow without running it. `check_twig` proves that code compiles, not that it gives the right answer. Tell the person to turn the workflow on for one test order (or product), and to read the run on the workflow's Activity page. Turn it on yourself only when they say yes.

## The rules for every build

Each event on the trigger starts a task in the store's queue, and each change a workflow makes to an object starts every workflow on that object's "updated" trigger. So a workflow that does a little too much on each event makes the whole store late.

1. **Done means done.** After the workflow has run once on an object, its own condition must be false for that object. The condition tests the same thing the action sets. "Title contains Mini, then add to the collection" is true again on every later update; "title contains Mini and the product is not in the collection" is not. A workflow that only logs or reads is done by nature.
2. **No "updated" trigger without a condition that most events fail.** Put a rule on the object's own fields (title, tags, type, status, price) first: it is decided from the event, with no read from Shopify.
3. **Write only what changes.** The actions that add or remove tags and set a metafield do not write when the value is right already. The action that sets an object's fields always writes: guard it with a condition.
4. **Use the store's real names.** Copy a tag, a vendor or a metafield key from the store's data (`query_store`), not from the request. Leave no placeholder and no dead id: put an id the person may change in a variable.
5. **A message is sent once.** An email or a notification on every update of an object needs a condition that is false after the first one (a tag such as `notified`).
6. **Leave the priority as it is.**

These are the short form. The `workflow-efficiency` skill has all of them with the reasons, and the rules for an add side and a remove side, late runs, bursts and copies. Read it when the workflow is on an "updated" trigger and writes to the object, when it has an add side and a remove side, or when the person asks for speed.

When the person asks for something these rules speak against, build what they asked for only after you have said the cost in plain words and offered the other way.

## Read more, when the job needs it

Read a skill by its name, or call `get_how_to` with the name as the topic. Read each one once, and only for a job that has that part.

| The job has... | Read |
|---|---|
| Another workflow that can touch the same tag, field or metafield | `workflow-conflict-check` |
| A loop ("for each line item", "each variant") | `workflow-loops` |
| A calculation, a lookup, a decision with many inputs, or any Custom Action or Custom Condition | `workflow-custom-code`, and `write-twig` for the Twig |
| An "updated" trigger with writes, an add side and a remove side, a choice of trigger or object that is not clear, a wait, or a request for speed | `workflow-efficiency` |
| A value the merchant will change later, or one that is not known yet | `variables-and-storage` |
| A schedule or a bulk run | `schedules-and-bulk-runs` |

## Conditions

- A condition step has a true path and a false path. They join again after it. To put a step on a path, add it with `after_step` set to the condition step and `path` set to `true` or `false`.
- "Else if" is another condition step on the false path of the one before.
- One step can hold several rules. `workflows_add_condition_rule` with a `group` adds an AND to that group; with no group it starts a new OR group. Use this before you add a second step for the same paths.
- `get_condition_docs` gives the fields of an object and the operators of each. For a list such as tags, choose with care between "any item" and "no item": "any tag is not X" is true for almost every order, "no tag equals X" is what people mean.
- Look for the field first. Most checks have one: tags, totals, dates, addresses, the customer of an order, metafields, the items of a list with "any item" and "no item". Several plain rules in one step are better than one rule in code.
- The "Custom Condition" field of an object is Twig: the rule is true when the code prints `true`. The add tool's answer with no field lists the fields an object has, this one among them when it has it. Use it for a check that no field has, and to read a value that an earlier Custom Action saved for the run (the `workflow-custom-code` skill): `{{ exec["decision"] == "ship" ? "true" : "false" }}`.
- Parallel paths (`workflows_add_step` (type parallel_paths)) run all their paths at once. They are not a choice between paths: for that, use a condition step.

## Publishing and deleting

- **Publishing a draft.** Step changes to a workflow that has been turned on wait in its draft and do not run. Call `workflows_publish` when the person asks for the changes to go live. It never publishes on your call: the person says yes to that one publish, in their AI app or at the link the answer gives (`approval.approve_url`, good for 15 minutes, one use). Say what changed before you call. After a link, wait for them, then read `approvals_get`. Do not say it is published until an answer says `published`.
- **Discarding a draft.** `workflows_discard` removes all the unpublished changes of a workflow, also the ones the person made by hand in the editor, and it cannot be undone. Call it only when the person asks for it. It needs their yes, in the same way as a publish. Say what will be lost before you call. The live workflow does not change.
- **Deleting a workflow.** `workflows_delete` deletes one workflow for good: its steps, its sub-workflows, its draft and its waiting items. There is no restore. Call it only when the person asked for that workflow, by name, to be deleted. It never deletes on your call: the person approves each delete, in their AI app or at the link the answer gives. Tell them its name, whether it is on, and what it does before you call. To keep a copy, export it first (`workflows_export`). When they only want it to stop, turn it off (`workflows_set_enabled` (enabled false)). Do not say it is deleted until an answer says `deleted`.

## What is normal

These are how the app works. Do not report them to the person as problems or as things to check, and do not try to correct them:

- A loop's workflow that reads `enabled: true` under a workflow that is off.
- An action whose `wait` reads `""`: it runs at once, the same as "Instantly".
- Settings that the app fills in by itself on a step (`twig_tokens_unsafe_html`, `cw_timezone`, `custom_wait`, a loop's `run_once`): leave them, and leave them out of your answer.
- Step numbers that change when a step is added before them. A step's `id` does not change.
- A workflow that was never turned on saves its steps on the workflow itself, with no draft (`saved_to`).

Take it that the app's own steps do what they say: a loop runs once for each item, a wait waits, a tag action adds the tag. Do not list those as "not proven". Keep "not proven" for your own work: code you wrote, a value you chose without knowing, a field you used in place of the one that was asked for.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Give the workflow's name, its link and its id, and the steps in order, one line each.
- Say what you assumed, and what the request did not say.
- List what the person must do before it is on: fill in variables, connect an integration, give a permission (`get_permissions`). For an integration, `get_integrations` says whether it is on. One with no settings you can turn on (`integrations_set_enabled` (enabled true), after a yes). One with settings is turned on by the person: give them its `settings_url` and never ask for its key.
- Say that it is off and has not run, and how to test it on one object.
- When a part of the request cannot be built with the tools, say so. Do not build something else in its place without saying.
- Say what you found in the store's other workflows: a conflict, a workflow that will run on each of this one's changes, copies that could be one. Name each workflow, give the reason in one line, and say what you would do. Say it too when you looked and found nothing.
- Say how often it will run, when you can tell ("on each new order" or "on every product update, which is the store's busiest event").
