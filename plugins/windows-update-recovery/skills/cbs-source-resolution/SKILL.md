---
name: cbs-source-resolution
description: Compare multiple CBS identity versions, artifact types, and nested source candidates without assuming the host or target build is the requested version.
metadata:
  generated-from: methodology/cbs-source-resolution.md
  framework-version: 0.2.0
---

# CBS source resolution

Use after exact error routing. This is an error-first extension, not a package-specific repair procedure.

## Build a multi-version inventory

- Keep each failed servicing transaction separate. Record installed OS build, servicing-tool/stack version, intended target build/KB, checkpoint state, edition, architecture and language with provenance when known.
- For every individually requested manifest, catalog, payload or differential member, preserve the full CBS package/component identity and its own version, architecture, public-key token and language. A component directory suffix is significant when present. Do not substitute the installed OS build for the requested version.
- Maintain an inventory of individual candidates, including their own source build, exact identity, artifact type, member path and outer-to-inner container chain. The same transaction may need multiple versions and containers simultaneously.
- Keep unresolved or incomplete identities in the evidence ledger; do not fill blanks with guessed values. Record a neutral identity only when the evidence establishes it.

## Select diagnostic profiles

Use the installed plugin reference at `references/cbs-source-resolution/README.md`. Normalize evidence into its JSON contract and, where Python 3 is available, run the read-only `match_sources.py` comparator there. Otherwise apply the same matching contract manually and mark the comparator not run.

The profiles in `profiles.json` are independent, composable diagnostic prompts. Multiple profiles may apply to one transaction. Select on evidence, not an application name, KB number, or host build. A listed member, metadata reference, extracted candidate and verified repair source are distinct states. Inspect all rejected identity dimensions; never let a newer version automatically win. If extracted candidates disagree in recorded digest, stop and investigate.

## Verification boundary

The comparator does not collect logs, extract files, verify signatures, establish package applicability, execute repair commands, or determine machine health. Follow nested-source-forensics and recovery-verification before any intervention. Explicitly separate optional dependency removal from repair of the missing artifact; distinguish update acceptance, reboot commit and post-reboot component-store health. Keep adjacent HRESULTs distinct even in the same incident.

