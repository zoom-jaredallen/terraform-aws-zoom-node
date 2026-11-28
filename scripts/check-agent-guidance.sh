#!/usr/bin/env bash
set -euo pipefail

repo_root="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
cd "$repo_root"

required_files=(
  AGENTS.md
  CLAUDE.md
  docs/ai-agent-configuration.md
  examples/agent-starter/README.md
  examples/agent-starter/main.tf
  examples/agent-starter/outputs.tf
  examples/agent-starter/providers.tf
  examples/agent-starter/terraform.tfvars.example
  examples/agent-starter/variables.tf
  examples/agent-starter/versions.tf
)

for required_file in "${required_files[@]}"; do
  test -f "$required_file" || {
    echo "Missing AI agent guidance artifact: $required_file" >&2
    exit 1
  }
done

rg -F -q '@AGENTS.md' CLAUDE.md || {
  echo "CLAUDE.md must import the canonical AGENTS.md adapter." >&2
  exit 1
}

rg -F -q 'docs/ai-agent-configuration.md' AGENTS.md || {
  echo "AGENTS.md must route configuration generation to the canonical guide." >&2
  exit 1
}

for required_text in \
  '.terraform/modules' \
  'terraform fmt' \
  'terraform init' \
  'terraform validate' \
  'terraform plan' \
  'registration code' \
  'explicit approval'; do
  rg -F -qi "$required_text" docs/ai-agent-configuration.md || {
    echo "AI agent guide is missing required guidance: $required_text" >&2
    exit 1
  }
done

rg -F -q 'examples/agent-starter' README.md || {
  echo "README.md must link to the agent starter example." >&2
  exit 1
}

rg -F -q 'docs/ai-agent-configuration.md' README.md || {
  echo "README.md must link to the AI agent configuration guide." >&2
  exit 1
}

echo "AI agent guidance contract passed."
