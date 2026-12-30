---
name: windows-error-triage
description: Route and diagnose an exact Windows error identity from evidence before proposing recovery.
metadata:
  generated-from: methodology/windows-error-triage.md
  framework-version: 0.2.0
---

# Windows error triage

Use an evidence-first workflow for Windows Update, CBS, DISM, Features on Demand, component-store, driver, Setup, and recovery failures.

## Required order

1. Capture the exact HRESULT, symbolic identifier, message, timestamp, time zone, build/UBR, edition, architecture, language, and operation.
2. Identify the failure phase: discovery, dependency resolution, source lookup, applicability, staging, reboot commit, migration, or post-recovery health.
3. Find the first specific package, dependency, payload, manifest, catalog, profile, or source-resolution record. The final HRESULT is not a root cause by itself.
4. Match the complete identity: package role, architecture, language, version, build, publisher, source layout, and hash.
5. Classify each claim as observed, documented, reported, inferred, or unresolved.
   Return a separate confirmed facts section before hypotheses.
6. State unsuccessful approaches and the evidence-based reason to stop repeating them.
7. Propose only the narrowest supported action whose applicability is established. Stop for explicit authorization before a high-impact mutation.
8. Define independent verification before any recovery action runs.

## `0x800F081F` boundary

`0x800F081F` / `CBS_E_SOURCE_MISSING` establishes that CBS could not obtain required content. It does not, by itself, establish whether the missing content is a base package, dependency, language satellite, catalog, manifest, payload stream, or a source-version mismatch.

The investigation must therefore name the exact missing identity and show why the proposed source satisfies it. A package or application name may be recorded as context, but it must not replace the error identity as the routing key.

When CBS identifies missing content, use cbs-source-resolution to keep the versions of each requested artifact and candidate independent. Do not collapse a multi-transaction incident into one global build or package identity.

## Safety boundary

Read-only collection is the default. Protected servicing-store writes, package removal, cache deletion, Setup recovery, and restart are separate authorized operations. A zero command exit before reboot proves acceptance or staging only; it does not prove commit or health.

