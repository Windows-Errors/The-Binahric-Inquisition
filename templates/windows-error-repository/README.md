# Windows Error Repository Template

Replace the placeholders with one exact Windows error code and symbolic identifier. The error identity is the repository subject; affected packages, applications, builds, and user incidents belong in case studies.

## Required documentation

| Document | Requirement |
|---|---|
| `error.yaml` | Exact code, symbol, scope, framework version, and evidence contract |
| `docs/00-semantics.md` | Exact semantics and boundaries; no overclaiming |
| `docs/10-root-cause-classifications.md` | Evidence-backed mechanisms and unknowns |
| `docs/20-evidence-collection.md` | Read-only collection and provenance requirements |
| `docs/30-decision-tree.md` | Phase-aware diagnostic branches and stop rules |
| `docs/40-recovery-procedures.md` | Applicability, authorization, commands, rollback, and limits |
| `docs/50-failed-approaches.md` | Unsuccessful attempts and why they should not be repeated unchanged |
| `docs/60-independent-verification.md` | Post-action and post-reboot verification gates |
| `docs/70-primary-references.md` | Microsoft/vendor/standards references |
| `docs/80-ai-investigation-instructions.md` | AI-readable evidence contract and handoff format |
| `cases/` | Flexible incident-specific evidence and package/application details |
| `evidence/` | Manifest, hashes, redaction policy, and source links |

Evidence organization is intentionally flexible. Use folders that match the error's actual evidence shape; do not force every error into a Windows Update layout.

