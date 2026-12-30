# CBS multi-version source resolution

A lightweight, read-only companion to the CBS source-resolution skill. It compares an **agent-prepared inventory**, not raw CBS logs, and works without a Windows machine or network connection. It is shared by the Codex and Claude package.

## Inventory contract

Input is one JSON object with `caseId`, `transactions` and `candidates`. All IDs must be unique within their collection. Keep the original, redacted source evidence outside this inventory and cite its record, line range or artifact identifier.

| Field | Meaning |
| --- | --- |
| transactions[].id, errorCode, symbol (optional), operation | One servicing transaction; use the exact hexadecimal HRESULT. |
| transactions[].context | Independent context fields such as installedBuild, servicingBuild, targetBuild, targetKB, checkpointState; omit unknowns. These are not match keys. |
| transactions[].observations | Array of kind/evidence objects, scoped to the transaction or explicitly documented before/after investigation. |
| transactions[].requests | Array of id, identity, artifactType, artifactPath, evidence. One row per exact requested artifact. |
| candidates[] | Same id, identity, artifactType, artifactPath, evidence fields, plus containerChain, presence, sourceBuild (optional), sha256 (required for extracted members). |

Each identity requires kind (package/component), name, token (16 hex characters), architecture, language, and full four-part version. For components, additionally record componentSuffix when observed. If CBS prints the neutral designation as an empty language or `none`, normalize to `neutral` only where that designation is established. Do not guess omitted fields or silently expand truncated names. If the exact identity or member is not established, record that separately and leave that request out of the comparator.

Artifact types: manifest, catalog, payload, forward-delta, reverse-delta. Use an identity-local member path such as `r/smbdirect.sys`, not an absolute workstation path. A manifest may have a basename as its member path. Maintain complete source provenance in containerChain: outer filename, actual nested container/member path, and image index when applicable. Candidate sourceBuild is descriptive; it can differ from the identity version.

Presence: `referenced` (metadata points to a member), `listed` (member found in source listing), `extracted` (actual member extracted and its SHA-256 recorded). A digest is a recorded claim, not recomputed by the comparator. Request and candidate records must refer to the same artifact representation; a reference in MUMX is not itself the missing MUM. Preserve full exact identities and independently inspect signatures, applicability and source lineage before choosing a supported repair method.

Supported observation kinds: checkpoint-dependency, feature-dependency, optional-feature-removed, managed-hotpatch, update-accepted, update-staged, update-committed, store-healthy, store-corruption, sfc-clean, official-mitigation-attempted. Each requires evidence; do not mark a check passed just because it was attempted.

## Running the comparator

With Python 3.9+ and an inventory saved as case.json, from this reference directory:

```text
python -B match_sources.py case.json
```

It returns JSON, including each request's exact and rejected candidates with mismatch dimensions. Exit 2 means the input is invalid. No files are written by the comparator. If Python is unavailable, an agent can perform the same comparison manually, label it as manual and preserve the evidence.

The possible matching states are exact-extracted-candidate, exact-listing-only, reference-only, no-exact-candidate, and conflicting-extracted-hashes. None proves a repair has occurred. A component suffix absent from the request is not an exact-suffix verification.

## Evidence-driven profiles

The [profile registry](profiles.json) is data, with no executable repair instructions. Every profile requires all its listed signals; multiple profiles can apply to a transaction. Add a narrow profile by extending the registry and including a synthetic positive and negative fixture, rather than cloning the base skill for each new build. New observation/signal types require corresponding comparator and documentation changes.

| Pattern | How it expands the existing methodology |
| --- | --- |
| Checkpoint manifest / nested source | Track requested baseline and candidate checkpoint independently; inspect inner members and retain unrelated revisions. |
| FOD dependency / mismatched media | Match neutral and satellite identities individually rather than a capability label or ISO build. |
| Reverse differential / payload | Distinguish reverse member, forward member, full payload, and metadata; do not treat versions or artifact representations as interchangeable. |
| Removal and update commit | Collect before/after evidence and independently verify original source and store health. |
| Managed hotpatch | Record baseline and management policy; check current official mitigation before escalation. |
| Metadata-only / conflicting digests | Locate actual member or stop and investigate conflicting provenance. |

## Research anchors (reports, not proof of a shared root cause)

- [Original Windows-Errors dossier](https://github.com/Windows-Errors/0x800F081F-CBS_E_SOURCE_MISSING): exact 26100.9750 Host-FOD identities found in an internal WIM; a separate target update staged. Preserve the distinction between update progress and residual store health.
- [Microsoft Q&A 6097577](https://learn.microsoft.com/en-us/answers/questions/6097577/kb5135566-26300-10248-fails-with-0x800f081f-on-26h): a reported checkpoint failure involving requested baseline identities versus newer checkpoint material. The module retains requested and candidate versions independently.
- [Microsoft Q&A 6103980](https://learn.microsoft.com/en-au/answers/questions/6103980/windows-11-26h2-26300-10253-dism-error-0x800f0915): a reported SmbDirect differential-member problem on a newer Insider build. The module distinguishes exact reverse-delta members from other artifacts and a clean SFC result from store health.

The tests are deliberately synthetic and use invented identities/digests. They exercise the matching logic only; they are not recovered user logs or validated live-machine fixes. Public descriptions guide fixture design, not diagnosis of a specific user's computer.
