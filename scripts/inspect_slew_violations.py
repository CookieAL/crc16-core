import re
import sys
from pathlib import Path
from collections import Counter

ROOT = Path(__file__).resolve().parent.parent

tag = sys.argv[1] if len(sys.argv) > 1 else "CRC_160_BUFFEROPT"

run = ROOT / "librelane" / "runs" / tag

reports = [
    path for path in run.glob(
        "*stapostpnr/max_ss_100C_1v60/checks.rpt"
    )
]

if not reports:
    raise FileNotFoundError("Post-route checks report not found")

netlist = run / "final/nl/crc_core.nl.v"

if not netlist.exists():
    candidates = list((run / "final/nl").glob("*.v"))

    if not candidates:
        raise FileNotFoundError("Final netlist not found")

    netlist = candidates[0]

report = reports[0].read_text()
verilog = netlist.read_text()

instances = {
    name: cell
    for cell, name in re.findall(
        r"\b(sky130_fd_sc_hd__\w+)\s+"
        r"([^\s(]+)\s*\(",
        verilog
    )
}

section = re.search(
    r"(?ms)^max slew\s*$"
    r"(.*?)^max fanout\s*$",
    report
)

if section is None:
    section = re.search(
        r"(?ms)^max slew\s*$"
        r"(.*?)(?=^max cap|^=|\Z)",
        report
    )

if section is None:
    print("No max slew section found")
    sys.exit(0)

counts = Counter()

print(f"RUN: {tag}")
print("=" * 86)

print(
    f"{'Pin':<25}"
    f"{'Slew (ns)':>12}  "
    f"{'Cell type'}"
)

print("-" * 86)

for line in section.group(1).splitlines():
    if "(VIOLATED)" not in line:
        continue

    fields = line.split()

    if len(fields) < 5:
        continue

    pin = fields[0]
    slew = float(fields[2])

    instance = pin.rsplit("/", 1)[0]

    cell = instances.get(instance, "Unknown")

    counts[cell] += 1

    print(
        f"{pin:<25}"
        f"{slew:>12.6f}  "
        f"{cell}"
    )

print("=" * 86)
print("VIOLATING PINS BY CELL TYPE")

for cell, count in counts.most_common():
    print(f"{count:>4}  {cell}")

print(f"\nTotal violating pins: {sum(counts.values())}")
