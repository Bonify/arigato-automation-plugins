---
name: build-optimized-workflows
description: Build a new Arigato Automation workflow, or add steps to one, for a Shopify store, so that it runs only when it has work to do and does not conflict with the store's other workflows - choose the trigger, conditions, actions, loops and variables, check them against the workflows the store already has, and put them together with the workflows_create and workflows_add tools. Use when someone describes something they want to happen in their store ("when an order comes in, tag it and email the team", "move orders to the right location", "every night, check stock"), asks for a workflow to be made, extended or made faster, asks how a job should be split into steps, or asks whether a new workflow will slow down or clash with the ones they have.
---

# Build an optimized workflow in Arigato

A workflow is a trigger, then steps: conditions, actions, waits, loops and parallel paths. Use plain steps for what they state well, and custom code for the logic that needs it. One big block of code that does a whole job is rarely the right result: it is harder for the merchant to read and change, it has hard limits, and nothing can test it before it runs on a real order. All tools below are on the `arigato` MCP server.

## Plain steps and code: choose for each part

The app has two kinds of tools, and both are there for a reason.

- **Plain steps** (a condition step, a built-in action, a loop) show what they do in words and have a form. The merchant can read them, check them and change them in the editor.
- **Custom Condition and Custom Action** are Twig. They do what no plain step does, and for the right job they are the best tool: one clear piece of logic in one place. Most merchants cannot read or review them.

The question for each part of a job is not "can I write this in Twig?". Almost everything can be written in Twig, in one step. The question is: **does this part need code, or is code only the shorter way for me to write it?**

**Code is the right choice when the part is logic that plain steps state badly or not at all:**

- A calculation over several values (a weight total, a margin, a date that is some days after another).
- A decision with many inputs that depend on each other, where plain steps would be a deep tree of condition steps that is harder to read than ten lines of code.
- A lookup in a table (a region for each postal code, a location for each vendor).
- A comparison no operator makes (one field with another field, a count of the items that pass a test).
- A text built from many fields with its own rules.
- Work on many items that must be decided together, before a loop acts on each.
- A job that would need so many plain steps that the outline is no longer readable.

**Code is the shortcut, not the right choice, when:**

- It tests one field against one value, or a few such tests joined with AND and OR. That is a condition step with rules.
- It only calls one built-in action with `RUN_ACTION`, with no logic around it. That is an action step.
- It does the whole job (the checks, the decision and every change) in one block, when some of those parts are plain checks and plain changes.
- It does for each item what a loop with plain steps does.

**The usual good result is a mix.** Plain condition steps turn away the objects with no work and make the simple choices. One Custom Action does the part that is real logic, and saves its answer with `SET_EXEC`. Plain steps then act on the answer (see "Passing values"). The person can read the outline, and the code is only where code is needed.

How to work:

- **Look at what exists for each part.** `get_condition_docs` gives an object's fields and their operators. `get_action_docs` (with `object_type`, or `search`) gives the built-in actions. Look also when you already know how to write the part in Twig: you choose well only when you know both ways.
- **Then choose for each part, by what the person will have to read.** Two plain rules are better than one line of code. Ten lines of code are better than eight nested condition steps.
- **A value in a setting is not a code step.** A token or a short expression in an action's own setting (an email body, a tag such as `{{ order.name }}`, a metafield value) is normal use of a built-in action.
- **Say where the code is, and why.** In the design you show the person, and in the notes, name each Custom Condition and Custom Action, say in one line what it does, and say why it is code ("it adds up the weight of the items that ship from each location: no plain step does that").
- **When the person asks for code, or for plain steps only, do that.** Say what they give up.

A check before you build: if the design is a trigger and one or two Custom steps, and the job has several checks or several changes, ask of each part "does this need code?". Split out the parts that do not.

**Optimized means two things.** The workflow works only when there is work to do: its first condition turns most events away, and after it has run once on an object it has nothing left to do there. And it fits the store: it does not write what another workflow writes, and it does not make the store's other workflows run for nothing. Workflows that fall behind, fail on every run or seem to loop are nearly always built against one of these, and the cause is often several workflows together, not one bad workflow. "What makes a workflow work well" and "The store's other workflows" below have the rules.

## Steps

1. **Understand the job before you build.** You need: what starts it, which object it is about (order, product, customer and so on), when it must not run, and what must change at the end. If the request leaves one of these open, ask. Do not guess a business rule.

2. **Look at what exists, before you design.** A new workflow shares the store's queue, and the store's objects, with every workflow that is there.
   - `workflows_list` shows the store's workflows: the job may be a change to one of them. `search_workflow_library` finds ready-made workflows for common jobs.
   - Call `workflows_list` again with `trigger` set to the trigger you plan to use and `enabled` true. These workflows run on the same events as yours. Read the ones that touch the same fields, tags or metafields (`workflows_get`, then `workflows_get_step` for the conditions and the actions that write).
   - Make the three checks in "The store's other workflows". When one finds something, **tell the person before you build**, with the other workflow's name and the reason: "This will conflict with **Tag sale products**: both set the tag `sale`, and each one's change starts the other." Say what you would do about it, and that the other workflow should be dealt with too when it should. Do not build around a conflict without saying, and do not change another workflow without a yes.
   - Classic workflows (the older kind) are in the list too, with `type` classic. They run on the same objects, so read them with `workflows_get` (`groups`) when the job writes tags or fields. They are read-only: no tool changes one.

3. **Choose the trigger.** `triggers_list` gives the object types and each one's triggers. The object type cannot change after the workflow is made, so choose it with care (see "Which object, and timing" below). Take the narrowest trigger that carries the change (see "Choosing the trigger"). For a job that runs at set times or once on many objects ("every night", "all products tagged sale"), the trigger is a schedule or a bulk operation: build the steps here, then use the `schedules-and-bulk-runs` skill (or `get_how_to` with that topic) to set the times and choose the objects.

4. **Design the steps, in this order of preference.**
   1. A **condition step** for each "only when" and each "if this, else that". The first one turns away every object the workflow has no work for.
   2. A **built-in action** for each change. `get_action_docs` with `object_type` lists the actions for an object, and `search` finds one by what it does.
   3. A **loop** when the change is on each item of a list of the object (each fulfillment order of an order, each line item, each variant of a product).
   4. A **workflow variable** for a value the merchant will want to change later, or one that is not known yet.
   5. A **Custom Condition** or a **Custom Action** for the part that is real logic: a calculation over many values, a decision with many inputs, a lookup. It is the right tool there. Keep it to that part, and let condition steps and built-in actions do the plain checks and changes, so the merchant can see and change them. "Plain steps and code" above says how to choose.

   Say the design to the person in a few lines before you build it, when it has more than a few steps. Mark each step that is code, with the reason no plain step does it.

5. **Build it.**
   1. `workflows_create` makes the workflow. It is off and has no steps.
   2. Make the variables (`workflows_save_variable` (create true)).
   3. Add the steps from top to bottom. Call each add tool once with no settings first: its answer (`can_set`) gives the setting names and the values each one takes. Do not guess a name or a value.
   4. Add each loop's own steps to the loop's workflow (see "Loops").
   5. Write the Twig with the `write-twig` guide, and pass every block through `check_twig`.

6. **Read it back.** `workflows_get` gives the outline. Check the order of the steps and which path each one is on. Look at each Custom Condition and Custom Action once more: is all of it logic that needs code, or does it hold plain checks and plain changes that can be steps of their own? Move those out now. Then go through "What makes a workflow work well" once more against what you built, the first rule above all: after one run on an object, is there anything left for the workflow to do there?

7. **Write the workflow's notes.** `workflows_update_settings` with `notes` (Markdown). The editor shows the notes with the workflow, so they are where the person, and the next agent, learn how to use it without reading every step. Write them for the merchant, short, in plain words:
   - What the workflow does, in one or two lines.
   - **What to change, and where.** Name each variable by its label and say what it controls: "To change the order amount, set the variable **Big order amount**. A number only, no $ sign." A person should never need to open a step or read code to change a setting.
   - What any step with code does, in one line each (a Custom Condition, a Custom Action). The person cannot read Twig: say what it checks, and which variable it reads.
   - A loop: say what its steps do for each item. Name its workflow there too.
   - What is not obvious from the steps: what counts and what does not ("exactly $150 is not over $150", "a partly shipped order counts as not shipped"), and anything you could not prove.
   - What to check before it is turned on.

   Notes apply at once and change nothing about what the workflow does. When you change a workflow later, read its notes first (`workflows_get`) and update them in the same job: notes that are wrong are worse than none.

8. **Leave it off, and say what is not proven.** No tool tests a workflow without running it. `check_twig` proves that code compiles, not that it gives the right answer. Tell the person to turn the workflow on for one test order (or product), and to read the run on the workflow's Activity page. Turn it on yourself only when they say yes.

## What makes a workflow work well

How the app runs a workflow, which is why the rules below matter:

- **Each event on the trigger starts a task** for the workflow, and the task waits in the store's queue. A store's queue is worked one task at a time, the highest priority first, and nothing joins repeat work: five edits to one product are five tasks. So one busy workflow makes every other workflow in the store late.
- **Each change a workflow makes to a product, an order or a customer makes Shopify send an "updated" event for it.** That event starts every workflow the store has on that object's "updated" trigger. The app drops the event for the workflow that made the change. It does not drop it for the others.
- **A run can be late.** When the store is busy, a step runs minutes or hours after its event, and it works with the object as it was at the event. Work that waits for two weeks is dropped.
- **Events come in bursts.** An import, a nightly sync from another system or a sale sends tens of thousands of events in an hour. A workflow that does a little too much on each event is fine on a quiet day and days behind after a burst.

The rules:

1. **Done means done.** After the workflow has run once on an object, its own condition must be false for that object. The condition tests the same thing the action sets, on the same owner (a product's metafield is not a variant's metafield). "Title contains Mini, then add to the collection" is true again on every later update; "title contains Mini and the product is not in the collection" is not. Without this the workflow runs again on every update of the object for as long as it is on. Think of the failed case too: when the action fails, the condition stays true, and the same object fails again on each update.
2. **No "updated" trigger without a condition that most events fail.** A workflow that acts on every update of every product, order or customer is the first thing to fall behind.
3. **The cheap condition first.** A rule on the object's own fields (title, tags, type, status, price) is decided from the event. A rule on a metafield, a collection, stock at a location, the customer's tags on an order, or the product of a line item must be read from Shopify, for each event. Put a rule of the first kind first, and make it the one that turns most objects away.
4. **Write only what changes.**
   - The actions that add or remove tags and set a metafield do not write when the value is right already. They need no "is not tagged yet" rule for that.
   - The action that sets an object's fields always writes. Guard it with a condition.
   - Shopify changes some values when it saves them: a phone number, a handle, HTML in a description. Text you write then never equals what is stored, so "already right" is never true. Guard with "is blank", or compare with the stored form.
   - Never remove a value and add it back in one run (remove every date tag, then add today's). That is two writes, and two events for every other workflow, to change nothing. Remove only what is wrong.
5. **An "add" side and a "remove" side must not both be true, and one of them must be false most of the time.** "Add the tag if X, remove it if not X" acts on every event, because every object passes one side: test for the tag too ("X and not tagged", "not X and tagged"). When one side is "one or more variants are over 1", the other is "every variant is under 1", not "one or more". Check a product with mixed variants, and one with an empty value.
6. **Use the store's real names.** Copy a tag, a vendor or a metafield key from the store's data (`query_store`), not from the request. A rule on a tag that no product has ("Final-Sale" for "Final Sale") is true or false for every product. Use the same text in the condition and in the action.
7. **Do not loop over every variant or image on every product update.** A product is "updated" when its stock changes, and that says nothing about its variants' other fields. Start the loop only when the parent shows there is work (a condition before the loop), or do the work on a schedule (see "Choosing the trigger"). Begin the loop's workflow with a condition that turns away an item with nothing to do.
8. **Guard a write that Shopify refuses for some objects**: SMS consent for a customer with no phone, a date from an empty field, a handle another product has. A refused write fails on every update of that object.
9. **Leave no placeholder and no dead id.** Every address, URL, collection and location in a step is real and exists now (`query_store`). Put an id the person may change in a variable. Never put one object's id where the object of the run is meant.
10. **Take it that the run is late.** Do not compare with "now" in a condition (an order "created less than 15 minutes ago" is never that when the run is an hour late): use the object's own dates. Make a second run on the same object harmless.
11. **Leave the priority as it is.** A higher priority does not make the store faster: it moves the wait to the other workflows, and a busy workflow with a high priority can stop the rest from running at all.
12. **A message is sent once.** An email or a notification on every update of an object needs a condition that is false after the first one (a tag such as `notified`).
13. **One workflow with a list, not a copy for each value.** When the job is the same thing for each of many tags, locations or categories, build one workflow that holds the list, not one workflow for each. A short list is a condition step with one rule for each value (OR groups), or one rule with an operator that takes a list. Use a variable, or a lookup in a Custom Action, when the list is long or the merchant will change it often. Ten copies are ten tasks for each event. Say the cost in the notes: one mistake in the shared code stops all of them, so check each value's path.
14. **Code is checked against real data.** `check_twig` proves that code compiles. Read the fields the code uses from `get_tokens`, and a GraphQL field from `search_shopify_schema`: a field that Shopify removed fails on every run.

When the person asks for something these rules speak against, build what they asked for only after you have said the cost in plain words and offered the other way: "This will run on every product update, about N a day in this store. A nightly schedule does the same work once for each product. Which do you want?"

## The store's other workflows

Make these three checks at step 2, with the workflows `workflows_list` gave for the trigger and the object.

1. **Does another workflow write what yours writes?** For each object, one workflow sets a field, a tag or a metafield, to one value. When two workflows can set it for the same object, go through each mix of the tags and values their conditions test, and say what each workflow does with it. If two of them write different values for one mix, they fight: each write starts the other, and the value flips for as long as both are on. The common form is two workflows that each read "does not have my tag" as "clear the field". The cure is conditions that cannot both be true (each "does not have" side leaves out the other workflow's objects), or one workflow that owns the field.
2. **Does another workflow's condition read what yours writes?** Then your write makes it act. That can be what the person wants (one workflow hands on to the next): say that it happens. Check that it does not write back something your own condition reads, which is a circle.
3. **How many workflows are on this trigger, and on the object's "updated" trigger?** Each event starts all of them, and each write of yours to the object starts all the "updated" ones. Make your changes in as few writes as you can. When the store has several workflows that differ in one value only, do not add one more: say so, and offer one workflow with a list (rule 13).

The app stops a workflow from starting again on its own change. Do not count on that to make a design safe: it does nothing for a second workflow, for a run that is many hours late, or for another system that saves the same object. Build so that no circle exists.

When you see, on the way, a workflow that fails on every run, one that has waited for days, or one with a lowered priority, say it in one line and offer the `store-health-check` skill. Do not fix it as part of this job.

## Choosing the trigger

- **"Updated" triggers are the busiest, "product updated" most of all.** Shopify sends it when stock changes, when the product is ordered, when a variant changes, and when any app or workflow writes to the product. Use it only when the workflow must act on any change of a product.
- **Take the narrowest trigger that carries the change.** "Created" for a value that is set once. A trigger for the thing that changes (stock, a fulfillment, a payment) when `triggers_list` has one, in place of the parent's "updated". One order event, not all of them, when the later events do not change what the workflow reads.
- **A schedule, when the person can wait.** "Every night, on the products updated since yesterday" does the work once for each product, where a trigger does it once for each update. Ask what delay is fine ("at once, within the hour, by the next morning?"), then use the `schedules-and-bulk-runs` skill.
- **A bulk run for what is in the store already.** A new workflow acts on objects from their next event on. To bring the old ones up to date, start one bulk run. Do not widen the trigger for that.

## Conditions

- A condition step has a true path and a false path. They join again after it. To put a step on a path, add it with `after_step` set to the condition step and `path` set to `true` or `false`.
- "Else if" is another condition step on the false path of the one before.
- One step can hold several rules. `workflows_add_condition_rule` with a `group` adds an AND to that group; with no group it starts a new OR group. Use this before you add a second step for the same paths.
- `get_condition_docs` gives the fields of an object and the operators of each. For a list such as tags, choose with care between "any item" and "no item": "any tag is not X" is true for almost every order, "no tag equals X" is what people mean.
- Look for the field first. Most checks have one: tags, totals, dates, addresses, the customer of an order, metafields, the items of a list with "any item" and "no item". Several plain rules in one step are better than one rule in code.
- The "Custom Condition" field of an object is Twig: the rule is true when the code prints `true`. The add tool's answer with no field lists the fields an object has, this one among them when it has it. Use it for a check that no field has, and to read a value that an earlier Custom Action saved for the run (see "Passing values"): `{{ exec["decision"] == "ship" ? "true" : "false" }}`.
- Parallel paths (`workflows_add_step` (type parallel_paths)) run all their paths at once. They are not a choice between paths: for that, use a condition step.

## Loops

- `workflows_add_step` (type loop) with no `target_path` lists what the object can loop over (`lists`), for example `order.fulfillment_orders` or `order.line_items`.
- A loop has its own workflow. The answer gives its id as `child_id`: add the loop's steps with the add tools and that id as `workflow_id`. Its changes go live with the top workflow.
- The loop's workflow runs once for each item, on the item's own object type. A loop over `order.fulfillment_orders` runs on a fulfillment order, so the actions for a fulfillment order (move, hold, and so on) can be used there. They cannot be added to the order workflow itself.
- In the loop's workflow the item has its own name (`fulfillment_order`), and the object of the workflow above is `parent` (`{{ parent.name }}` for the order). `order` is not a name there. Conditions can read the parent's fields too.
- The workflow above waits. Its next step starts when every item is done.
- Values go down, not up: the loop's workflow can read `exec` values and the top workflow's variables. It cannot hand a value back. So a decision that needs every item together is made before the loop, and the loop then acts on each item.
- A loop takes every item of the list, at most 250, with no filter of its own. To skip items, start the loop's workflow with a condition step on the item's fields. Not every object has a Custom Condition (a fulfillment order has none): when the check needs code, make it at the top of a Custom Action in the loop's workflow.
- An empty list is not an error: the loop is skipped.
- The loop's list cannot be changed later. Remove the loop and add another.
- **Name the loop's workflow and give it notes.** It is made with a general name ("Product workflow") and no notes. `workflows_update_settings` works on it as on any workflow, with its id (`child_id`): give it a name that says what it does for one item ("Tag each product on the order"), and one or two lines of notes: what it does, and which workflow's loop starts it.
- The loop's workflow reads `enabled: true` when the workflow above is off. That is how the app keeps a loop's workflow, and it is not a problem: it has no trigger of its own and runs only when the workflow above starts it. Do not turn it off, and do not tell the person about it.

## Publishing a draft

Step changes to a workflow that has been turned on wait in its draft and do not run. Call `workflows_publish` when the person asks for the changes to go live. It never publishes on your call: the person says yes to that one publish, in their AI app or at the link the answer gives (`approval.approve_url`, good for 15 minutes, one use). Say what changed before you call. After a link, wait for them, then read `approvals_get`. Do not say it is published until an answer says `published`.

## Deleting a workflow

`workflows_delete` deletes one workflow for good: its steps, its sub-workflows, its draft and its waiting items. There is no restore. Call it only when the person asked for that workflow, by name, to be deleted. It never deletes on your call: the person approves each delete, in their AI app or at the link the answer gives. Tell them its name, whether it is on, and what it does before you call. To keep a copy, export it first (`workflows_export`). When they only want it to stop, turn it off (`workflows_set_enabled` (enabled false)). Do not say it is deleted until an answer says `deleted`.

## What is normal

These are how the app works. Do not report them to the person as problems or as things to check, and do not try to correct them:

- A loop's workflow that reads `enabled: true` under a workflow that is off (see "Loops").
- An action whose `wait` reads `""`: it runs at once, the same as "Instantly".
- Settings that the app fills in by itself on a step (`twig_tokens_unsafe_html`, `cw_timezone`, `custom_wait`, a loop's `run_once`): leave them, and leave them out of your answer.
- Step numbers that change when a step is added before them. A step's `id` does not change.
- A workflow that was never turned on saves its steps on the workflow itself, with no draft (`saved_to`).

Take it that the app's own steps do what they say: a loop runs once for each item, a wait waits, a tag action adds the tag. Do not list those as "not proven". Keep "not proven" for your own work: code you wrote, a value you chose without knowing, a field you used in place of the one that was asked for.

## Custom Action

- A Custom Action is for logic that plain steps state badly or not at all (see "Plain steps and code"). Keep each one to one job.
- A Custom Action is Twig that calls other actions with `RUN_ACTION` (now) or `QUEUE_ACTION` (later, as its own job). `get_custom_action_spec` gives each action's arguments.
- **Limits, for each Custom Action step:** 25 `RUN_ACTION` calls, 250 `QUEUE_ACTION` calls, and 10 seconds of run time. Reading a token that needs a call to Shopify uses that time too. Over a limit, the step fails with an error; what it did before that stays done. You cannot change these limits.
- When the work does not fit, split it over more than one Custom Action step and pass values between them, or move the per-item work into a loop.
- `RUN_ACTION("error", {...})` fails the step on purpose. It stops the code there and stops the workflow: no later step runs. Use it only for that.
- To write something to the run's log, print it (the output is shown with the run), or use `RUN_ACTION("log", { title: "...", body: ... })`.
- A built-in action that a step cannot be given can often be called from code: `get_custom_action_spec` says whether an action can.

## Passing values

- `{% do SET_EXEC("name", value) %}` in a Custom Action saves a value for the rest of the run. Later steps read it as `exec["name"]` in their Twig, and a condition step reads it with a Custom Condition. Loops below read it too.
- **Use a new name each time.** A later step that saves under a name that is already there does not replace the value for the steps after it. Save `stock_1`, `stock_2`, not `stock` twice.
- This is how one Custom Action decides and plain steps act: the code saves the decision, then a condition step for each outcome reads it. Use it only for a decision that condition steps on the object's own fields cannot make. When they can, use them: the person then reads the rule in the editor, not in code.
- A value the order should carry (so that other tools and people see it) goes on the order itself: a tag, a note attribute or a metafield. The action that adds a note attribute replaces one of the same name.

## Reading data

- Read from the run's own tokens first. `get_tokens` with the `object_type` lists them; use `path` to go into a nested object. Many nested objects are loaded for you when the code reads them: an order's line items give each product (its tags, vendor, published date) and each variant (its inventory levels by location), and the order's fulfillment orders give each one's location and lines. This costs no `RUN_ACTION` call.
- A product's `tags` is one text, with commas. Split it, and trim each tag, before you compare.
- Use a GraphQL request from code only for what the tokens do not have. `search_shopify_schema` gives the fields. `query_store` runs a read-only query on the real store and reports what it cost (`cost`): Shopify refuses a query that requests more than 1000 points, and the cost grows with each page size in the query. `query_store` cannot read orders or customers, so a query on those cannot be tried there.
- `query_store` also finds the store's real ids (locations, collections, products). Put real ids in the workflow, not placeholders.

## Values that are not known yet

- A workflow variable (`workflows_save_variable` (create true)) is a named value that the merchant can change without opening a step. Twig reads it as `{{ workflow_vars["NAME"].value }}`. A loop's workflow reads the variables of the top workflow.
- Use one for an id, an address or a number that the merchant will give later. Tell them which variables to fill in, and where.
- Some settings take only a value that is in the store now (a location, a collection). A variable cannot go in such a setting. Then call the action from a Custom Action and pass the variable as the argument, or build the step after the thing exists.
- Looking a thing up by its name on every run also works, but it costs a call each run and breaks when someone renames it. Prefer an id in a variable.

## Which object, and timing

- **Put the workflow on the object the decision is about.** A decision about a whole order (where it ships from, whether it is held) belongs in an order workflow: one run for each order. It then acts on the order's parts with a loop.
- A workflow on a part (a fulfillment order, a line item) runs once for each part. An order with three fulfillment orders gets three runs, which can run at the same moment and can each see the others' changes half done. Choose it only when each part is decided by itself, with nothing from the other parts.
- A trigger starts the run when Shopify sends the event, and each step is queued, so a step runs a short time after the event, not at the same instant.
- **Do not add a wait on a guess** that something is not ready yet. Build without it. In the first test run, look at whether the step found what it needed: a loop that found no items says "Loop skipped. No items found to loop over." If something was not ready, add a short wait step (`workflows_add_step` (type wait)) before that step then, and tell the person why.
- A wait step is also right when the person asked for a delay.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Give the workflow's name, its link and its id, and the steps in order, one line each.
- Say what you assumed, and what the request did not say.
- List what the person must do before it is on: fill in variables, connect an integration, give a permission (`get_permissions`). For an integration, `get_integrations` says whether it is on. One with no settings you can turn on (`integrations_set_enabled` (enabled true), after a yes). One with settings is turned on by the person: give them its `settings_url` and never ask for its key.
- Say that it is off and has not run, and how to test it on one object.
- When a part of the request cannot be built with the tools, say so. Do not build something else in its place without saying.
- Say what you found in the store's other workflows: a conflict, a workflow that will run on each of this one's changes, copies that could be one. Name each workflow, give the reason in one line, and say what you would do. Say it too when you looked and found nothing.
- Say how often it will run, when you can tell ("on each new order" or "on every product update, which is the store's busiest event").
