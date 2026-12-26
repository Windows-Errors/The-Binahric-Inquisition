# Contributing

Contributions must improve reproducibility, evidence quality, or coverage of a specific failure mechanism.

## Required for methodology changes

1. State the exact error code and symbolic identifier affected.
2. Identify whether each statement is observed, documented, reported, inferred, or unresolved.
3. Include the evidence path, timestamp, package identity, source identity, and hash where applicable.
4. Document unsuccessful approaches and why they were stopped.
5. Define independent verification after the proposed recovery.
6. Add or update a deterministic fixture or regression test.
7. Keep raw evidence out of the plugin package and redact credentials, signed URLs, and private identifiers.

## Pull request gates

- `render-platform-packages.ps1` produces no unexpected diff.
- `validate-all.ps1` passes.
- `run-functional-tests.ps1` passes.
- `scan-credentials.ps1` reports no unapproved credential finding.
- Marketplace paths resolve inside the repository.
- No existing error repository is rewritten as part of a plugin change.

