import csv
from pathlib import Path
from collections import defaultdict
from statistics import median

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

P = Path(__file__).resolve().parents[1]
R = P.parent

plt.rcParams.update({
    "font.size": 11,
    "axes.titlesize": 14,
    "axes.labelsize": 12,
    "figure.dpi": 150,
    "savefig.dpi": 300,
    "axes.spines.top": False,
    "axes.spines.right": False,
})

DATABASES = {
    "MariaDB 10.11.14": P / "data/mariadb",
    "MySQL 8.4.13": P / "data/mysql84",
}

COLORS = {
    "Original": "#64748b",
    "Optimized": "#0072B2",
}

def load_csv(path, expected):
    with path.open(newline="") as f:
        rows = list(csv.DictReader(f))

    assert len(rows) == expected, path
    assert all(r["verified"] == "PASS" for r in rows), path

    return rows

def summarize(rows, keys):
    groups = defaultdict(list)

    for row in rows:
        key = tuple(int(row[k]) for k in keys)
        groups[key].append(float(row["seconds"]))

    return groups

def save(fig, name):
    fig.tight_layout()

    for ext in ("png", "svg"):
        path = P / "graphs" / f"{name}.{ext}"
        fig.savefig(path, bbox_inches="tight")
        print("Created:", path.name)

    plt.close(fig)

results = {}
batch_results = {}
summary = []

for db, folder in DATABASES.items():
    results[db] = {}

    for version, filename in (
        ("Original", "baseline.csv"),
        ("Optimized", "optimized.csv"),
    ):
        rows = load_csv(folder / filename, 30)
        groups = summarize(rows, ["records"])

        assert len(groups) == 10
        assert all(len(v) == 3 for v in groups.values())

        results[db][version] = {
            k[0]: median(v) for k, v in groups.items()
        }

    original = results[db]["Original"]
    optimized = results[db]["Optimized"]

    for n in sorted(original):
        a, b = original[n], optimized[n]

        summary.append({
            "database": db,
            "records": n,
            "original_seconds": a,
            "optimized_seconds": b,
            "speedup": a / b,
            "time_reduction_percent": 100 * (1 - b / a),
        })

    rows = load_csv(folder / "batch_size.csv", 160)
    groups = summarize(rows, ["batch_size", "records"])

    assert len(groups) == 32
    assert all(len(v) == 5 for v in groups.values())

    batch_results[db] = {
        k: median(v) for k, v in groups.items()
    }

# Graph 1: Execution time
fig, axes = plt.subplots(1, 2, figsize=(13, 5))

for ax, (db, versions) in zip(axes, results.items()):
    for version, values in versions.items():
        x = sorted(n for n in values if n > 0)
        y = [values[n] for n in x]

        ax.plot(
            x, y, marker="o",
            linewidth=2,
            color=COLORS[version],
            label=version,
        )

    ax.set_xscale("log")
    ax.set_yscale("log")
    ax.set_title(db)
    ax.set_xlabel("Records")
    ax.set_ylabel("Median insertion time (s)")
    ax.grid(True, which="both", alpha=0.2)
    ax.legend()

fig.suptitle("EPrints LIST cache insertion performance")
save(fig, "01_execution_time")

# Graph 2: Speedup
fig, axes = plt.subplots(1, 2, figsize=(14, 5))

for ax, db in zip(axes, DATABASES):
    rows = [
        r for r in summary
        if r["database"] == db and r["records"] > 0
    ]

    labels = [f'{r["records"]:,}' for r in rows]
    values = [r["speedup"] for r in rows]

    bars = ax.bar(
        labels, values,
        color=[
            "#0072B2" if v >= 1 else "#D55E00"
            for v in values
        ],
    )

    ax.bar_label(
        bars,
        labels=[f"{v:.1f}x" for v in values],
        padding=3,
        fontsize=8,
    )

    ax.axhline(1, linestyle="--", color="black")
    ax.set_ylim(0, max(values) * 1.18)
    ax.set_title(db)
    ax.set_xlabel("Records")
    ax.set_ylabel("Original / optimized time")
    ax.tick_params(axis="x", rotation=45)
    ax.grid(axis="y", alpha=0.2)

fig.suptitle("Speedup from batched cache insertion")
save(fig, "02_speedup")

# Graph 3: Batch-size comparison
fig, axes = plt.subplots(1, 2, figsize=(13, 5))

for ax, (db, values) in zip(axes, batch_results.items()):
    sizes = sorted({k[0] for k in values})
    workloads = sorted({k[1] for k in values})

    for n in workloads:
        ax.plot(
            sizes,
            [values[(b, n)] for b in sizes],
            marker="o",
            linewidth=2,
            label=f"{n:,} records",
        )

    ax.axvline(
        500, linestyle="--", color="black",
        label="Selected batch size",
    )

    ax.set_xscale("log")
    ax.set_yscale("log")
    ax.set_xticks(sizes)
    ax.xaxis.set_major_formatter(
        FuncFormatter(lambda x, _: f"{x:g}")
    )

    ax.set_title(db)
    ax.set_xlabel("Records per batch")
    ax.set_ylabel("Median insertion time (s)")
    ax.grid(True, which="both", alpha=0.2)
    ax.legend(fontsize=9)

fig.suptitle("Batch-size sensitivity (five repetitions)")
save(fig, "03_batch_size")

# Export calculated summary
output = P / "data" / "performance_summary.csv"

with output.open("w", newline="") as f:
    writer = csv.DictWriter(f, fieldnames=list(summary[0]))
    writer.writeheader()
    writer.writerows(summary)

print("\n=== PERFORMANCE SUMMARY ===")

for row in summary:
    print(
        f'{row["database"]:18} '
        f'{row["records"]:>7,} records | '
        f'{row["original_seconds"]:>10.6f}s -> '
        f'{row["optimized_seconds"]:>10.6f}s | '
        f'{row["speedup"]:>7.2f}x'
    )

print("\nSUCCESS: All 440 measurements validated.")
