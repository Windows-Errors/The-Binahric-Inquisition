# Validation Contract

Every release runs the following gates:

1. Render the Codex and Claude packages from `source/`.
2. Parse manifests and marketplace entries and enforce version/name parity.
3. Check portable links and reject workstation-specific paths or credential literals.
4. Route synthetic evidence by exact error code and symbol and verify all evidence gates.
5. Validate the Claude plugin with the native validator and load the generated package through the native CLI path.
6. Scan text, Git history, Git LFS metadata, nested compressed archives, and Windows servicing archive inventories. Secret values are never emitted.
7. Run `git diff --check` and the regression test suite.

Windows servicing containers (CAB, MSU, WIM, ESD) are inventoried without decoding their binary payloads. ZIP, 7z, RAR, TAR, and GZ members are text-scanned, including nested archive member names. The report records this boundary explicitly.

The CBS source-resolution regression suite runs with Python 3.9+ (standard library only): `python -B -m unittest discover -s tests -p test_cbs_source_resolution.py -v`. It checks multi-version identity matching, artifact representation, evidence gating, invalid input, and parity of distributed reference files. These tests do not verify live servicing outcomes.
