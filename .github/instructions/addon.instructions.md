---
applyTo: "**/*.lua,**/*.toc"
---

# Addon conventions

- Target WoW: Forever (Interface 16001), Lua 5.1.
- Respect combat lockdown and protected APIs.
- Preserve existing Core/Modules/UI/Locales architecture and `.toc` load order.
- Keep SagaLog a to-do list, not a challenge or buff addon.
- Preserve SavedVariables and task history; localize user-facing text in enUS/deDE.
- Avoid unnecessary globals, heavy event handlers, and unrelated refactors.
