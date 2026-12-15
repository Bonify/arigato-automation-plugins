#!/bin/sh
# Makes the plugins of the "testing" branch: one for each environment, the
# same as claude/arigato but with that environment's server address. It makes
# the same set for ChatGPT and Codex (OpenAI), from openai/arigato, in
# testing-openai/, with its own list in .agents/plugins/marketplace.json.
# Run it on the testing branch after a change to claude/arigato, or to the
# list below. Never run it on main: main holds the production plugin only.
set -e
cd "$(dirname "$0")"

# name|label|server address
ENVIRONMENTS="
aa-p1|aa-p1|https://aa-p1.projects.bonify.io/api/v2/mcp
aa-p2|aa-p2|https://aa-p2.projects.bonify.io/api/v2/mcp
aa-p3|aa-p3|https://aa-p3.projects.bonify.io/api/v2/mcp
aa-p4|aa-p4|https://aa-p4.projects.bonify.io/api/v2/mcp
aa-p5|aa-p5|https://aa-p5.projects.bonify.io/api/v2/mcp
aa-p6|aa-p6|https://aa-p6.projects.bonify.io/api/v2/mcp
bryan-local|Bryan local|https://bryan-bonify.ngrok.io/api/v2/mcp
dan-local|Dan local|https://djp.ngrok.io/api/v2/mcp
"

# The same version as the production plugin: a tester gets a change only when
# the version changes.
VERSION=$(sed -n 's/.*"version": "\(.*\)".*/\1/p' claude/arigato/.claude-plugin/plugin.json)

rm -rf testing testing-openai
ENTRIES=""
OPENAI_ENTRIES=""
for line in $(printf '%s' "$ENVIRONMENTS" | tr ' ' '_'); do
  name=$(printf '%s' "$line" | cut -d'|' -f1)
  label=$(printf '%s' "$line" | cut -d'|' -f2 | tr '_' ' ')
  url=$(printf '%s' "$line" | cut -d'|' -f3)
  dir="testing/arigato-$name"
  mkdir -p "$dir/.claude-plugin"
  cp -R claude/arigato/skills "$dir/skills"
  cp claude/arigato/logo.png "$dir/logo.png"
  cat > "$dir/.mcp.json" <<JSON
{
  "mcpServers": {
    "Arigato Automation": {
      "type": "http",
      "url": "$url"
    }
  }
}
JSON
  cat > "$dir/.claude-plugin/plugin.json" <<JSON
{
  "name": "arigato-$name",
  "displayName": "Arigato Automation ($label)",
  "version": "$VERSION",
  "description": "TESTING ONLY. The Arigato Automation plugin, connected to the $label environment.",
  "author": {
    "name": "Bonify",
    "email": "support@bonify.io",
    "url": "https://www.bonify.io"
  },
  "homepage": "https://arigato.docs.bonify.io",
  "repository": "https://github.com/Bonify/arigato-automation-plugins",
  "icon": "./logo.png"
}
JSON
  # The same plugin for ChatGPT and Codex. The sign-in addresses are on the
  # same host as the server.
  base=${url%/api/v2/mcp}
  odir="testing-openai/arigato-$name"
  mkdir -p "$odir"
  cp -R openai/arigato/skills "$odir/skills"
  cp -R openai/arigato/assets "$odir/assets"
  cat > "$odir/mcp.json" <<JSON
{
  "\$schema": "https://agent-plugins.org/schemas/1.0.0/mcp.schema.json",
  "mcpServers": {
    "arigato": {
      "type": "streamable-http",
      "url": "$url",
      "extensions": {
        "com.openai": {
          "auth": {
            "type": "oauth",
            "authorizationUrl": "$base/oauth/triggers/authorize",
            "tokenUrl": "$base/oauth/triggers/token",
            "client": {
              "mode": "cimd"
            }
          }
        }
      }
    }
  }
}
JSON
  cat > "$odir/plugin.json" <<JSON
{
  "\$schema": "https://agent-plugins.org/schemas/1.0.0/plugin.schema.json",
  "name": "arigato-$name",
  "version": "$VERSION",
  "description": "TESTING ONLY. The Arigato Automation plugin, connected to the $label environment.",
  "author": {
    "name": "Bonify",
    "email": "support@bonify.io",
    "url": "https://www.bonify.io"
  },
  "homepage": "https://arigato.docs.bonify.io",
  "repository": "https://github.com/Bonify/arigato-automation-plugins",
  "extensions": {
    "com.openai": {
      "interface": {
        "displayName": "Arigato ($label)",
        "shortDescription": "TESTING: $label",
        "longDescription": "TESTING ONLY. The Arigato Automation plugin, connected to the $label environment.",
        "developerName": "Bonify",
        "category": "Productivity",
        "capabilities": ["Read", "Write"],
        "websiteURL": "https://arigato.docs.bonify.io",
        "composerIcon": "./assets/logo.png",
        "logo": "./assets/logo.png"
      }
    }
  }
}
JSON
  OPENAI_ENTRIES="$OPENAI_ENTRIES,
    {
      \"name\": \"arigato-$name\",
      \"source\": { \"source\": \"local\", \"path\": \"./testing-openai/arigato-$name\" },
      \"policy\": { \"installation\": \"AVAILABLE\", \"authentication\": \"ON_INSTALL\" },
      \"category\": \"Productivity\"
    }"
  ENTRIES="$ENTRIES,
    {
      \"name\": \"arigato-$name\",
      \"displayName\": \"Arigato Automation ($label)\",
      \"source\": \"./testing/arigato-$name\",
      \"description\": \"TESTING ONLY. The Arigato Automation plugin, connected to the $label environment.\",
      \"author\": { \"name\": \"Bonify\", \"email\": \"support@bonify.io\", \"url\": \"https://www.bonify.io\" },
      \"homepage\": \"https://arigato.docs.bonify.io\"
    }"
done

cat > .claude-plugin/marketplace.json <<JSON
{
  "name": "arigato-automation",
  "owner": {
    "name": "Bonify",
    "email": "support@bonify.io",
    "url": "https://www.bonify.io"
  },
  "metadata": {
    "description": "TESTING. The Arigato Automation plugin for each test environment, and the production one."
  },
  "plugins": [
    {
      "name": "arigato",
      "displayName": "Arigato Automation (production)",
      "source": "./claude/arigato",
      "description": "The plugin merchants get. Its server address is production.",
      "author": { "name": "Bonify", "email": "support@bonify.io", "url": "https://www.bonify.io" },
      "homepage": "https://arigato.docs.bonify.io"
    }$ENTRIES
  ]
}
JSON
mkdir -p .agents/plugins
cat > .agents/plugins/marketplace.json <<JSON
{
  "name": "arigato-automation",
  "interface": {
    "displayName": "Arigato Automation (testing)"
  },
  "plugins": [
    {
      "name": "arigato",
      "source": { "source": "local", "path": "./openai/arigato" },
      "policy": { "installation": "AVAILABLE", "authentication": "ON_INSTALL" },
      "category": "Productivity"
    }$OPENAI_ENTRIES
  ]
}
JSON
echo "Made: $(ls testing | tr '\n' ' ')"
echo "Made for ChatGPT and Codex: $(ls testing-openai | tr '\n' ' ')"
