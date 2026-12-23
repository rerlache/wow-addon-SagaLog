---
applyTo: "**/*Sync*.lua"
---

# Sync and data safety

- RHWoWSync is optional; SagaLog works without it.
- Preserve existing sync protocol and SavedVariables schema.
- Keep Account ID distinct from Connection ID.
- Use `/sagalogsync` and avoid shared slash-command registrations.
- Reuse connection logic between Settings and slash commands.
- Never erase tasks or history on disconnect/reset.
- Add regression tests when changing sync behavior.
