# Arigato Automation plugins for AI apps

Plugins that connect an AI app to [Arigato Automation](https://apps.shopify.com/mr-arigato-task-automator), the workflow app for Shopify. With one installed, you can ask the AI app to work on your store's workflows with you: build one, find out why a run failed, write Twig, check the whole account, and more.

You need a Shopify store with Arigato Automation installed.

## What is here

| AI app | Plugin | Folder |
|---|---|---|
| Claude (the desktop app and Claude Code) | Arigato Automation | `claude/arigato` |
| ChatGPT and Codex (OpenAI) | Arigato Automation | `openai/arigato` |
| Grok Build and Grok (xAI) | Arigato Automation | `claude/arigato` (Grok Build reads the Claude plugin) |

A plugin has two parts:

- **The connection** to the Arigato Automation server, which gives the AI app its tools. There is no key to copy: you sign in with Shopify.
- **Thirteen skills.** A skill is a set of instructions that tells the AI app how to do a job with the tools, so you only ask in your own words.

| Skill | What it does |
|---|---|
| `build-optimized-workflows` | Make a workflow, or add steps to one, in a way that fits the workflows you have |
| `workflow-conflict-check` | Check a new or changed workflow against your other workflows |
| `workflow-loops` | Add a loop that runs steps for each item of a list |
| `workflow-custom-code` | Decide when a part needs custom code, and use it within its limits |
| `workflow-efficiency` | Make a workflow run only when it has work to do |
| `debug-workflow-run` | Find out why a run failed, was skipped, or did not start |
| `review-workflow` | Explain a workflow and check it before you turn it on |
| `write-twig` | Write and check Twig and Custom Action code |
| `schedules-and-bulk-runs` | Run a workflow on many objects: schedules, bulk runs, filters |
| `store-health-check` | Check the whole account: usage, failures, queues, integrations |
| `workflow-health-check` | Check every workflow together: conflicts, waste, copies, steps that can only fail |
| `copy-and-reuse-workflows` | Use the Library, and export and import to copy a workflow |
| `variables-and-storage` | Work with workflow variables, global variables and the Arigato Database |

## Install in Claude

### The Claude desktop app

1. Open **Plugins** in the sidebar.
2. Choose **Add**, then **Add marketplace**, and enter `Bonify/arigato-automation-plugins`.
3. Install **Arigato Automation** from the list.
4. On the plugin's page, under **Connectors**, choose **Connect** and sign in with Shopify.

### Claude Code (the command line)

```
claude plugin marketplace add Bonify/arigato-automation-plugins
claude plugin install arigato@arigato-automation
```

Then open your plugins in Claude Code, find **Arigato Automation** and authorize it. You sign in with Shopify.

## Install in ChatGPT and Codex

ChatGPT and Codex use one plugin system. The plugin is in `openai/arigato`, and the list they read is `.agents/plugins/marketplace.json`.

### Codex (the command line)

```
codex plugin marketplace add Bonify/arigato-automation-plugins
```

Then start `codex`, enter `/plugins`, choose the **Arigato Automation** marketplace and install **Arigato Automation**. Start a new session after the install. You sign in with Shopify when the plugin connects.

### The ChatGPT desktop app

A workspace admin imports this repository as a plugin marketplace from GitHub. After that, open the **Plugins** tab, find **Arigato Automation** and select the plus button to install it. Start a new chat after the install.

### Without the plugin

Add the server address as a custom MCP server: `https://apps.bonify.io/api/v2/mcp`. You get every tool. The skills are not installed, but the server gives their text to the AI app when it asks.

## Install in Grok

### Grok Build (the command line)

Grok Build reads the same plugin as Claude. No other file is necessary.

```
grok plugin marketplace add Bonify/arigato-automation-plugins
```

Then start `grok`, enter `/plugins`, open the **Marketplace** tab and install **Arigato Automation**. You sign in with Shopify when the plugin connects: enter `/mcps` and start the sign-in there if Grok does not ask.

### Grok (grok.com)

Grok on the web has no plugins. Add the server as a connector:

1. Go to [grok.com/connectors](https://grok.com/connectors).
2. Select **New Connector**, then **Custom**.
3. Enter the server address: `https://apps.bonify.io/api/v2/mcp`.
4. Sign in with Shopify.

You get every tool. The skills are not installed, but the server gives their text to Grok when it asks.

## Sign in, and what the AI app can do

The first time the AI app uses the server, a page opens in Arigato Automation in your Shopify admin. It names the store, and you choose what the AI app can do:

- **See your workflows.** Always included.
- **Change and run workflows.** You are asked each time before it runs a workflow, starts a bulk run, turns a schedule on, publishes changes, deletes a workflow or empties a queue.
- **Read store data.** Products, collections, store settings and stored values. Never customers or orders.

A connection works for one store: the store you are in when you sign in. To disconnect, open Arigato Automation and go to My Account, Connected apps.

## Updates

In the Claude desktop app, open the marketplace and choose **Check for updates**, or turn on **Sync automatically**. In Claude Code, run `claude plugin marketplace update arigato-automation`.

## Another AI app

An AI app that has no plugin here can still connect: add the server address `https://apps.bonify.io/api/v2/mcp` as a connector (an "MCP server") and sign in with Shopify. You get the same tools, without the skills.

## Help

- The AI Agents page in Arigato Automation lists every tool.
- Documentation: https://arigato.docs.bonify.io
- Support: support@bonify.io
