"""Reproduce the Lean and exact voting checks. Python >=3.9, Lean 4.29.1."""
import argparse
import re
import hashlib
import os
from pathlib import Path
import subprocess
import sys
import tempfile
import urllib.request

ROOT = Path(__file__).resolve().parent
REV = "6d4a9286c5654efc96dae335b502561681cbed73"
FILES = {
    "Model": "4f58ddefb605ecc1905caeb961ba87dee9686c92b1ed65855c62702b6c740109",
    "Characterization": "3cbe60d51cc18576ee5427b6cb8ad70efd08ba2a683406b36fcb3fe715b785c4",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--lean", default="lean", help="Lean executable")
    parser.add_argument("--source", type=Path, help="offline factoring-trust checkout")
    args = parser.parse_args()
    version = subprocess.check_output([args.lean, "--version"], cwd=ROOT, text=True)
    print(version.strip(), flush=True)
    if "version 4.29.1," not in version:
        raise SystemExit("Use the Lean version in lean-toolchain.")
    with tempfile.TemporaryDirectory() as tmp:
        work = Path(tmp)
        env = dict(os.environ, LEAN_PATH=str(work))
        for name, digest in FILES.items():
            path = Path("Core/Foundation") / (name + ".lean")
            if args.source:
                content = (args.source / path).read_bytes()
            else:
                url = f"https://raw.githubusercontent.com/Cyphrme/factoring-trust/{REV}/{path.as_posix()}"
                with urllib.request.urlopen(url, timeout=60) as response:
                    content = response.read()
            if hashlib.sha256(content).hexdigest() != digest:
                raise SystemExit(f"Unexpected source bytes for {path}. Check revision and LF endings.")
            (work / path).parent.mkdir(parents=True, exist_ok=True)
            (work / path).write_bytes(content)
        modules = ("Review", "Settlement", "Trust", "Quorums", "Deposit", "Collateral",
                   "Schedule", "Distributed", "Unsigned", "Records", "Coverage",
                   "StagedReview", "Composition", "Missing", "Joint", "Archives",
                   "Handoff", "Relock", "Coalition", "Exposure", "Flags",
                   "Retries", "Recovery", "Attendance", "Capacity",
                   "Funding", "FundingTrust", "Credit", "Balances", "Disclosure",
                   "Portfolio", "Resilience", "Renewal", "Priority", "Payout", "Dust", "SeatOrder", "Sources", "Vectors")
        if {p.stem for p in ROOT.glob("*.lean")} != set(modules):
            raise SystemExit("Check the module list against the local Lean files.")
        for name in modules:
            path = ROOT / (name + ".lean")
            (work / path.name).write_bytes(path.read_bytes())
        for module in ("Core/Foundation/Model", "Core/Foundation/Characterization",
                       *modules):
            print(f"Checking {module}", flush=True)
            subprocess.run([args.lean, "-DwarningAsError=true", "-o", module+".olean",
                            module+".lean"], cwd=work, env=env, check=True)
        # Current convention is one namespace per proof file, top-level named theorems.
        audit = [f"import {m}" for m in modules if m != "Vectors"]
        names = []
        for module in modules:
            src = (work / (module + ".lean")).read_text(encoding="utf-8")
            ns = re.findall(r"^namespace (\S+)", src, re.M)
            for theorem in re.findall(r"^theorem (\S+)", src, re.M):
                if len(ns) != 1:
                    raise SystemExit(f"Review namespace handling for {module}")
                names.append(ns[0] + "." + theorem)
        audit.extend("#print axioms " + n for n in names)
        (work / "Audit.lean").write_text("\n".join(audit) + "\n", encoding="utf-8")
        result = subprocess.check_output([args.lean, "-DwarningAsError=true", "Audit.lean"],
                                         cwd=work, env=env, encoding="utf-8")
        deps = re.findall(r"depends on axioms: \[([^\]]*)\]", result)
        if len(deps) + result.count("does not depend on any axioms") != len(names):
            raise SystemExit(result)
        used = {a.strip() for group in deps for a in group.split(",")}
        if used - {"propext", "Classical.choice", "Quot.sound"}:
            raise SystemExit(result)
        print(f"Checked {len(names)} named theorems. Axioms used: {sorted(used)}", flush=True)
    subprocess.run([sys.executable, "review_counts.py"], cwd=ROOT, check=True)


if __name__ == "__main__":
    main()
