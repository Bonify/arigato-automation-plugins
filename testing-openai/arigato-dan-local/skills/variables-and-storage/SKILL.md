---
name: variables-and-storage
description: Work with the values an Arigato Automation workflow keeps and reuses in a Shopify store - workflow variables (make, change, delete, set their values, per-run values), global variables, and the Arigato Database that saves values on products, customers, orders and the shop. Use when someone says "change the discount in my workflow", "add a setting I can change without editing steps", "where is this value saved", "remember something for each product", "why does this token print nothing", "what is stored", or asks which kind of stored value to use.
---

# Variables and storage in Arigato

Arigato has three places for a value that a workflow reads again later. They are easy to mix up, and they do not save in the same way. All tools below are on the `arigato` MCP server.

## Which one

| The value... | Use | Read it with |
|---|---|---|
| is a setting of **one workflow** (a tag to add, an email address, a percent) that a person changes without opening a step | a **workflow variable** | `get_workflow_variables` |
| is the same for **every workflow** in the store | a **global variable** | `get_storage` |
| is saved **by a workflow as it runs**, for one product, customer, order or the shop, and read in a later run | the **Arigato Database** | `get_storage` |

When the person does not say which, ask what the value is for. "A value I change now and then" is a variable. "A value the workflow remembers" is the database.

## Workflow variables

1. **Read first.** `get_workflow_variables` gives each variable's label, name, type, value (a Secret's value is never shown), choices, whether it can be changed per run, whether a step uses it, and the Twig that prints it.
2. **Make one.** `workflows_save_variable` (create true) with `name`, `label` and `type`. Call it with no `type` to see the types; nothing is made then.
   - `name` is what steps use: 3 to 30 characters, only a to z, 0 to 9 and _. It cannot be changed later, so choose it with care.
   - select, radios and checkboxes need `options`.
   - `value` is the first value.
   - The answer gives `twig`: what to put in a step's field to read the variable. A new variable changes nothing until a step reads it.
3. **Change a value.** `workflows_set_variable_values` with `values`: each name with its new value. Call it with no `values` to see what each type takes. A value the type does not take is refused with the reason.
4. **Change a variable's settings.** `workflows_save_variable`: label, description, choices, required. The name and the type cannot change: delete the variable and make it again.
5. **Delete one.** `workflows_delete_variable`. A variable that a step reads is not deleted: `used_in` gives the steps. Change those steps first, or get the person's yes and send `delete_anyway`. The check reads this workflow's steps only; a sub-workflow can read its parent's variables.

### What applies when

This is the part people get wrong:

- **Making, changing the settings of, and deleting a variable apply at once**, to the live workflow and its draft. No publish is needed, and none can take it back.
- **A value set with `workflows_set_variable_values` is saved in the draft.** The live workflow runs with the old value until the draft is published: by the person in the app, or with `workflows_publish`, which they approve. Say so each time, and give the directions the answer has.
- A workflow that was never turned on has no draft: its values change at once. `saved_to` in the answer says which.
- New choices (`options`) replace the whole list. A value that is not one of the new choices is cleared (`cleared` says so), and a step that reads it gets an empty value. Get a yes before you take a choice away from a workflow that is on.

### Values for one run

A variable that is marked as changeable per run can get its own value for one run, and the saved value stays:

- `workflows_run` (On Demand and HTTP request workflows), a schedule (`workflows_update_schedule`) and a bulk run (`workflows_start_bulk_run`) each take `variables`.
- Use this for "run it once with 20% in place of 10%". Do not change the saved value and change it back.

## Values that are not known when a workflow is built

- A workflow variable (`workflows_save_variable` (create true)) is a named value that the merchant can change without opening a step. Twig reads it as `{{ workflow_vars["NAME"].value }}`. A loop's workflow reads the variables of the top workflow.
- Use one for an id, an address or a number that the merchant will give later. Tell them which variables to fill in, and where.
- Some settings take only a value that is in the store now (a location, a collection). A variable cannot go in such a setting. Then call the action from a Custom Action and pass the variable as the argument, or build the step after the thing exists.
- Looking a thing up by its name on every run also works, but it costs a call each run and breaks when someone renames it. Prefer an id in a variable.

## The Arigato Database and global variables

1. **Overview.** `get_storage` with no `key`: each resource type's keys and how many rows, the shop's own values, the rows the "Run once" setting wrote, and the global variables with their values.
2. **One key.** `get_storage` with `key`, exactly as stored: where it is stored, its values, and which workflows set or read it. This answers "where does this value come from" and "what breaks if I change it".
3. **The tools read storage; they do not write it.** A value gets into the Arigato Database when a workflow's action saves it. To save one, add that action to a workflow (the `build-optimized-workflows` skill; `get_action_docs` has the action's settings). Global variables are changed by the person in the app's Storage page.
4. Values on customers, orders and draft orders are never read by `get_storage`. Say so; do not guess them.
5. A schedule or a bulk run can work on only the objects that have a value saved (the `schedules-and-bulk-runs` skill, `database_filters`).

## When a token prints nothing

- The name is wrong: compare with `get_workflow_variables` (variables) or `get_storage` (stored keys), letter by letter.
- The value was set but not published: a workflow's variable values are in the draft.
- The variable was deleted, or a choice was taken away and the value cleared.
- A stored value was never saved for this object: `get_storage` with the key shows which rows have it.
- A step in a sub-workflow reads the parent's variable, and the parent's was changed.
- To be sure of the Twig, check it with `check_twig` (the `write-twig` skill).

## Care

- Never ask for, print or repeat a Secret's value. To change one, the person sends the new value; do not read the old one back.
- After you make a variable, or change what one is for, say so in the workflow's notes (`workflows_update_settings` with `notes`): the variable's label, what it controls and what to type. The notes are where a person looks to learn what they can change.
- Before you change a value, say the old one and the new one. `was` in the answer gives the old value for an undo.
- A variable can be read by many steps. `get_workflow_variables` says whether a step uses it: read that before you delete or rename.
- Do not use a workflow variable to remember something per product or per order: every run reads the same value. That is the database's job.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Say which of the three it is, in the person's words, before the details.
- For a change: what changed, whether it is live now or waits for a publish, and how to undo it.
- For "where is it saved": the place, the key, and the workflows that set and read it.
