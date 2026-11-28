# AI Agent Configuration Guidance Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Package reliable, cross-agent instructions and a validated starter root for generating Terraform AWS Zoom Node configurations.

**Architecture:** Root agent files are thin adapters. A single vendor-neutral guide owns the workflow, and a normal Terraform example provides the executable starting point. A repository check protects the packaging contract while the existing release gate validates the example.

**Tech Stack:** Markdown, Bash, Terraform 1.7+, AWS provider 6.x

**Spec:** `docs/superpowers/specs/2026-11-17-ai-agent-configuration-design.md`

## Global Constraints

- Keep agent-specific adapters short and free of duplicated module reference material.
- Keep secrets and local Terraform artifacts out of Git.
- Require explicit approval before infrastructure apply or destroy.
- Preserve the standard Terraform module and example structure.

## Review Focus

- Agents invoked from a consumer root must receive an explicit path to the cached or cloned guide.
- Existing-VPC and new-VPC branches must both have clear requirement questions.
- Generated configuration must never write registration codes or credentials into tracked files.
- The starter must validate without live AWS credentials.
- Instructions must distinguish plan review from apply authorization.

---

### Task 1: Agent Guidance Packaging Contract

**Files:**
- Create: `scripts/check-agent-guidance.sh`
- Modify: `scripts/check-repository.sh`

**Interfaces:**
- Produces: a zero-exit contract requiring adapters, guide, starter files, and safety language.

- [ ] Write the contract before creating its required files.
- [ ] Run it and verify it fails on missing `AGENTS.md`.
- [ ] Add it to the repository release gate.

### Task 2: Canonical Guidance and Adapters

**Files:**
- Create: `AGENTS.md`
- Create: `CLAUDE.md`
- Create: `docs/ai-agent-configuration.md`

**Interfaces:**
- Consumes: the required paths and phrases from Task 1.
- Produces: a vendor-neutral configuration workflow reached through tool-specific adapters.

- [ ] Add the concise Codex-compatible adapter.
- [ ] Add the Claude Code import adapter.
- [ ] Document requirement gathering, generation, validation, review, secret handling, and approval gates.
- [ ] Run the packaging contract and verify the adapter portion passes.

### Task 3: Validated Agent Starter and User Entry Points

**Files:**
- Create: `examples/agent-starter/*`
- Modify: `README.md`
- Modify: `docs/README.md`

**Interfaces:**
- Consumes: the canonical workflow from Task 2.
- Produces: a conventional Terraform root with variable-driven network, image, CIDR, and workload configuration.

- [ ] Add the starter root and ignored variable template.
- [ ] Add explicit prompts for cloned and `.terraform/modules` use.
- [ ] Run the packaging contract, `terraform validate` for the starter, and the full repository gate.
