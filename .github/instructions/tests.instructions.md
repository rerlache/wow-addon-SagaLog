---
applyTo: "tests/**,scripts/**,.github/workflows/**"
---

# Tests and CI

- Keep tests deterministic and compatible with supported Lua versions.
- Test data preservation, task behavior, settings, and optional sync when affected.
- Prefer targeted lint configuration over broad warning suppression.
- Keep packaging and release workflows intact; do not tag or release without a request.
- Report tests run and any unverified in-game behavior.
