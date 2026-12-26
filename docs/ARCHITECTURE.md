# The-Binahric-Inquisition Architecture

The repository is the source of truth for a Windows error investigation framework. It separates reusable investigation behavior from error-specific evidence repositories and keeps platform packaging as a generated artifact.

```text
source/                         canonical methodology and routing
  methodology/                  evidence, hypotheses, failure, verification
  skills/catalog.json           skill inventory and framework version
  routing/error-catalog.json    exact code + symbol -> repository
        |
        +--> render-platform-packages.ps1
              |-- Codex root plugin + .agents/plugins marketplace
              `-- Claude .claude-plugin package + marketplace

templates/windows-error-repository/  reusable error-repository contract
plugins/windows-update-recovery/     generated, installable distribution
```

An investigation is routed by the exact hexadecimal code and symbolic identifier. A package or application is only a case-study attribute. Findings must contain evidence references, a confirmed-facts section, hypotheses with confidence, unsuccessful approaches, and independent recovery verification.

Raw evidence remains in the error repository. The plugin ships methodology and small reference material only; it does not duplicate ISOs, CABs, logs, or other evidence archives.
