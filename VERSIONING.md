# Versioning

The framework and generated plugin packages use Semantic Versioning.

- MAJOR: incompatible methodology, routing, schema, or installation behavior.
- MINOR: new error classes, capabilities, commands, agents, or compatible template fields.
- PATCH: corrections, reference updates, validator fixes, and clarifications.

The canonical source version and generated Codex/Claude manifest versions must match. Individual error repositories may version their evidence and documentation independently, but their `error.yaml` must declare the minimum framework version they require.

