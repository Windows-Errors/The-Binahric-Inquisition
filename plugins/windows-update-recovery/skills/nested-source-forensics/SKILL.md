---
name: nested-source-forensics
description: Match exact CBS package identities through nested update containers without modifying live servicing state.
metadata:
  generated-from: methodology/nested-source-forensics.md
  framework-version: 0.2.0
---

# Nested source forensics

Use this workflow only after evidence identifies an exact package or component identity that ordinary supported sources do not satisfy.

```text
candidate source
  -> outer MSU/CAB/ESD/WIM
     -> nested WIM/ESD/MUMX/CAB
        -> exact metadata and payload members
           -> architecture/language/version/package-role match
```

1. Preserve the original source and record size, publisher, collection time, and hash.
2. List the outer container before extracting.
3. Extract only named inner members into a new forensic directory.
4. List the inner image/container in technical format.
5. Compare complete identity and record absent files explicitly.
6. Distinguish metadata from catalogs and payload streams; references are not files.
7. Record the exact member path, size, hash, and extraction command.
8. Do not mount read-write or write to the live servicing store.
9. Treat an extracted member as evidence of availability, not proof of a supported repair source, until the source contract and post-reboot result support that conclusion.

For multi-version investigations, use cbs-source-resolution to inventory each requested artifact and each candidate separately. Container build, target update build, servicing version and member identity version are not interchangeable.

