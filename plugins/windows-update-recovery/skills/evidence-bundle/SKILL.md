---
name: evidence-bundle
description: Create compact evidence packets with provenance, hashes, redaction, and failed-approach records.
metadata:
  generated-from: methodology/evidence-bundle.md
  framework-version: 0.2.0
---

# Evidence bundles

Evidence bundles are derived copies, never edits to the source archive.

Required bundle contents:

- Scope and collection README.
- Chronology with time zones.
- Evidence ledger linking claims to paths and record ranges.
- `MANIFEST.csv` with source, destination, size, hash, and action.
- `SHA256SUMS.txt` for included files.
- Redacted excerpts and an omitted-artifacts list.
- Failed approaches with evidence and stop reason.
- Recovery verification results or an explicit statement that recovery was not run.

Exclude credentials, signed URL query strings, private identifiers, unrelated personal data, and giant payloads unless explicitly authorized. Preserve raw evidence in its owning repository and reference it by stable path and hash.

