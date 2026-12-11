---
name: write-twig
description: Write, fix or explain Twig code for Arigato Automation, the Shopify workflow app - tokens, filters, conditions in templates, email and message bodies, HTTP request bodies, and Custom Action code that uses RUN_ACTION or QUEUE_ACTION. Use when someone asks for Arigato template code, pastes Twig or Liquid that does not work, asks how to get a value out of an order, customer or product, or asks what a filter or function does.
---

# Write and check Twig for Arigato

Arigato uses Twig, not Liquid, and it adds its own filters, functions and tokens. Code that looks right can still fail there. Look names up and check the code with the app's own engine before you give it to anyone. All tools below are on the `arigato` MCP server.

**Before you write a Custom Condition or a Custom Action for a workflow, check that a plain step cannot do it.** `get_condition_docs` gives an object's fields and their operators, and `get_action_docs` gives the built-in actions. A merchant can read and change a plain step in the editor; most cannot read Twig. Code is the right tool for real logic (a calculation, a decision with many inputs, a lookup); it is the wrong one for a plain check or a plain change that a step states in words. Say why each code step is code. Twig in an action's own setting (an email body, a tag, a value) is normal and needs no such check.

## Steps

1. **Know where the code goes.** Ask, or read it: which workflow, which step, and which object the workflow runs on (order, customer, product and so on). When the code is in an existing step, call `workflows_get` to find the step's number, then `workflows_get_step` to read what is saved there.

2. **Look up the tokens.** Call `get_tokens` with the `object_type`. Use `search` to find a field and `path` to go into a nested object. Write each token exactly as the tool gives it. With no object type, the tool lists the objects.

3. **Look up filters, functions and tags.**
   - Arigato's own: `get_twig_reference`. With no name it lists everything documented; with a `name` it gives the arguments and real examples.
   - Twig itself: `get_twig_language`.
   - Never use a filter or function that neither tool lists. Liquid filters such as `money`, `date: "%Y"` or `append` are not Twig: find the Twig way.

4. **For Custom Action code**, find the action with `get_action_docs` (use `search`, or `object_type` to list the actions for an object), then call `get_custom_action_spec` with the `action_id`. It gives the arguments that `RUN_ACTION` and `QUEUE_ACTION` must pass, which are required, and worked examples. Copy the argument names exactly.

5. **Check every block.** Call `check_twig` with the `code` before you show it. It compiles the code with the app's engine, names unknown filters, functions and tags with the line, spots Liquid written by mistake, and checks that each `RUN_ACTION` and `QUEUE_ACTION` names a real action. Fix what it reports and check again until it passes.

6. **Say what was not checked.** `check_twig` proves the code compiles, not that it gives the right value on real data. Tell the person to test the step in the app's editor.

## How to answer

- **Give the link when it helps.** Each tool answer about a workflow has `workflow.editor_url`, which opens the workflow in the editor in the Shopify admin. When you report that you made or changed a workflow, or when the person will want to open one next (to check it, test it or turn it on), give the link, with the workflow's name as its text, without being asked. Once for each workflow in an answer is enough: not on every mention, and not in a short answer to a question along the way.
- Give the complete code block, ready to paste, and say which field of which step it goes in.
- Say in one or two sentences what the code does. Explain a filter only when it is not obvious.
- Say that `check_twig` passed. If you could not check it, say that instead.
- When you fix someone's code, show what was wrong: the line, the name, and the correct form.
- If a value the person wants is not in `get_tokens`, say so. Do not make up a token.
