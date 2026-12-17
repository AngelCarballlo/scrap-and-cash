"""Compare medians of repeated real rendered samples; never certify target hardware."""
import json
import statistics
import sys
from pathlib import Path

directory = Path(sys.argv[1])
metrics = ("frame_p50_ms", "frame_p95_ms", "frame_p99_ms", "one_percent_low_fps",
           "draw_calls", "primitives", "visible_objects")
print("## Software renderer smoke comparison (not device certification)")
print("| Scenario | Metric | Baseline | Candidate | Change |")
print("| --- | --- | ---: | ---: | ---: |")
regressions = []
for scenario in ("home", "expanded", "central", "raid", "menu"):
    data = {}
    for version in ("baseline", "candidate"):
        rows = [json.loads(line.split("YARD_PERF ", 1)[1])
                for line in (directory / f"{version}-{scenario}.log").read_text().splitlines()
                if "YARD_PERF " in line]
        if len(rows) != 3 or any(row["frames"] != 16 or row["scenario"] != scenario for row in rows):
            raise SystemExit(f"Incomplete samples: {version}/{scenario}")
        data[version] = rows
    for metric in metrics:
        old, new = (statistics.median(row[metric] for row in data[v])
                    for v in ("baseline", "candidate"))
        delta = (new / old - 1) * 100 if old else None
        change = f"{delta:+.1f}%" if delta is not None else "n/a"
        print(f"| {scenario} | {metric} | {old:.2f} | {new:.2f} | {change} |")
        # A generous relative threshold catches major software regressions only.
        # Menu is a frozen viewport, not a representative draw-call workload.
        if scenario != "menu" and metric in ("frame_p50_ms", "frame_p95_ms") and old > 0 and new > old * 1.35:
            regressions.append(f"{scenario}/{metric}: {change}")
if regressions:
    print("\nRelative regression (>35%): " + ", ".join(regressions))
    raise SystemExit(1)
