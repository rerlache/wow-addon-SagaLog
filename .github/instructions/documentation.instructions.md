---
applyTo: "README.md,.github/README.md,.pkgmeta,.github/workflows/**,scripts/**,*.toc"
---
# Documentation and distribution rules

- Keep two distinct documentation levels:
  1. **Root `README.md`** is a short, player-facing guide and **must be included in the distributed addon ZIP**, alongside the `.toc` and Lua files. Keep it concise and accurate.
  2. **`.github/README.md`** is the detailed project/GitHub README. Put technical details, architecture, development notes, extended examples and troubleshooting there. It is **not** shipped with the addon.
- The packaged root README should cover: what the addon does, quick installation, getting started, important slash commands, optional web sync setup, and brief troubleshooting/support links. Do not include long implementation details.
- Preserve the principle that SagaLog is a simple to-do list, without challenges or auto-buff features. Do not claim unsupported functionality.
- When updating features or commands, update both README levels where relevant; avoid duplicating the entire detailed README in the ZIP.
- Inspect existing release workflows, `.pkgmeta`, packaging scripts and ignore/exclude rules. Ensure root `README.md` is actually included in the final addon ZIP, while `.github/` and developer-only files remain excluded. Do not assume the current packaging already does this.
- Preserve the expected addon ZIP folder structure and existing release automation. No new dependencies.
- Do not create PRs, branches or releases. The developer performs tests manually; provide a concise manual ZIP-content checklist instead of running test suites.
- This instruction is a documentation policy, **not authorization to rewrite README files or modify packaging in unrelated tasks**.
