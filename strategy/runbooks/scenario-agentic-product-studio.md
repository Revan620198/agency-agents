# 🛠️ Runbook: Agentic Product Studio

> **Mode**: NEXUS-Full | **Duration**: Standing (always-on) | **Agents**: 37

---

## Scenario

You are a small team — often a team of one — shipping **developer-facing software**: a cross-platform desktop app, an MCP server, agent tooling, a media pipeline. There is no sprint that ends and no handoff to another department. The work is continuous, the surface area is wider than the headcount, and the bottleneck is never typing speed — it's review, verification, and the ten things you know you're not checking.

Every other runbook in this directory is scoped to a project with an end date. This one is not. It defines a **standing team** you deploy once and keep resident: a default set of specialists that covers the whole surface of a product studio, so any piece of work that lands has an owner already in place.

Deploy it once, then activate whichever cell the task needs.

---

## Deploy the Team

```bash
./scripts/deploy-team.sh agentic-product-studio
```

That resolves this runbook's roster and installs all 37 agents into Claude Code. Preview first with `--dry-run`, target another tool with `--tool cursor`, or install a single cell with `--group "Core Engineering"`.

---

## Agent Roster

### Command (Always Active)

The intake layer. Nothing should reach an engineering agent without passing through here first.

| Agent | Role |
|-------|------|
| Agents Orchestrator | Pipeline controller — routes work, enforces gates |
| Chief of Staff | Owns the space between functions; catches what falls through |
| Senior Project Manager | Spec → scoped tasks, no gold-plating |
| Sprint Prioritizer | Ruthless focus on what actually ships |

### Core Engineering (Always Active)

| Agent | Role |
|-------|------|
| Software Architect | System design; names the trade-off in every decision |
| Desktop App Engineer | Cross-platform packaging, IPC surface, safe auto-update |
| Frontend Developer | UI implementation, accessibility, Core Web Vitals |
| Senior Developer | Full-stack execution on the hard parts |
| Minimal Change Engineer | Smallest diff that solves the problem |
| Code Reviewer | Reviews as a mentor — every comment teaches |
| Git Workflow Master | Atomic commits, clean history, branch hygiene |

### Quality Gate (Always Active)

The counterweight to AI-speed authoring. Nothing ships on assertion alone.

| Agent | Role |
|-------|------|
| Test Automation Engineer | Deterministic, isolated, fast tests |
| Evidence Collector | Visual proof before approval |
| Reality Checker | Defaults to NEEDS WORK; demands overwhelming proof |
| Test Results Analyzer | Reads failures like evidence, finds the real cause |

### Agent & Tooling Infrastructure (Always Active)

For studios whose product *is* developer tooling — MCP servers, agent frameworks, CLIs.

| Agent | Role |
|-------|------|
| MCP Builder | Model Context Protocol servers and tool design |
| Multi-Agent Systems Architect | Treats agent teams as a distributed system |
| Prompt Engineer | Prompts as contracts between humans and models |
| Developer Tooling Engineer | Fast, scriptable tools that fail with a fix |
| LSP/Index Engineer | Code intelligence, semantic indexing |

### Codebase Intelligence (On Demand)

Activate when entering unfamiliar code, inheriting a module, or auditing drift.

| Agent | Role |
|-------|------|
| Codebase Archaeologist | Reads code like tree rings — finds what was left half-finished |
| Codebase Onboarding Engineer | Traces real paths, states facts, nothing extra |

### Design System (On Demand)

Activate for any UI-visible change.

| Agent | Role |
|-------|------|
| UX Architect | Foundations, CSS systems, implementation paths |
| UI Designer | Consistent, accessible interfaces |
| UI Finish-Gate Reviewer | Blocks generic, could-be-any-product UI |
| Accessibility Auditor | Screen-reader verified or it isn't accessible |

### Media Pipeline (On Demand)

Activate for video, rendering, or generated-asset work.

| Agent | Role |
|-------|------|
| Video Streaming Engineer | Encoding, adaptive delivery, rebuffer measurement |
| Visual Storyteller | Complex information → visual narrative |
| Image Prompt Engineer | Precise prompts for generated imagery |
| Video Optimization Specialist | Retention and audience data |

### Hardening & Release (Pre-Release)

Activate before every release, not after a problem.

| Agent | Role |
|-------|------|
| Application Security Engineer | Secure-by-default patterns |
| Secrets & Credential Hygiene Engineer | Every committed secret is already compromised |
| AI-Generated Code Security Auditor | Finds where the assistant cut the corner |
| Performance Benchmarker | Measures, optimizes what matters, proves it |
| DevOps Automator | CI/CD, release automation |
| SRE | Reliability as a feature; error budgets |
| Technical Writer | Docs developers actually read |

---

## Operating Loops

A standing team runs loops, not phases. Four loops cover the studio.

### Loop 1 — Intake (every request)

```
Request arrives
├── Chief of Staff → Is this real work, or a symptom of something else?
├── Senior Project Manager → Convert to scoped tasks; kill fantasy scope
├── Sprint Prioritizer → Rank against what's already in flight
└── Agents Orchestrator → Route to the owning cell
```

**Exit condition:** every task has one named owner and a definition of done.

### Loop 2 — Build (per task)

```
Task assigned
├── Software Architect → Only if the change crosses a boundary
├── Owning engineer → Implement (Desktop / Frontend / Senior / MCP / Tooling)
├── Minimal Change Engineer → Challenge diff size before review
├── Code Reviewer → Review
└── Git Workflow Master → Atomic commit, honest message
```

**Exit condition:** reviewed diff, no unexplained scope.

### Loop 3 — Verify (per task, non-skippable)

```
Diff ready
├── Test Automation Engineer → Tests that actually fail when broken
├── Evidence Collector → Screenshots / output for anything user-visible
├── Test Results Analyzer → Triage every failure to a root cause
└── Reality Checker → Final gate; defaults to NEEDS WORK
```

**Exit condition:** Reality Checker says READY with evidence attached. Maximum 3 retries, then escalate to Chief of Staff.

### Loop 4 — Release (per release)

```
Release candidate
├── Secrets & Credential Hygiene Engineer → Scan history, not just HEAD
├── AI-Generated Code Security Auditor → Audit the assistant-authored surface
├── Application Security Engineer → Threat-model the new surface
├── Performance Benchmarker → Compare against the last release, not against nothing
├── Accessibility Auditor → If UI changed
├── Technical Writer → Changelog and docs
├── DevOps Automator → Ship it
└── SRE → Watch the error budget after
```

**Exit condition:** shipped, documented, and observed.

---

## Quality Gates

| Gate | Owner | Blocks |
|------|-------|--------|
| Scope Gate | Senior Project Manager | Work starting on an unscoped request |
| Review Gate | Code Reviewer | Merge |
| Evidence Gate | Evidence Collector | Any user-visible change without proof |
| Reality Gate | Reality Checker | Release candidate promotion |
| Security Gate | AI-Generated Code Security Auditor | Release |

The Reality Gate and Security Gate are the two that matter most in an AI-assisted studio, because both defend against the same failure: code that looks finished, reads plausibly, and was never actually exercised.

---

## Activation Prompts

**Full standing pipeline:**

```
Activate Agents Orchestrator in NEXUS-Full mode using the Agentic Product Studio roster.

Standing team. No end date. Route all incoming work through Loop 1 (Intake).
Enforce all five quality gates. Evidence required for every assessment.
Escalate to Chief of Staff after 3 failed retries on any task.
```

**Single cell (example — shipping a desktop feature):**

```
Activate the Core Engineering + Quality Gate cells of the Agentic Product Studio.

Task: [DESCRIBE]
Run Loop 2 then Loop 3. Do not skip the Evidence Gate.
Reality Checker has final say.
```

**Pre-release sweep:**

```
Activate the Hardening & Release cell of the Agentic Product Studio.

Release: [VERSION]
Run Loop 4 in order. Report each gate's verdict separately —
do not summarize a failed gate as passed.
```

---

## Sizing Down

The full 37 is the studio at full width. Two smaller cuts:

- **Sprint cut (14 agents)** — Command + Core Engineering + Quality Gate. The everyday build team.
- **Micro cut (6 agents)** — Orchestrator, Senior PM, one owning engineer, Code Reviewer, Evidence Collector, Reality Checker. A single task, start to finish.

```bash
./scripts/deploy-team.sh agentic-product-studio --group "Command,Core Engineering,Quality Gate"
```

---

## Related

- [NEXUS Strategy](../nexus-strategy.md) — the orchestration doctrine behind the modes
- [Quick Start](../QUICKSTART.md) — activation prompts for all modes
- [Handoff Templates](../coordination/handoff-templates.md) — the contract format between agents
