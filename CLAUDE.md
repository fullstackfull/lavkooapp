## CURRENT OWNER INSTRUCTION — STANDING DEVELOPMENT DELEGATION (2026-11-12)

**Read first, before the older DISCOVERY ONLY text below:** https://github.com/fullstackfull/lavkoo/blob/main/docs/gcc/AUTONOMOUS_DEVELOPMENT_CHARTER.md

The owner has approved **continuous independent development** on isolated feature branches across all three LAVKOO repositories. This later written authorization overrides earlier Discovery-only / single-test-PR approval limits **for branch coding, isolated testing, CI repair, and reviewed immediate pushes/draft PRs**. Do **not** repeatedly ask the owner to approve routine coding decisions. Choose safe reversible technical solutions, implement real code in small increments, self-review, commit and push immediately, open draft PRs, then continue another independent task.

**Still forbidden without separate approval:** merging into main, production deploy/release, production DB access/migration/export/backup, real payments/shipping, credentials rotation, force-push or history rewrite, destructive financial/data changes, weakening security gates. G0 stays open and GCC implementation must not merge/release before its gates. For financial/security-sensitive work, development in a feature branch is permitted, but merging/release requires appropriate review. No seller app version change without verified release/minimum evidence. Preserve Saudi behavior and six-market approved design.

This instruction is **active now**. The historical restrictions and existing audit requirements below are preserved for record, but any conflicting blanket ban on isolated coding is superseded by this signed owner delegation.

---
# CLAUDE.md — Lavkoo GCC (Customer Flutter)

This is the **Customer Flutter** application. The product/repository was renamed; **do not automatically rename package IDs, bundle IDs, Firebase settings, imports or version numbers**. Existing code remains authoritative.

## Design

One look for the website, the panels and the two apps. Before drawing or changing anything a person sees, read:

- `docs/design-system.md` — the kit of this app: how a screen is composed, colours, letters, light, movement, touch, and when to take which part. Its code is in `lib/theme/experience/`, `lib/common/page/`, `lib/common/basewidget/`.
- `docs/design-references/README.md` — the owner's references, what this app took from each, and the terms of everything that is shipped with it.
- `docs/design-register/README.md` — every page, sheet and dialog with its design state. A new screen needs its row (`dart run tool/design_register.dart build`), and `composed` is written only when the screen has a composition of its own.

Take a part of the kit before drawing a new one; a new part is described in the kit's page in the same change.

## Shared GCC plan and multi-Claude handoffs

Canonical backend/planning repository: `fullstackfull/lavkoo`

Read in order at the beginning of every Claude session:

1. https://github.com/fullstackfull/lavkoo/blob/main/docs/gcc/README.md
2. https://github.com/fullstackfull/lavkoo/blob/main/docs/gcc/DECISIONS.md
3. https://github.com/fullstackfull/lavkoo/blob/main/docs/gcc/STATUS.md
4. https://github.com/fullstackfull/lavkoo/blob/main/docs/gcc/COLLABORATION.md
5. https://github.com/fullstackfull/lavkoo/blob/main/docs/gcc/DISCOVERY_PROMPT_01.md

## Session protocol

- GitHub is the shared source of truth across Claude accounts. Check newest handoffs and remote HEAD SHAs, never rely on chat memory.
- GCC phase is **DISCOVERY / static audit only**, with only Markdown audit/handoff writing allowed. No Flutter source edits, backend edits, server/DB changes, deployments, merges or builds until explicitly approved.
- Immediately commit and push each completed documentation checkpoint to GitHub, confirm remote commit SHA and provide link. Canonical multi-repo audit reports belong under `fullstackfull/lavkoo/docs/gcc/audits/`.
- Do not overwrite another agent's reports; write a timestamped handoff in canonical `docs/gcc/handoffs/`.
- Preserve cross-repo API contracts and existing login, payments, notifications, theme, vendor workflows and current app version gating.
- Coordinate approved implementation with backend/customer/seller repositories via workstream-specific branches and PRs. GitHub push is NOT production deployment.

**Do not modify this app's internals as part of GCC documentation setup.**
