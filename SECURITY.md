# Security policy

Do not commit credentials, access tokens, private keys, signed URLs, environment-variable dumps, personal identifiers, or raw support bundles.

If a credential is discovered, report only its type, location, commit, archive, or log context. Do not reproduce the value. Revoke or rotate it through the owning provider before cleanup.

The repository's scanner checks current files, Git history, Git LFS metadata, nested archives, raw logs, and environment-dump artifacts. A clean scan reduces risk but cannot replace provider-side revocation and audit logs.

