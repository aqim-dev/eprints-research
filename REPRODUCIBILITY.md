# Research Reproducibility

## 1. Source versions

Upstream repository:
https://github.com/eprints/eprints3.5

Baseline commit:
9fe22040bc0f6703993f5ac72aa27254ddc99ac0

Optimized commit:
06c396f500597d3546816714feed845de2d1c30c

Source patches and SHA-256 checksums are available in:

findings/01-cache-performance/source/

## 2. Experimental environment

| Component | Version or specification |
|---|---|
| Operating system | Ubuntu 24.04.5 |
| Environment | GitHub Codespaces |
| Processor | Intel Xeon Platinum 8370C |
| Logical CPUs | 2 |
| Available system RAM | Approximately 7.8 GiB |
| Perl | 5.38.2 |
| DBI | 1.643 |
| DBD::mysql | 4.052 |
| MariaDB | 10.11.14 |
| MySQL | 8.4.13 |
| NYTProf | 6.14 |
| Matplotlib | 3.11.2 |

MariaDB was installed locally.

MySQL was operated in a Docker container with verified
TLS connectivity and a 2 GiB memory limit.

Both databases used:

- InnoDB for the primary performance measurements.
- Autocommit enabled.
- innodb_flush_log_at_trx_commit = 1.
- 128 MiB InnoDB buffer pool.
- 16 MiB maximum packet size.
- utf8mb4_general_ci collation.

MyISAM was additionally included in compatibility testing.

Database comparisons should primarily be made between
implementations within the same database environment.

## 3. Benchmark workloads

The primary cache benchmark tested the following
record counts:

0, 1, 499, 500, 501, 1000, 2834, 10000, 50000, 100000.

Each workload was measured three times per implementation
and database.

The batch-size investigation evaluated:

1, 10, 50, 100, 250, 500, 1000, 2000.

Batch-size measurements used five repetitions per
configuration and workload.

The committed implementation uses 500 records per batch.

## 4. Available benchmark scripts

Scripts are located in:

findings/01-cache-performance/scripts/

| Script | Purpose |
|---|---|
| benchmark_cache.pl | Primary cache performance comparison |
| benchmark_batch_size.pl | Batch-size sensitivity analysis |
| test_compatibility.pl | Functional compatibility validation |
| test_failure.pl | Database insertion failure handling |
| test_unicode_decoded.pl | Corrected Unicode validation |
| profiling/profile_cache.pl | Resource and timing measurements |
| profiling/db_snapshot.py | Database process resource snapshots |
| profiling/run_profiling.py | Automated profiling controller |

The historical evidence directory also contains
intermediate scripts and experimental implementations.

## 5. Reproducing database experiments

Use a disposable EPrints installation and synthetic data.

The original experiments used separate repositories:

- epbench for MariaDB.
- epbench84 for MySQL.

Configure equivalent database settings before running
the benchmark scripts.

Review repository identifiers, filesystem paths,
database process IDs and TLS configuration before use.

Some historical scripts contain environment-specific
paths and require adaptation.

The profiling controller temporarily replaces source
files to compare implementations. Use a clean,
disposable source checkout.

Do not execute these experiments against a production
repository.

## 6. Regenerating graphs and reports

From the research repository root:

    cd findings/01-cache-performance
    python3 -m venv .venv
    source .venv/bin/activate
    pip install matplotlib==3.11.2
    python scripts/generate_performance_graphs.py
    python scripts/generate_resource_graphs.py
    python scripts/generate_report.py

These commands use existing measurements.

No database connection or additional benchmark execution
is required to regenerate the publication graphs.

## 7. Raw measurements

The organized measurement files are available under:

findings/01-cache-performance/data/

Additional historical measurements are preserved under:

evidence/historical-results/

NYTProf summaries and JSON measurements are available under:

evidence/profiling/nytprof/

## 8. Validation and interpretation

The experiments verify cache record counts, record order,
SQL execution counts, compatibility and failure handling.

Initial Unicode tests contained comparison errors.
The corrected decoded-Unicode tests supersede those results.

The duplicate retrieval correction remains experimental.

Combined regression results must not be attributed to
a single correction when multiple changes were active.

## 9. Limitations

Resource measurements include operating-system and
database-process measurement limitations.

Storage writes can be delayed by database and operating
system buffering.

The experiments do not establish production concurrency
performance or end-to-end login improvements.

## 10. Evidence preservation

Historical and superseded results are retained for
transparency.

Sensitive configuration files, authentication artifacts
and some profiling artifacts are withheld pending review.

The original research evidence remains preserved
outside the publication repository.

## 11. Verified publication reproducibility

The packaged graph and report generation scripts were
successfully executed in an independent temporary directory.

All 590 packaged performance and profiling measurements
were processed successfully.

Both generated summary CSV files and the benchmark
report were byte-for-byte identical to the originals.

All six graphs were regenerated in PNG and SVG formats.

See evidence/reproducibility/verification.txt.
