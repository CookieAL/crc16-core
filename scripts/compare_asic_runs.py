import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
RUN_ROOT = ROOT / "librelane" / "runs"

RUNS = {
    "Baseline 200": "RUN_2026-12-15_00-03-17",
    "Candidate 160": "CRC_160_BASELINE",
    "Slew 40": "CRC_160_SLEW40",
}

METRICS = [
    ("Die area (um2)", "design__die__area", 1),
    ("Core area (um2)", "design__core__area", 1),
    ("Stdcell area (um2)", "design__instance__area__stdcell", 1),
    ("Stdcell count", "design__instance__count__stdcell", 1),
    ("Total instances", "design__instance__count", 1),
    ("Sequential cells", "design__instance__count__class:sequential_cell", 1),
    ("Filler cells", "design__instance__count__class:fill_cell", 1),
    ("Tap cells", "design__instance__count__class:tap_cell", 1),
    ("Core utilization (%)", "design__instance__utilization", 100),

    ("Timing repair buffers", "design__instance__count__class:timing_repair_buffer", 1),
    ("Clock buffers", "design__instance__count__class:clock_buffer", 1),
    ("Hold buffers", "design__instance__count__hold_buffer", 1),

    ("Setup WS (ns)", "timing__setup__ws", 1),
    ("Hold WS (ns)", "timing__hold__ws", 1),
    ("Setup WNS (ns)", "timing__setup__wns", 1),
    ("Hold WNS (ns)", "timing__hold__wns", 1),
    ("Setup TNS (ns)", "timing__setup__tns", 1),
    ("Hold TNS (ns)", "timing__hold__tns", 1),

    ("Setup violations", "timing__setup_vio__count", 1),
    ("Hold violations", "timing__hold_vio__count", 1),
    ("Max slew violations", "design__max_slew_violation__count", 1),
    ("Max fanout violations", "design__max_fanout_violation__count", 1),
    ("Max cap violations", "design__max_cap_violation__count", 1),

    ("Internal power (uW)", "power__internal__total", 1e6),
    ("Switching power (uW)", "power__switching__total", 1e6),
    ("Leakage power (uW)", "power__leakage__total", 1e6),
    ("Total power (uW)", "power__total", 1e6),

    ("Wire length (um)", "route__wirelength", 1),
    ("Routing vias", "route__vias", 1),
    ("Routing DRC errors", "route__drc_errors", 1),
    ("Magic DRC errors", "magic__drc_error__count", 1),
    ("KLayout DRC errors", "klayout__drc_error__count", 1),
    ("LVS errors", "design__lvs_error__count", 1),
    ("Antenna violating nets", "antenna__violating__nets", 1),
    ("Floating nets", "timing__drv__floating__nets", 1),
    ("Lint warnings", "design__lint_warning__count", 1),
]


def format_value(value, scale):
    if value is None:
        return "N/A"

    value *= scale

    if float(value).is_integer():
        return f"{value:,.0f}"

    return f"{value:,.4f}"


def main():
    runs = RUNS.copy()

    for tag in sys.argv[1:]:
        runs[tag] = tag

    data = {}

    for name, tag in runs.items():
        path = RUN_ROOT / tag / "final" / "metrics.json"

        if not path.exists():
            print(f"Skipping unavailable run: {tag}")
            continue

        data[name] = json.loads(path.read_text())

    if not data:
        raise RuntimeError("No completed runs found")

    metric_width = 32
    column_width = max(18, max(map(len, data)) + 2)
    table_width = metric_width + column_width * len(data)

    print("CRC-16 ASIC IMPLEMENTATION COMPARISON")
    print("=" * table_width)

    print(
        f"{'Metric':<{metric_width}}" +
        "".join(
            f"{name:>{column_width}}"
            for name in data
        )
    )

    print("-" * table_width)

    for label, key, scale in METRICS:
        values = [
            format_value(metrics.get(key), scale)
            for metrics in data.values()
        ]

        print(
            f"{label:<{metric_width}}" +
            "".join(
                f"{value:>{column_width}}"
                for value in values
            )
        )

    print("=" * table_width)


if __name__ == "__main__":
    main()
