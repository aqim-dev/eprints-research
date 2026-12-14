import csv
from pathlib import Path
from collections import defaultdict
from statistics import median

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt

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

with (R / "profiling/full/results.csv").open() as f:
    rows = list(csv.DictReader(f))

assert len(rows) == 150
assert all(r["verified"] == "PASS" for r in rows)
assert all(float(r["process_exit_status"]) == 0 for r in rows)

databases = sorted({r["database"] for r in rows})
configs = sorted({r["configuration"] for r in rows})

print("Databases:", databases)
print("Configurations:", configs)

groups = defaultdict(list)

for r in rows:
    key = (
        r["database"],
        r["configuration"],
        int(r["records"]),
    )
    groups[key].append(r)

assert len(groups) == 30
assert all(len(v) == 5 for v in groups.values())

# Identify original and committed 500-row configurations.
original = next(
    c for c in configs
    if "original" in c.lower() or "baseline" in c.lower()
)

optimized = next(
    c for c in configs if "500" in c
)

print("Original:", original)
print("Optimized:", optimized)

metrics = {
    "elapsed_seconds": lambda r:
        float(r["elapsed_seconds"]),

    "database_cpu_seconds": lambda r:
        float(r["db_delta_user_cpu_seconds"]) +
        float(r["db_delta_sys_cpu_seconds"]),

    "application_cpu_seconds": lambda r:
        float(r["process_user_cpu_s"]) +
        float(r["process_sys_cpu_s"]),

    "storage_write_mib": lambda r:
        float(r["db_delta_write_bytes"]) / 1048576,

    "application_peak_rss_mib": lambda r:
        float(r["process_peak_rss_kb"]) / 1024,

    "insert_statements": lambda r:
        int(r["inserts"]),
}

summary = []

for (db, config, n), samples in sorted(groups.items()):
    result = {
        "database": db,
        "configuration": config,
        "records": n,
        "repetitions": len(samples),
    }

    for name, fn in metrics.items():
        result[name] = median(fn(r) for r in samples)

    summary.append(result)

with (P / "data/resource_summary.csv").open(
    "w", newline=""
) as f:
    writer = csv.DictWriter(
        f, fieldnames=list(summary[0])
    )
    writer.writeheader()
    writer.writerows(summary)

lookup = {
    (r["database"], r["configuration"], r["records"]): r
    for r in summary
}

workloads = sorted({int(r["records"]) for r in rows})

def save(fig, name):
    fig.tight_layout()

    for ext in ("png", "svg"):
        path = P / "graphs" / f"{name}.{ext}"
        fig.savefig(path, bbox_inches="tight")
        print("Created:", path.name)

    plt.close(fig)

def comparison(ax, db, metric, ylabel, log=False):
    x = list(range(len(workloads)))
    width = 0.36

    for config, label, offset, color in (
        (original, "Original", -width/2, "#64748b"),
        (optimized, "Optimized", width/2, "#0072B2"),
    ):
        values = [
            lookup[(db, config, n)][metric]
            for n in workloads
        ]

        bars = ax.bar(
            [i + offset for i in x],
            values,
            width,
            label=label,
            color=color,
        )

        ax.bar_label(
            bars,
            labels=[f"{v:.2f}" for v in values],
            padding=3,
            fontsize=8,
        )

    ax.set_xticks(x, [f"{n:,}" for n in workloads])
    ax.set_xlabel("Records")
    ax.set_ylabel(ylabel)
    ax.set_title(db)
    ax.grid(axis="y", alpha=0.2)
    ax.legend(fontsize=9)

    if log:
        ax.set_yscale("log")

    ax.margins(y=0.18)

# Graph 4: CPU consumption
fig, axes = plt.subplots(
    2, len(databases), figsize=(13, 9)
)

for i, db in enumerate(databases):
    comparison(
        axes[0, i], db,
        "database_cpu_seconds",
        "Database CPU time (s)"
    )

    comparison(
        axes[1, i], db,
        "application_cpu_seconds",
        "Application CPU time (s)"
    )

fig.suptitle("CPU consumption: original versus batched insertion")
save(fig, "04_cpu_consumption")

# Graph 5: Storage writes
fig, axes = plt.subplots(
    1, len(databases), figsize=(13, 5)
)

for ax, db in zip(axes, databases):
    comparison(
        ax, db,
        "storage_write_mib",
        "Measured database writes (MiB)"
    )

fig.suptitle("Database storage write volume")
save(fig, "05_storage_writes")

# Graph 6: Peak application memory
fig, axes = plt.subplots(
    1, len(databases), figsize=(13, 5)
)

for ax, db in zip(axes, databases):
    comparison(
        ax, db,
        "application_peak_rss_mib",
        "Peak application RSS (MiB)"
    )

fig.suptitle("Peak application memory consumption")
save(fig, "06_memory_consumption")

print("\n=== RESOURCE REDUCTION SUMMARY ===")

for db in databases:
    for n in workloads:
        a = lookup[(db, original, n)]
        b = lookup[(db, optimized, n)]

        print(f"\n{db} | {n:,} records")

        for metric in metrics:
            before = a[metric]
            after = b[metric]

            reduction = (
                100 * (1 - after / before)
                if before else 0
            )

            print(
                f"{metric:28} "
                f"{before:12.4f} -> "
                f"{after:12.4f} | "
                f"{reduction:8.2f}% reduction"
            )

print("\nSUCCESS: All 150 profiling measurements processed.")
