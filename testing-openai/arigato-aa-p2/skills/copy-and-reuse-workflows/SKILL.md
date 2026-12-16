---
name: copy-and-reuse-workflows
description: Reuse Arigato Automation workflows instead of building from nothing - find a ready-made workflow in the Library, copy a workflow inside one Shopify store (export, then import), or export one for the person to import in another store, then check what the copy needs before it is turned on. Use when someone says "copy this workflow", "duplicate it", "move my workflows to my other store", "back up my workflows", "is there a template for this", "what does the Library have", or wants the same automation in several stores.
---

# Copy and reuse workflows in Arigato

There are two ways to get a workflow without building it step by step: the **Library** of ready-made workflows, and a **copy** of one the person has already, by export and import. A copy is always made switched off. All tools below are on the `arigato` MCP server.

## Which one

- **The person describes a job and has no workflow for it:** search the Library first. If nothing fits, build it with the `build-optimized-workflows` skill.
- **The person has a workflow and wants it again** (a second version, another store, a backup): export and import.
- **A small change to a workflow that exists:** do not copy. Change it with the `build-optimized-workflows` skill.
- **The workflow is a Classic workflow** (`type` classic in `workflows_list` and `workflows_get`): it cannot be exported or copied, and you cannot make a Classic workflow. See "A Classic workflow" below.

## The Library

1. `search_workflow_library` with the few words a merchant would type: "tag vip customers", "slack order". If nothing comes back, try fewer or other words before you say there is none.
2. Each card has the name, what it does, its object type, triggers and actions, and whether this store needs a higher plan for it. Say that when it does.
3. The tools here do not install a Library workflow. The person installs it from the Library page in the app. Give the workflow's name so they can find it, then offer to review it after (`review-workflow`).
4. A Library workflow is a start, not a finished job. After it is installed, read it (`workflows_get`) and say what the person must set: variables, an integration, a tag or an email address.

## Copy a workflow

1. **Read it first.** `workflows_get` gives the workflow with the outline of its steps. Say what will be copied, by name and id.
2. **Export.** `workflows_export` gives the signed export in `export_file`, the same as the app's Export button.
   - The export holds the workflow's settings as they are stored, secrets included. Keep it as you keep a password: do not print it in your answer, do not put it in a file the person did not ask for, and do not send it anywhere but `workflows_import`.
   - It needs a connection that can change workflows.
3. **Import.** `workflows_import` with the export as `file`: one exported workflow, or a list of up to 10.
   - Every workflow in the file is checked first. If one cannot be imported, none is.
   - Each one becomes a **new** workflow, switched off, with its sub-workflows, tags and variables. Nothing that exists is changed, and nothing is replaced: importing twice makes two copies.
   - A connection works for one store. To copy to another store, the import runs on a connection to that store. Say so when you have only one.
4. **Tell them apart.** A copy has the same name as its original. Rename it with `workflows_update_settings` when both are in one store.
5. **Check the copy before it is on** (next section).
6. **Turning it on is a separate yes.** `workflows_set_enabled` (enabled true) makes it run on real events. Ask.

## A Classic workflow

A Classic workflow is the older kind. The tools read it and never change, run, export or copy it.

1. **Say it plainly.** You cannot copy a Classic workflow and you cannot build one.
2. **Offer the other way.** You can build a new Canvas workflow that does the same job. Ask if they want it. Do not build it before they say yes.
3. **After a yes, read it in full.** `workflows_get` gives its `groups`: each group's conditions and its actions with their settings. Build the Canvas workflow from that with the `build-optimized-workflows` skill. A hidden value (a password, a key) is not given to you: the person types it in the app.
4. **Say what is different.** Name each thing you could not carry over or had to do in another way.
5. **Keep the new workflow off, and warn about two.** The Classic workflow is still there and still on. If both are on, the job runs twice. The person turns the Classic one off in the app first; you cannot. Then turning the new one on is a separate yes.
6. The person can also upgrade a Classic workflow to Canvas in the app. Say so: it is their choice.

## What to check in a copy

A copy is the same steps in a new place. These are the things that are not the same there:

- **Integrations.** `get_integrations` on the store that got the copy: every service an action uses must be on in that store.
- **Permissions.** `get_permissions`: an action or a field that needs a Shopify permission the store has not turned on is refused when it runs.
- **Things named by id.** A location, a customer segment, a product, a collection, a metafield definition or another workflow that a step names by its id is that store's own. In another store the id is of nothing, or of something else. Read the steps (`workflows_get_step`) and name each one for the person.
- **Notes.** `workflows_get` gives the copy's notes. They were written for the original: read them for how the workflow is meant to be used, and correct what is not true in the new store.
- **Variables.** `get_workflow_variables`: the copy has the original's variables. Values that are right for one store (an email address, a tag, a secret) may be wrong for the other.
- **Stored values.** A workflow that reads the Arigato Database or a global variable finds only what that store has saved (`get_storage`).
- **The schedule or bulk run.** Read `workflows_get_schedule` on the copy and set it there. Do not take it that the original's times and objects came with it.
- **The plan.** A feature the other store's plan does not have (`get_account_status`).
- **Two copies in one store both run.** If the original stays on, an event runs both: a tag added twice does no harm, an email sent twice does.

Then use the `review-workflow` skill on the copy for the rest.

## Care

- Never show or log the export's contents. Describe it ("the export of workflow 123"), do not paste it.
- Import makes workflows; the tools do not delete them. To undo, the person deletes the new workflows in the app. Count what you are about to import and say it first.
- Do not import the same file again because an answer was slow. Read `workflows_list` first to see whether the copies are there.
- "Back up my workflows" is an export the person keeps. Say that it holds secrets and where it is safe to keep. A store's workflows are also still in the store: say that a backup is for moving or restoring, not a need.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Say what was copied, to where, and the new workflow's name, link and id.
- Say that it is off, and list what must be checked or set before it is turned on, most important first.
- Say what you did not do: turn it on, set its schedule, connect an integration.
