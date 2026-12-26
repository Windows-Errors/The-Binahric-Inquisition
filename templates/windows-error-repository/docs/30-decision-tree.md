# Diagnostic decision tree

```text
exact error observed?
  no -> collect evidence; do not guess a route
  yes -> identify phase and first specific failure
       -> match evidence to a root-cause branch
       -> choose supported next action or stop as unresolved
```

Add error-specific branches, prerequisites, stop conditions, and evidence gates.

