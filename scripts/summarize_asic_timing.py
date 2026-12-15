import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
STA_DIR = ROOT / "docs/evidence/asic_final/sta"

PROCESSES = [
    "tt_025C_1v80",
    "ss_100C_1v60",
    "ff_n40C_1v95",
]

RC_CORNERS = ["min", "nom", "max"]

NUMBER = r"[-+]?\d+(?:\.\d+)?"


def extract_section(text, title):
    marker = f"===== {title} ====="

    if marker not in text:
        raise ValueError(f"Missing section: {title}")

    return text.split(marker, 1)[1].split("=====", 1)[0]


def extract_slack(text, title):
    section = extract_section(text, title)

    match = re.search(
        rf"({NUMBER})\s+slack\s+\((?:MET|VIOLATED)\)",
        section
    )

    if not match:
        raise ValueError(f"No valid slack: {title}")

    return float(match.group(1))


results = []

for process in PROCESSES:
    for rc in RC_CORNERS:

        corner = f"{rc}_{process}"
        path = STA_DIR / f"{corner}.log"

        if not path.exists():
            print(f"Missing log: {corner}")
            continue

        text = path.read_text()

        if "===== ANALYSIS COMPLETE =====" not in text:
            print(f"Incomplete analysis: {corner}")
            continue

        if re.search(r"(?im)^Error:", text):
            print(f"Analysis contains errors: {corner}")
            continue

        try:
            setup = extract_slack(
                text, "OVERALL SETUP PATH"
            )

            r2r_setup = extract_slack(
                text, "REGISTER-TO-REGISTER SETUP"
            )

            r2r_hold = extract_slack(
                text, "REGISTER-TO-REGISTER HOLD"
            )

            match = re.search(
                rf"period_min\s*=\s*({NUMBER})"
                rf"\s+fmax\s*=\s*({NUMBER})",
                text
            )

            if not match:
                raise ValueError("Fmax not reported")

            period = float(match.group(1))
            fmax = float(match.group(2))

            results.append({
                "corner": corner,
                "setup": setup,
                "r2r_setup": r2r_setup,
                "r2r_hold": r2r_hold,
                "period": period,
                "fmax": fmax,
            })

        except ValueError as exc:
            print(f"Invalid report: {corner}: {exc}")

print()
print("CRC-16 ASIC MULTI-CORNER TIMING SUMMARY")
print("=" * 100)

print(
    f"{'Corner':<25}"
    f"{'Setup WS':>13}"
    f"{'R2R Setup':>13}"
    f"{'R2R Hold':>13}"
    f"{'Tmin (ns)':>13}"
    f"{'Fmax (MHz)':>13}"
)

print("-" * 100)

for r in results:
    print(
        f"{r['corner']:<25}"
        f"{r['setup']:>13.6f}"
        f"{r['r2r_setup']:>13.6f}"
        f"{r['r2r_hold']:>13.6f}"
        f"{r['period']:>13.2f}"
        f"{r['fmax']:>13.2f}"
    )

print("=" * 100)
print(f"Valid timing reports: {len(results)}/9")

if len(results) != 9:
    raise SystemExit("Incomplete multi-corner analysis")

worst_setup = min(results, key=lambda r: r["setup"])
worst_hold = min(results, key=lambda r: r["r2r_hold"])
worst_fmax = min(results, key=lambda r: r["fmax"])

print("\nWORST-CASE RESULTS")

print(
    f"Overall setup WS: {worst_setup['setup']:.6f} ns"
    f" ({worst_setup['corner']})"
)

print(
    f"R2R hold WS:     {worst_hold['r2r_hold']:.6f} ns"
    f" ({worst_hold['corner']})"
)

print(
    f"Internal Fmax:   {worst_fmax['fmax']:.2f} MHz"
    f" ({worst_fmax['corner']})"
)

print(
    f"Minimum period:  {worst_fmax['period']:.2f} ns"
)
