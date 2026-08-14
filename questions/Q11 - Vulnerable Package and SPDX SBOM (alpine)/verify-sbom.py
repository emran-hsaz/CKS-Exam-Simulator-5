#!/usr/bin/env python3
"""
Q11 helper: does this SPDX document describe an image shipping libcrypto3 3.1.4-r5?

`bom generate --image alpine:3.19.1` resolves the tag to digests, so the literal
string "3.19.1" never appears in the output. Grading on the package the question
actually asks about is both correct and format-independent.

Prints "true" / "false".
"""
import sys, re, json

PKG, VER = "libcrypto3", "3.1.4-r5"

def main(path):
    try:
        raw = open(path, encoding="utf-8", errors="replace").read()
    except Exception:
        return False

    # 1) purl form — appears in tag-value ExternalRef and JSON referenceLocator
    #    e.g. pkg:apk/alpine/libcrypto3@3.1.4-r5?arch=x86_64
    if re.search(re.escape(PKG) + r"(?:@|%40)" + re.escape(VER), raw):
        return True

    # 2) JSON SPDX: packages[].name / .versionInfo
    try:
        doc = json.loads(raw)
        for pk in doc.get("packages", []) or []:
            if pk.get("name") == PKG and pk.get("versionInfo") == VER:
                return True
    except Exception:
        pass

    # 3) tag-value SPDX: PackageName followed by PackageVersion in the same block
    current = None
    for line in raw.splitlines():
        line = line.strip()
        if line.startswith("PackageName:"):
            current = line.split(":", 1)[1].strip()
        elif line.startswith("PackageVersion:") and current == PKG:
            if line.split(":", 1)[1].strip() == VER:
                return True

    # No tag fallback: `bom` never records the tag, and every real SBOM tool
    # (bom, trivy, syft) emits the apk package list that rules 1-3 already match.
    # Accepting a bare "alpine:3.19.1" string would let a hand-written file pass.
    return False

if __name__ == "__main__":
    print("true" if len(sys.argv) > 1 and main(sys.argv[1]) else "false")
