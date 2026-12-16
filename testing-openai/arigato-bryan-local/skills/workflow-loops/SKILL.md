---
name: workflow-loops
description: Add and use a loop in an Arigato Automation workflow for a Shopify store - run steps once for each item of a list (each line item or fulfillment order of an order, each variant or image of a product), with the loop's own workflow, the names its steps use for the item and its parent, how values pass into it, how to skip items and its limits. Use when a workflow must do something "for each" item, when you add steps to a loop's workflow, or when someone asks why a loop was skipped, why a step cannot be added to the top workflow, or why a loop's workflow reads as on.
---

# Loops in an Arigato workflow

A loop runs its own workflow once for each item of a list of the object. All tools below are on the `arigato` MCP server.

## How a loop works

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

## When not to loop

- Do not loop over every variant or image on every product update. A product is "updated" when its stock changes, and that says nothing about its variants' other fields. Start the loop only when the parent shows there is work (a condition before the loop), or do the work on a schedule. Begin the loop's workflow with a condition that turns away an item with nothing to do.
- A decision that needs every item together is made before the loop, in a Custom Action (the `workflow-custom-code` skill). The loop then acts on each item.
