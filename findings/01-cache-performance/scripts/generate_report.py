import csv
from pathlib import Path

P = Path(__file__).resolve().parents[1]

def read(name):
    with (P / "data" / name).open() as f:
        return list(csv.DictReader(f))

performance = read("performance_summary.csv")
resources = read("resource_summary.csv")

lines = [
    "# EPrints LIST Cache Performance Optimization",
    "",
    "## Executive summary",
    "",
    "This contribution replaces individual SQL INSERT statements",
    "during MySQL-compatible LIST cache population with prepared",
    "multi-row INSERT statements containing up to 500 records.",
    "",
    "The optimization substantially reduces cache insertion time,",
    "SQL statement count, database CPU consumption and measured",
    "database-process storage writes, with minimal changes in",
    "peak application memory.",
    "",
    "## Motivation",
    "",
    "This work was motivated by performance concerns encountered",
    "while operating the University of Tetova's EPrints repository.",
    "The university has used EPrints for approximately eight years.",
    "",
    "We would like to thank the EPrints developers and maintainers",
    "for providing and maintaining this open-source software.",
    "",
    "## Source revisions",
    "",
    "- Baseline: `9fe22040bc0f6703993f5ac72aa27254ddc99ac0`",
    "- Optimized: `06c396f500597d3546816714feed845de2d1c30c`",
    "- Batch size: 500 records",
    "",
    "## Experimental environment",
    "",
    "- GitHub Codespaces, Ubuntu 24.04 LTS",
    "- 2 logical CPUs, Intel Xeon Platinum 8370C",
    "- 7.8 GiB RAM",
    "- Perl 5.38.2",
    "- DBI 1.643, DBD::mysql 4.052",
    "- MariaDB 10.11.14, native installation",
    "- MySQL 8.4.13, Docker, TLS enabled",
    "- MySQL container memory limit: 2 GiB",
    "- InnoDB buffer pool: 128 MiB",
    "- Autocommit enabled",
    "- innodb_flush_log_at_trx_commit = 1",
    "- max_allowed_packet = 16 MiB",
    "",
    "Comparisons are made within each database engine.",
    "The different deployment environments prevent a controlled",
    "direct comparison between MariaDB and MySQL.",
    "",
    "## Implementation",
    "",
    "The original implementation executes one INSERT per record.",
    "The optimized MySQL implementation groups records into",
    "batches of up to 500 rows using parameterized statements.",
    "",
    "Record positions, identifier values and duplicate IDs",
    "are preserved during cache population.",
    "",
    "Failed batch execution is explicitly checked.",
    "Automatic transaction rollback and cache cleanup are",
    "not introduced by this change.",
    "",
    "## Benchmark results",
    "",
    "Each value is the median of three repetitions.",
    "",
]

for db in sorted({r["database"] for r in performance}):
    lines += [
        f"### {db}",
        "",
        "| Records | Original (s) | Optimized (s) | Speedup | Reduction |",
        "|---:|---:|---:|---:|---:|",
    ]

    for r in performance:
        if r["database"] != db:
            continue

        lines.append(
            f'| {int(r["records"]):,} '
            f'| {float(r["original_seconds"]):.6f} '
            f'| {float(r["optimized_seconds"]):.6f} '
            f'| {float(r["speedup"]):.2f}x '
            f'| {float(r["time_reduction_percent"]):.2f}% |'
        )

    lines.append("")

lines += [
    "![Execution time](graphs/01_execution_time.png)",
    "",
    "![Speedup](graphs/02_speedup.png)",
    "",
    "## Batch-size sensitivity",
    "",
    "Eight batch sizes were evaluated:",
    "1, 10, 50, 100, 250, 500, 1000 and 2000.",
    "",
    "Four workloads were tested with five repetitions",
    "per batch size and database engine.",
    "",
    "Larger batches can improve performance further.",
    "A batch size of 500 was retained as a conservative",
    "balance between execution time, statement size",
    "and parameter count.",
    "",
    "The experimental batch size of one is not identical",
    "to the original implementation.",
    "",
    "![Batch-size comparison](graphs/03_batch_size.png)",
    "",
    "## Resource profiling",
    "",
    "Five repetitions were collected for each combination",
    "of database, workload and profiling configuration.",
    "",
    "The following tables compare the original implementation",
    "with the committed 500-row batch implementation.",
    "",
]

lookup = {
    (r["database"], r["configuration"], int(r["records"])): r
    for r in resources
}

metrics = [
    ("elapsed_seconds", "Insertion time (s)"),
    ("database_cpu_seconds", "Database CPU time (s)"),
    ("application_cpu_seconds", "Application CPU time (s)"),
    ("storage_write_mib", "Database writes (MiB)"),
    ("application_peak_rss_mib", "Peak application RSS (MiB)"),
    ("insert_statements", "INSERT statements"),
]

for db in sorted({r["database"] for r in resources}):
    for n in (2834, 10000, 100000):
        a = lookup[(db, "baseline", n)]
        b = lookup[(db, "500", n)]

        lines += [
            f"### {db}: {n:,} records",
            "",
            "| Metric | Original | Optimized | Reduction |",
            "|---|---:|---:|---:|",
        ]

        for key, label in metrics:
            before = float(a[key])
            after = float(b[key])
            change = (
                f"{100 * (1 - after / before):.2f}%"
                if before else "N/A"
            )

            lines.append(
                f"| {label} | {before:.4f} "
                f"| {after:.4f} | {change} |"
            )

        lines.append("")

lines += [
    "![CPU consumption](graphs/04_cpu_consumption.png)",
    "",
    "![Storage writes](graphs/05_storage_writes.png)",
    "",
    "![Memory consumption](graphs/06_memory_consumption.png)",
    "",
    "## Validation",
    "",
    "| Validation category | MariaDB | MySQL | Total |",
    "|---|---:|---:|---:|",
    "| Original and optimized benchmark runs | 60 | 60 | 120 |",
    "| Compatibility assertions | 72 | 72 | 144 |",
    "| Failure-handling assertions | 24 | 24 | 48 |",
    "| Regression assertions, before and after | 54 | 54 | 108 |",
    "| Corrected Unicode assertions, before and after | 200 | 200 | 400 |",
    "| Batch-size measurements | 160 | 160 | 320 |",
    "| Resource-profiling measurements | 75 | 75 | 150 |",
    "",
    "All checks and measurements listed above passed.",
    "These are mixed assertions and measurements, not",
    "independent unit tests.",
    "",
    "Compatibility coverage includes integer and string",
    "identifiers, InnoDB and MyISAM, empty lists, batch",
    "boundaries, record ordering and duplicate IDs.",
    "",
    "## Limitations",
    "",
    "- Measurements concern LIST cache insertion, not",
    "  end-to-end login or general page loading.",
    "- Older hardware benefits have not been directly measured.",
    "- Concurrent production workloads were not benchmarked.",
    "- Single-record MariaDB insertion was slower in the",
    "  initial microbenchmark; the absolute difference was small.",
    "- Database CPU measurements include background activity",
    "  within the measurement window.",
    "- Database CPU counters have approximately 10 ms resolution.",
    "- Storage writes are process-level observations, not",
    "  physical SSD writes or SSD endurance measurements.",
    "- Delayed writes may occur outside the measurement window.",
    "- Peak application RSS is not total server memory.",
    "- Unusually small SQL packet limits were not tested.",
    "- An underlying encoding issue with certain unflagged",
    "  Perl strings remains outside the scope of this change.",
    "- PostgreSQL and Oracle implementations are unchanged.",
    "",
    "## Conclusion",
    "",
    "Batched LIST cache population substantially improves",
    "the measured insertion workloads on MariaDB and MySQL.",
    "It reduces database resource consumption without a",
    "substantial increase in measured application memory.",
    "",
    "The results support adopting the proposed optimization",
    "for the tested MySQL-compatible cache population path.",
    "",
]

output = P / "BENCHMARK.md"
output.write_text("\n".join(lines), encoding="utf-8")

print("Created:", output)
print("Report lines:", len(lines))
