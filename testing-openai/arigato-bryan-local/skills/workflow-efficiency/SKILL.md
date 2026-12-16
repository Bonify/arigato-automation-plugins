---
name: workflow-efficiency
description: Make an Arigato Automation workflow in a Shopify store run only when it has work to do - how the app queues and runs workflows, the rules that stop a workflow from running again on every update, writing for nothing, falling behind or failing on each run, which trigger to choose (created, updated, a narrower event, a schedule or a bulk run), which object to put the workflow on, and when a wait is right. Use when you build or change a workflow on an "updated" trigger or one that will run often, when a workflow has an add side and a remove side, when someone asks for a workflow to be made faster or asks "why does this run on every update", "why is my store's queue behind", "which trigger should I use".
---

# Workflows that run only when there is work

**Optimized means two things.** The workflow works only when there is work to do: its first condition turns most events away, and after it has run once on an object it has nothing left to do there. And it fits the store: it does not write what another workflow writes, and it does not make the store's other workflows run for nothing (the `workflow-conflict-check` skill). Workflows that fall behind, fail on every run or seem to loop are nearly always built against one of these. All tools below are on the `arigato` MCP server.

## How the app runs a workflow, and the rules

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
7. **Do not loop over every variant or image on every product update.** A product is "updated" when its stock changes, and that says nothing about its variants' other fields. Start the loop only when the parent shows there is work (a condition before the loop), or do the work on a schedule (see "Choosing the trigger" below). Begin the loop's workflow with a condition that turns away an item with nothing to do.
8. **Guard a write that Shopify refuses for some objects**: SMS consent for a customer with no phone, a date from an empty field, a handle another product has. A refused write fails on every update of that object.
9. **Leave no placeholder and no dead id.** Every address, URL, collection and location in a step is real and exists now (`query_store`). Put an id the person may change in a variable. Never put one object's id where the object of the run is meant.
10. **Take it that the run is late.** Do not compare with "now" in a condition (an order "created less than 15 minutes ago" is never that when the run is an hour late): use the object's own dates. Make a second run on the same object harmless.
11. **Leave the priority as it is.** A higher priority does not make the store faster: it moves the wait to the other workflows, and a busy workflow with a high priority can stop the rest from running at all.
12. **A message is sent once.** An email or a notification on every update of an object needs a condition that is false after the first one (a tag such as `notified`).
13. **One workflow with a list, not a copy for each value.** When the job is the same thing for each of many tags, locations or categories, build one workflow that holds the list, not one workflow for each. A short list is a condition step with one rule for each value (OR groups), or one rule with an operator that takes a list. Use a variable, or a lookup in a Custom Action, when the list is long or the merchant will change it often. Ten copies are ten tasks for each event. Say the cost in the notes: one mistake in the shared code stops all of them, so check each value's path.
14. **Code is checked against real data.** `check_twig` proves that code compiles. Read the fields the code uses from `get_tokens`, and a GraphQL field from `search_shopify_schema`: a field that Shopify removed fails on every run.

When the person asks for something these rules speak against, build what they asked for only after you have said the cost in plain words and offered the other way: "This will run on every product update, about N a day in this store. A nightly schedule does the same work once for each product. Which do you want?"

## Choosing the trigger

- **"Updated" triggers are the busiest, "product updated" most of all.** Shopify sends it when stock changes, when the product is ordered, when a variant changes, and when any app or workflow writes to the product. Use it only when the workflow must act on any change of a product.
- **Take the narrowest trigger that carries the change.** "Created" for a value that is set once. A trigger for the thing that changes (stock, a fulfillment, a payment) when `triggers_list` has one, in place of the parent's "updated". One order event, not all of them, when the later events do not change what the workflow reads.
- **A schedule, when the person can wait.** "Every night, on the products updated since yesterday" does the work once for each product, where a trigger does it once for each update. Ask what delay is fine ("at once, within the hour, by the next morning?"), then use the `schedules-and-bulk-runs` skill.
- **A bulk run for what is in the store already.** A new workflow acts on objects from their next event on. To bring the old ones up to date, start one bulk run. Do not widen the trigger for that.

## Which object, and timing

- **Put the workflow on the object the decision is about.** A decision about a whole order (where it ships from, whether it is held) belongs in an order workflow: one run for each order. It then acts on the order's parts with a loop.
- A workflow on a part (a fulfillment order, a line item) runs once for each part. An order with three fulfillment orders gets three runs, which can run at the same moment and can each see the others' changes half done. Choose it only when each part is decided by itself, with nothing from the other parts.
- A trigger starts the run when Shopify sends the event, and each step is queued, so a step runs a short time after the event, not at the same instant.
- **Do not add a wait on a guess** that something is not ready yet. Build without it. In the first test run, look at whether the step found what it needed: a loop that found no items says "Loop skipped. No items found to loop over." If something was not ready, add a short wait step (`workflows_add_step` (type wait)) before that step then, and tell the person why.
- A wait step is also right when the person asked for a delay.
