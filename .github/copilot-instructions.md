# SagaLog: GitHub Copilot Instructions

## Project Purpose

SagaLog is a lightweight to-do list addon for World of Warcraft: Forever.

Keep the addon simple, reliable, performant and easy to use.

Do not introduce:
- Challenges or gamification
- Daily or weekly task systems
- Auto-buff functionality
- Unnecessary gameplay automation
- Mandatory companion addons or external services

## Development Priorities

Follow ROADMAP.md when planning improvements.

Current priorities:
1. Remove auto-buff functionality completely.
2. Rework the existing reminder functionality.

Do not implement roadmap features unless explicitly requested.

## Technical Guidelines

- Target WoW: Forever (Interface 16001).
- Use Lua 5.1-compatible syntax.
- Use supported modern WoW APIs.
- Respect combat lockdown and secret-value restrictions.
- Preserve existing architecture and module boundaries.
- Keep `.toc` paths and load order correct.
- Avoid unnecessary allocations and frequent UI updates.
- Use existing enUS/deDE localization.
- Avoid new dependencies and unnecessary abstractions.

## UI Guidelines

- Keep SagaLog focused on task management.
- Use XPGoldTracker's Settings UI as the visual reference.
- Open Settings in a standalone window by default.
- Keep access through Blizzard's Game Menu optional.
- Do not automatically open the Game Menu.
- Keep reminders unobtrusive and user-controlled.

## Data and Synchronization

- Preserve existing SavedVariables and migrations.
- Never discard user tasks or character data.
- Keep RHWoWSync integration optional.
- Preserve existing synchronization protocols.
- Use /sagalogsync for connection management.
- Never confuse Account ID and Connection ID.

## Code Changes

- Prefer small, focused changes.
- Remove obsolete code and references when retiring features.
- Do not refactor unrelated modules.
- Update tests and documentation when behavior changes.
- Run existing validation and regression tests.
- Report any unverified in-game behavior.

## Release Safety

- Preserve existing release workflows.
- Do not create tags or publish releases unless requested.
- Maintain backward compatibility whenever possible.
