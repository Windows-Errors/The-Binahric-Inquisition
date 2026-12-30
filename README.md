# The-Binahric-Inquisition

![The Binahric Inquisition — Windows Errors](header.jpg)

Within the sacred archives of the Windows-Errors order, every corruption is catalogued and every failure becomes forbidden knowledge. The Binahric Inquisition transforms these chronicles into specialized AI agents, plugins, and protocols for confronting machine corruption.

Central distribution and methodology repository for the Windows-Errors organization.
The repository is named **The-Binahric-Inquisition**; individual plugins retain their own identities.

This repository is the source of truth for the reusable Windows error investigation framework. It produces native Codex and Claude Code packages, routes investigations by exact Windows error identity, and supplies a standardized template for individual error repositories.

## Principles

- The exact error code and symbolic identifier are the primary subject.
- Packages, applications, builds, and incidents are evidence-backed case studies.
- Agents must separate confirmed facts, documented behavior, hypotheses, and unresolved questions.
- Failed approaches are recorded with their evidence and stop conditions.
- Recovery is not complete until it is independently verified after the relevant transition or reboot.
- Raw evidence remains in its owning error repository or evidence store; plugin distributions stay lightweight.
- Protected-store writes, package removal, cache deletion, Setup recovery, and restart require explicit authorization.

## Repository layout

```text
source/       canonical methodology, routing, schemas, and references
plugins/      generated Codex/Claude-compatible plugin package
templates/    reusable Windows error repository template
scripts/      renderers, validators, credential scanner, and test runner
tests/        deterministic investigation fixtures
```

## CBS source-resolution module

The error-first framework includes a composable [multi-version source resolver](source/references/cbs-source-resolution/README.md) for checkpoint manifests, optional-feature dependencies, payloads and reverse deltas. It compares each requested identity against independently versioned candidates and preserves a separate verification boundary. Synthetic regression cases exercise the logic without modifying Windows.

## Build and validate

From PowerShell:

```powershell
pwsh ./scripts/render-platform-packages.ps1
pwsh ./scripts/validate-all.ps1
pwsh ./scripts/run-functional-tests.ps1
pwsh ./scripts/scan-credentials.ps1 -RepositoryRoot (Get-Location)
```

The credential scanner is designed to report paths, locations, and counts without printing secret values. It checks working files, Git history, Git LFS metadata when available, archives, environment-dump files, and raw logs.

## Scope boundary

This repository does not migrate, rewrite, delete, or reorganize existing error repositories. Migration requires a separate approved change after the generated packages and template pass validation.

