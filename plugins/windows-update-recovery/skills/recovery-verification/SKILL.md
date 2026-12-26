---
name: recovery-verification
description: Separate accepted, staged, committed, healthy, and complete Windows recovery milestones.
metadata:
  generated-from: methodology/recovery-verification.md
  framework-version: 0.1.0
---

# Recovery verification

Every recovery report must separate these milestones:

| Milestone | Minimum proof |
|---|---|
| Accepted | Command exit code and terminal log |
| Staged | CBS/DISM package state and reboot-required status |
| Committed | Post-reboot build/UBR and installed/pending package state |
| Healthy | DISM health, CBS corruption state, SFC, and relevant events |
| Complete | Setup/Panther/OOBE/profile continuity when migration occurred |

Record the exact action, source, target, account context, start/end time, exit code, restart state, and files changed. Verify independently after reboot. Report update success and component-store health as separate findings. Never infer causality from chronology alone.

