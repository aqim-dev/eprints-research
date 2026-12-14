# EPrints Research and Performance Investigation

Independent research conducted by UNIKAN, a development
group at the University of Tetova, North Macedonia.

## Background and motivation

The University of Tetova has used EPrints for approximately
eight years as its institutional research repository.

Our investigation began after observing performance
limitations in our institutional deployment, particularly
during user-facing operations such as login.

We investigated the EPrints source code to identify
potential performance improvements and functional issues,
with particular interest in reducing database overhead
and unnecessary resource consumption.

Although login performance motivated this investigation,
the measured improvements concern specific internal
operations rather than end-to-end login latency.

## Research findings

| Finding | Description | Status |
|---|---|---|
| [01](findings/01-cache-performance/BENCHMARK.md) | Batch insertion of LIST cache records | Validated correction |
| [02](findings/02-toolbox-search/) | Toolbox search failure | Validated correction |
| [03](findings/03-list-ordering/) | Incorrect LIST cache ordering | Validated correction |
| [04](findings/04-duplicate-retrieval/) | Duplicate object retrieval | Experimental correction |
| [05](findings/05-unicode-handling/) | Unicode encoding and validation | Unresolved investigation |

## Performance highlights

The proposed cache insertion optimization replaces
individual INSERT executions with multi-row batches.

At 100,000 cache records:

| Database | Original median | Optimized median | Speedup |
|---|---:|---:|---:|
| MariaDB 10.11.14 | 33.620 s | 0.608 s | 55.31x |
| MySQL 8.4.13 | 129.069 s | 1.410 s | 91.56x |

The broader profiling investigation also observed:

- 97.90–99.05% reduction in cache insertion time.
- 95.18–97.77% reduction in measured database CPU time.
- 96.74–98.40% reduction in measured storage write bytes.
- Whole-process peak memory changes within 0.26%.

These profiling ranges describe six tested database and
workload combinations and are not universal guarantees.

The committed implementation uses batches of 500 records.

## Benchmark visualizations

### Execution time

![Execution time](findings/01-cache-performance/graphs/01_execution_time.png)

### Speedup

![Speedup](findings/01-cache-performance/graphs/02_speedup.png)

### Batch size evaluation

![Batch size](findings/01-cache-performance/graphs/03_batch_size.png)

### CPU consumption

![CPU consumption](findings/01-cache-performance/graphs/04_cpu_consumption.png)

### Storage writes

![Storage writes](findings/01-cache-performance/graphs/05_storage_writes.png)

### Memory consumption

![Memory consumption](findings/01-cache-performance/graphs/06_memory_consumption.png)

## Research methodology

The investigation includes:

- Original and optimized implementation comparisons.
- MariaDB and MySQL compatibility testing.
- Batch size sensitivity analysis.
- CPU, memory and storage-write measurements.
- Function-level and line-level profiling.
- Functional regression testing.
- Failure-handling validation.
- Unicode round-trip validation.
- Duplicate retrieval and metadata independence testing.

All experiments were conducted in an isolated development
environment using synthetic research records.

No production repository data was required.

## Source contributions

The proposed changes are maintained in independent branches:

- [Cache performance](https://github.com/aqim-dev/eprints3.5/tree/performance/batch-cache-inserts)
- [Toolbox search](https://github.com/aqim-dev/eprints3.5/tree/fix/toolbox-search)
- [LIST ordering](https://github.com/aqim-dev/eprints3.5/tree/fix/list-ordering)
- [Experimental investigations](https://github.com/aqim-dev/eprints3.5/tree/research/remaining-fixes)

Upstream project:

https://github.com/eprints/eprints3.5

These contributions are independent proposals and have
not yet been accepted into the upstream project.

## Research evidence

The findings directory contains organized reports,
benchmark scripts, raw measurements and validation results.

The evidence directory preserves additional historical
research material, including unsuccessful experiments
and superseded results.

Certain files are withheld pending security and
redistribution review. Original evidence is preserved
outside this repository.

## Limitations

The results describe the tested environment and workloads.

This investigation does not establish:

- Equivalent improvements in end-to-end login latency.
- Performance under concurrent production workloads.
- Performance on specific older hardware.
- Long-term reductions in storage-device wear.
- Universal compatibility across all EPrints deployments.

Reducing unnecessary database operations may benefit
resource-constrained deployments, but this remains
a hypothesis requiring further application-level evidence.

## Acknowledgments

We would like to express our gratitude to the EPrints
developers, maintainers and open-source community.

Their continued work in providing free and open-source
repository software has supported our university's
research infrastructure for approximately eight years.

We hope that sharing our findings, source contributions
and reproducibility evidence can contribute to the
continued improvement of EPrints and benefit other
institutions using the platform.

## Licensing

EPrints-derived source material remains subject to its
applicable upstream licensing and copyright notices.

Copies of the upstream LGPL v3 and GPL v3 license texts
are provided in the licenses directory.

Licensing of independently authored research material
will be finalized before public release.

---

UNIKAN

University of Tetova, North Macedonia

December 2026

## Research licensing

See [LICENSE.md](LICENSE.md) for the licensing policy
covering original research software, documentation,
benchmark datasets and upstream EPrints material.
