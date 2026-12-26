---
name: error-routing
description: Route investigations by exact HRESULT and symbolic identifier to the correct error repository.
metadata:
  generated-from: methodology/error-routing.md
  framework-version: 0.1.0
---

# Error routing

Route by the exact Windows error identity, not by the product, package, or application that happened to expose it.

1. Extract the HRESULT or symbolic code from the evidence.
2. Normalize hexadecimal casing and punctuation.
3. Resolve the symbolic identifier using the versioned error catalog.
4. Select the matching error repository.
5. Load the repository's evidence contract and applicable framework version.
6. Record package/application/build information as a case dimension under that error.
7. If no exact route exists, create an unresolved routing record rather than guessing a neighboring error.

Routing is advisory. It never clones, publishes, modifies Windows, or uploads evidence automatically.

