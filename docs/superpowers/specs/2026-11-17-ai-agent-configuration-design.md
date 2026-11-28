# AI Agent Configuration Guidance Design

## Intent

Help a user who has downloaded the module ask a local coding agent to create a safe, valid Terraform root configuration without making agent-specific files the module's public API.

## Design

- Keep `AGENTS.md` concise and route configuration-generation work to one canonical guide.
- Keep `CLAUDE.md` as a Claude Code adapter that imports `AGENTS.md` rather than duplicating instructions.
- Put the complete, vendor-neutral workflow in `docs/ai-agent-configuration.md`.
- Provide `examples/agent-starter` as a conventional, validated Terraform root that agents can copy and customize.
- Retain README, typed variables, generated module documentation, and tested examples as the authoritative Terraform interface.

## Safety

The workflow must keep AWS credentials, registration codes, passwords, state, and saved plans out of Git; require account and region verification; review replacement and network exposure; and require explicit approval before apply or destroy.

## Distribution Constraint

Instruction discovery is tool-specific. A module cached below `.terraform/modules` is not necessarily in the agent's active instruction hierarchy, so the README must provide an explicit prompt that names the canonical guide.
