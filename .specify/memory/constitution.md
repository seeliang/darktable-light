<!--
Sync Impact Report (temporary: remove before committing)
- Version: template -> 1.0.0 (first adoption) -> 1.1.0 (III now requires a plugin review of
  every feature; was "Plugins That Serve the UI Goal")
- Principles added: I. Lightroom Parity, II. Hide What Isn't Lightroom,
  III. Plugin First, IV. Plug and Play
- Sections added: Agreed Differences and Limits, Workflow and Checks, Governance
- Sections removed: none (the template's fifth principle slot isn't used)
- Deferred TODOs: none
-->

# darktable-light Constitution

## Core Principles

### I. Lightroom Parity

The goal of this project is to make darktable's interface as close to Lightroom Classic as
darktable allows, in both **what** is shown and **where** it is shown.

- Every UI spec MUST name the Lightroom panel, control or key it copies, and say where Lightroom
  puts it (view, side, order, group).
- The result MUST match Lightroom's content, position, order and name. Any difference MUST be
  written in the spec with its reason: a darktable limit, or a choice made by the project owner.
- When two solutions both work, the one closer to Lightroom MUST be chosen.
- A task that takes one step in Lightroom MUST NOT need extra steps or a change of view here,
  unless darktable makes that impossible.

Rationale: the project is for people who know Lightroom and should not have to learn a second
layout.

### II. Hide What Isn't Lightroom

darktable features with no Lightroom counterpart MUST NOT compete for attention.

- By default they MUST be hidden. If hiding is impossible, or would make a needed function
  unreachable, they MUST be folded and placed after the Lightroom ones.
- Every visible panel, module, button and tab MUST map to a Lightroom feature or have a written
  reason to stay.
- Hiding MUST be reversible, and MUST NOT delete a feature or change existing photo edits. The
  docs MUST say how to show a hidden item again.

Rationale: an interface with Lightroom's controls plus everything else is not close to Lightroom.

### III. Plugin First

Every feature MUST be reviewed for whether a plugin can achieve it, before anything is built.

- The review MUST check these in order and use the first one that works:
  1. a darktable setting, or a plugin that comes with darktable;
  2. an existing third-party plugin;
  3. our own Lua plugin;
  4. a Lua plugin that calls an external program.
- The spec or plan MUST record the result: **yes**, **partly** (what is missing) or **no** (why),
  and whether it was tested or only assumed.
- If no plugin can do it, the feature is listed as a known gap. darktable itself is not modified.
- A plugin MUST be used only if it supports Principle I or II. If it adds visible UI without a
  Lightroom counterpart, that UI MUST be hidden or folded.

Rationale: plugins can be installed and removed without touching darktable, so they are the way to
add features that stay publishable (Principle IV).

### IV. Plug and Play

Everything MUST be publishable, so that another person can install it and use it straight away.

- Installing MUST NOT require editing files, knowing the author's setup, or using WSL.
- Published code and default settings MUST NOT contain personal paths, user names, drive letters
  or settings for one specific GPU. Machine-specific settings MUST be found automatically or be a
  separate, optional part.
- Installing MUST back up the user's settings first, be safe to run twice, and have a documented
  way to undo it.
- Each feature MUST work with sensible defaults, and MUST fail with a clear message rather than
  silently.

Rationale: changes that only work on one computer can't be published.

## Agreed Differences and Limits

Choices by the project owner that override Principle I:

- The Develop view is called **Edit**.
- Deleted photos go to a **Deleted** group and can be removed for good after 30 days.

Known darktable 5.8 limits, which a spec may cite as a reason for a difference:

- In Edit, a Lua panel can only sit in the left column or at the top of the right column.
- Lua can't process pixels, create masks or add a right-click menu to thumbnails.
- darktable rewrites its settings when it exits, so settings are only changed while it is closed.

## Workflow and Checks

- Features go through Spec Kit: `/speckit-specify`, `/speckit-plan`, `/speckit-tasks`,
  `/speckit-implement`.
- Every plan's Constitution Check MUST answer:
  1. Which Lightroom feature is this, and are its content and position the same? (I)
  2. Does it leave anything visible that isn't in Lightroom? (II)
  3. Can a plugin achieve it: yes, partly or no? Which kind, and was that tested? (III)
  4. Would it work on another person's computer without changes? (IV)
- UI changes MUST be tested in a throwaway darktable with its own settings and copies of photos,
  with a screenshot of each view they affect. What could not be tested MUST be reported.

## Governance

This constitution comes before other project documents. If a spec, plan or doc conflicts with it,
that document changes, or this constitution is amended first.

- **Amendments** need the project owner's approval and are recorded by a new version and date.
- **Versions:** MAJOR when a principle is removed or redefined, MINOR when a principle or section
  is added or clearly expanded, PATCH for wording.
- **Compliance** is checked in every plan and again before a feature is called done. A violation
  MUST be fixed or listed with its reason in the plan's Complexity Tracking table.

**Version**: 1.1.0 | **Ratified**: 2026-12-31 | **Last Amended**: 2026-12-31
