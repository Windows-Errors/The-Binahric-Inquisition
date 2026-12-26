#!/usr/bin/env python3
"""Read an agent-prepared CBS source inventory; never access or modify Windows."""
import argparse
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
ERROR_REPO = "https://github.com/Windows-Errors/0x800F081F-CBS_E_SOURCE_MISSING"
KNOWN_SYMBOLS = {
    "0x800F081F": "CBS_E_SOURCE_MISSING",
    "0x800F0831": "CBS_E_STORE_CORRUPTION",
    "0x800F0915": "CBS_E_REPAIR_CONTENT_MISSING",
}
ARTIFACTS = {"manifest", "catalog", "payload", "forward-delta", "reverse-delta"}
OBSERVATIONS = {
    "checkpoint-dependency", "feature-dependency", "optional-feature-removed",
    "managed-hotpatch", "update-accepted", "update-staged", "update-committed",
    "store-healthy", "store-corruption", "sfc-clean", "official-mitigation-attempted",
}
IDENTITY_FIELDS = ("kind", "name", "token", "architecture", "language", "version")


def require(condition, message):
    if not condition:
        raise ValueError(message)


def obj(value, label):
    require(isinstance(value, dict), f"{label} must be an object")
    return value


def array(value, label):
    require(isinstance(value, list), f"{label} must be an array")
    return value


def nonempty(value, label):
    require(isinstance(value, str) and bool(value.strip()), f"{label} must be a nonempty string")
    return value.strip()


def normal_identity(value):
    """Exact fields; do not default a missing language to neutral or infer a version."""
    value = obj(value, "identity")
    fields = {key: nonempty(value.get(key), f"identity.{key}").lower()
              for key in IDENTITY_FIELDS}
    require(fields["kind"] in {"package", "component"}, "invalid identity.kind")
    require(re.fullmatch(r"[a-z0-9_.-]+", fields["name"]) is not None, "invalid identity.name")
    require(re.fullmatch(r"[0-9a-f]{16}", fields["token"]) is not None, "invalid identity.token")
    require(fields["architecture"] in {"amd64", "wow64", "x86", "arm64", "arm", "msil", "neutral"},
            "architecture must be the explicit identity architecture, not the host architecture")
    require(re.fullmatch(r"(?:[0-9]+\.){3}[0-9]+", fields["version"]) is not None,
            "identity.version must contain all four numeric components")
    require(re.fullmatch(r"[a-z0-9]+(?:-[a-z0-9]+)*", fields["language"]) is not None,
            "identity.language must be explicit (neutral for a known neutral identity)")
    # A component directory suffix, when recorded by CBS, is part of the match.
    suffix = value.get("componentSuffix")
    if suffix is not None:
        require(fields["kind"] == "component", "componentSuffix is only valid for components")
        suffix = nonempty(suffix, "componentSuffix").lower()
        require(re.fullmatch(r"[0-9a-f]{16}", suffix) is not None, "invalid componentSuffix")
    fields["componentSuffix"] = suffix
    return fields


def identity_differences(request, candidate):
    differences = [key for key in IDENTITY_FIELDS if request[key] != candidate[key]]
    if request["componentSuffix"] is not None and request["componentSuffix"] != candidate["componentSuffix"]:
        differences.append("componentSuffix")
    return differences


def artifact(record):
    kind = nonempty(record.get("artifactType"), "artifactType")
    require(kind in ARTIFACTS, f"unsupported artifact type: {kind}")
    path = nonempty(record.get("artifactPath"), "artifactPath").replace("\\", "/")
    require(not path.startswith("/") and ":" not in path and all(part not in {"", ".", ".."} for part in path.split("/")),
            "artifactPath must be a relative identity-local member path")
    return kind, path.lower()


def hresult(value):
    value = nonempty(value, "errorCode").upper()
    require(re.fullmatch(r"0X[0-9A-F]{8}", value) is not None, "errorCode must be an exact hexadecimal HRESULT")
    return "0x" + value[2:]


def validate_source(value):
    value = obj(value, "candidate")
    source_id = nonempty(value.get("id"), "candidate.id")
    ident = normal_identity(value.get("identity"))
    kind, member = artifact(value)
    chain = array(value.get("containerChain"), "containerChain")
    require(bool(chain), "containerChain must name at least one source container")
    chain = [nonempty(part, "containerChain member") for part in chain]
    presence = value.get("presence")
    require(presence in {"referenced", "listed", "extracted"}, "invalid candidate.presence")
    sha = value.get("sha256")
    if sha is not None:
        require(isinstance(sha, str) and re.fullmatch(r"[0-9a-fA-F]{64}", sha) is not None,
                "sha256 must be a 64-character hexadecimal digest")
        sha = sha.lower()
    if presence == "extracted":
        require(sha is not None, "extracted candidate must have a recorded SHA-256")
    elif sha is not None:
        raise ValueError("only extracted members may carry a member SHA-256")
    return {"id": source_id, "identity": ident, "artifactType": kind, "artifactPath": member,
            "presence": presence, "sha256": sha, "containerChain": chain,
            "evidence": nonempty(value.get("evidence"), "candidate.evidence"),
            "sourceBuild": value.get("sourceBuild")}


def compare_request(request, candidates):
    request = obj(request, "request")
    req_id = nonempty(request.get("id"), "request.id")
    identity = normal_identity(request.get("identity"))
    kind, member = artifact(request)
    evidence = nonempty(request.get("evidence"), "request.evidence")
    exact, rejected = [], []
    for candidate in candidates:
        ci = candidate["identity"]
        # Restrict mismatch reporting to the same named package/component.
        if (identity["name"], identity["kind"]) != (ci["name"], ci["kind"]):
            continue
        differences = identity_differences(identity, ci)
        if candidate["artifactType"] != kind:
            differences.append("artifactType")
        if candidate["artifactPath"] != member:
            differences.append("artifactPath")
        if differences:
            rejected.append({"id": candidate["id"], "differences": differences})
        else:
            exact.append(candidate)
    extracted = [c for c in exact if c["presence"] == "extracted"]
    hashes = {c["sha256"] for c in extracted}
    if len(hashes) > 1:
        status = "conflicting-extracted-hashes"
    elif extracted:
        status = "exact-extracted-candidate"
    elif any(c["presence"] == "listed" for c in exact):
        status = "exact-listing-only"
    elif exact:
        status = "reference-only"
    else:
        status = "no-exact-candidate"
    return {"id": req_id, "identity": identity, "artifactType": kind, "artifactPath": member,
            "evidence": evidence, "status": status, "exactCandidates": exact,
            "rejectedCandidates": rejected, "repairSourceVerified": False}


def unique(records, label):
    ids = [record["id"] for record in records]
    require(len(ids) == len(set(ids)), f"duplicate {label} id")


def load_profiles():
    data = json.loads((HERE / "profiles.json").read_text(encoding="utf-8-sig"))
    profiles = array(data["profiles"], "profiles")
    for p in profiles:
        obj(p, "profile")
        nonempty(p.get("id"), "profile.id")
        nonempty(p.get("nextEvidence"), "profile.nextEvidence")
        when = array(p.get("allSignals"), "profile.allSignals")
        require(bool(when) and all(isinstance(s, str) and s for s in when),
                "profiles must require at least one named signal")
    unique(profiles, "profile")
    return profiles


def analyze(case, profiles=None):
    case = obj(case, "case")
    case_id = nonempty(case.get("caseId"), "caseId")
    candidates = [validate_source(c) for c in array(case.get("candidates"), "candidates")]
    unique(candidates, "candidate")
    if profiles is None:
        profiles = load_profiles()
    results = []
    for transaction in array(case.get("transactions"), "transactions"):
        transaction = obj(transaction, "transaction")
        transaction_id = nonempty(transaction.get("id"), "transaction.id")
        code = hresult(transaction.get("errorCode"))
        symbol = transaction.get("symbol")
        if symbol is not None:
            symbol = nonempty(symbol, "symbol").upper()
            require(KNOWN_SYMBOLS.get(code, symbol) == symbol and
                    not (symbol in KNOWN_SYMBOLS.values() and KNOWN_SYMBOLS.get(code) != symbol),
                    "conflicting HRESULT and symbolic identity")
        # Do not route a neighboring error to the 081F repository.
        route = ERROR_REPO if code == "0x800F081F" else None
        observations = array(transaction.get("observations", []), "observations")
        signals = set()
        for item in observations:
            item = obj(item, "observation")
            name = nonempty(item.get("kind"), "observation.kind")
            require(name in OBSERVATIONS, f"unknown observation: {name}")
            nonempty(item.get("evidence"), "observation.evidence")
            signals.add(name)
        requests = [compare_request(r, candidates) for r in array(transaction.get("requests"), "requests")]
        unique(requests, "request")
        if not requests:
            signals.add("insufficient-identity")
        for req in requests:
            signals.add(req["artifactType"])
            signals.add(req["status"])
            if any(c["differences"] for c in req["rejectedCandidates"]):
                signals.add("candidate-mismatch")
        # A feature removal and a successful update do not prove a causal repair.
        if {"optional-feature-removed", "update-committed"} <= signals:
            signals.add("removal-and-commit")
        # A report may span phases. Never infer full health from an update, SFC or a prior scan.
        if "store-corruption" in signals and "store-healthy" in signals:
            store_status = "conflicting-observations"
        elif "store-corruption" in signals:
            store_status = "corruption-reported"
        elif "store-healthy" in signals:
            store_status = "health-reported-review-evidence"
        else:
            store_status = "unverified"
        matches = [{"id": p["id"], "nextEvidence": p["nextEvidence"]}
                   for p in profiles if set(p["allSignals"]) <= signals]
        results.append({"id": transaction_id, "errorCode": code, "symbol": symbol,
                        "repository": route, "operation": nonempty(transaction.get("operation"), "operation"),
                        "context": obj(transaction.get("context", {}), "context"),
                        "observations": observations, "signals": sorted(signals),
                        "profiles": matches, "requests": requests,
                        "verification": {"accepted": "update-accepted" in signals,
                                         "staged": "update-staged" in signals,
                                         "committed": "update-committed" in signals,
                                         "storeHealth": store_status,
                                         "repairVerified": False}})
    require(bool(results), "at least one transaction is required")
    unique(results, "transaction")
    return {"caseId": case_id, "transactions": results, "mode": "read-only-inventory-comparison",
            "limitation": "Recorded identity and digest comparisons only; no file, signature, applicability, or Windows health verification."}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("case", type=Path, help="Path to normalized case JSON")
    args = parser.parse_args()
    try:
        result = analyze(json.loads(args.case.read_text(encoding="utf-8-sig")))
    except (OSError, ValueError, KeyError, TypeError) as exc:
        parser.exit(2, f"Invalid inventory: {exc}\n")
    print(json.dumps(result, indent=2, ensure_ascii=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
