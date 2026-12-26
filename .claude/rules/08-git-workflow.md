# 08 - Git Workflow Rules

- Always run `git status --short` before making edits to confirm existing user changes.
- Preserve all user edits and existing files; never revert unrelated work.
- **Strictly forbidden without explicit user instruction:**
  - `git reset --hard`
  - `git clean -fd`
  - `git push --force` / `--force-with-lease`
  - Rewriting published history
- **Never run `git commit` or `git push` without explicit user permission.**
- Never commit secrets or local build artifacts: `.env`, `.env.*`, `serviceAccount*.json`, `firebase-adminsdk*.json`, `*.jks`, `*.keystore`, `key.properties`, `local.properties`, `build/`, `.dart_tool/`.
- Before deleting any directory or file, verify it contains zero hidden files and zero active references across the repository, and document the reason in the Stage Report.
- List all created, modified, and removed files explicitly at the end of every stage report (noting that Git does not track removals of empty directories).
