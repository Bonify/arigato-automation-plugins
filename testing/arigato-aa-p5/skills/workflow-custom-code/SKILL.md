---
name: workflow-custom-code
description: Decide when a part of an Arigato Automation workflow needs custom code and when plain steps are better, and use a Custom Action or a Custom Condition well - what code is right for, the limits of a Custom Action (RUN_ACTION and QUEUE_ACTION calls, run time), how to pass a value from code to later steps with SET_EXEC and exec, and how to read store data from code. Use when a workflow needs a calculation, a lookup, a decision with many inputs or a comparison no operator makes, when you are about to add a Custom Action or a Custom Condition, or when someone asks "can this be done without code", "why did my custom action fail", "how do I use a value from one step in the next". For the Twig itself, use write-twig.
---

# Custom code in an Arigato workflow

Use plain steps for what they state well, and custom code for the logic that needs it. One big block of code that does a whole job is rarely the right result: it is harder for the merchant to read and change, it has hard limits, and nothing can test it before it runs on a real order. All tools below are on the `arigato` MCP server. Write the Twig itself with the `write-twig` skill, and pass every block through `check_twig`.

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
- A value that a built-in action's form takes only as one fixed choice, when the job must work it out for each run. Example: "send each order to the nearest of our 24 locations". The form of "Move a fulfillment order" takes one fixed location, so plain steps need 24 paths, one move step in each. One Custom Action works out the location and calls the same action with it (`RUN_ACTION("fulfillment_order_move", { location_id: ... })`), and the 24 paths are not necessary. `get_custom_action_spec` says which actions code can call and with which arguments.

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

**Optimized means two things.** The workflow works only when there is work to do: its first condition turns most events away, and after it has run once on an object it has nothing left to do there. And it fits the store: it does not write what another workflow writes, and it does not make the store's other workflows run for nothing. Workflows that fall behind, fail on every run or seem to loop are nearly always built against one of these, and the cause is often several workflows together, not one bad workflow. The `workflow-efficiency` and `workflow-conflict-check` skills have the rules.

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
- **A list from `query_store` comes in pages of 25 items at most.** The first page is not the full list: a store with 40 locations gives 25, and the other 15 are not shown. Ask for `pageInfo { hasNextPage endCursor }` in the query. While `hasNextPage` is true, send the query again with `after: "<endCursor>"`. Do not build on a list before you have all its pages, and say so when you worked with a part of it.
