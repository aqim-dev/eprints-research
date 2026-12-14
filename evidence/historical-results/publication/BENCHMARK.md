# EPrints LIST Cache Performance Optimization

## Executive summary

This contribution replaces individual SQL INSERT statements
during MySQL-compatible LIST cache population with prepared
multi-row INSERT statements containing up to 500 records.

The optimization substantially reduces cache insertion time,
SQL statement count, database CPU consumption and measured
database-process storage writes, with minimal changes in
peak application memory.

## Motivation

This work was motivated by performance concerns encountered
while operating the University of Tetova's EPrints repository.
The university has used EPrints for approximately eight years.

We would like to thank the EPrints developers and maintainers
for providing and maintaining this open-source software.

## Source revisions

- Baseline: `9fe22040bc0f6703993f5ac72aa27254ddc99ac0`
- Optimized: `06c396f500597d3546816714feed845de2d1c30c`
- Batch size: 500 records

## Experimental environment

- GitHub Codespaces, Ubuntu 24.04 LTS
- 2 logical CPUs, Intel Xeon Platinum 8370C
- 7.8 GiB RAM
- Perl 5.38.2
- DBI 1.643, DBD::mysql 4.052
- MariaDB 10.11.14, native installation
- MySQL 8.4.13, Docker, TLS enabled
- MySQL container memory limit: 2 GiB
- InnoDB buffer pool: 128 MiB
- Autocommit enabled
- innodb_flush_log_at_trx_commit = 1
- max_allowed_packet = 16 MiB

Comparisons are made within each database engine.
The different deployment environments prevent a controlled
direct comparison between MariaDB and MySQL.

## Implementation

The original implementation executes one INSERT per record.
The optimized MySQL implementation groups records into
batches of up to 500 rows using parameterized statements.

Record positions, identifier values and duplicate IDs
are preserved during cache population.

Failed batch execution is explicitly checked.
Automatic transaction rollback and cache cleanup are
not introduced by this change.

## Benchmark results

Each value is the median of three repetitions.

### MariaDB 10.11.14

| Records | Original (s) | Optimized (s) | Speedup | Reduction |
|---:|---:|---:|---:|---:|
| 0 | 0.000074 | 0.000008 | 9.25x | 89.19% |
| 1 | 0.000655 | 0.000808 | 0.81x | -23.36% |
| 499 | 0.168977 | 0.002248 | 75.17x | 98.67% |
| 500 | 0.187727 | 0.002189 | 85.76x | 98.83% |
| 501 | 0.175838 | 0.002692 | 65.32x | 98.47% |
| 1,000 | 0.360727 | 0.006499 | 55.51x | 98.20% |
| 2,834 | 1.038502 | 0.017147 | 60.56x | 98.35% |
| 10,000 | 3.619801 | 0.054400 | 66.54x | 98.50% |
| 50,000 | 16.999873 | 0.255400 | 66.56x | 98.50% |
| 100,000 | 33.620367 | 0.607897 | 55.31x | 98.19% |

### MySQL 8.4.13

| Records | Original (s) | Optimized (s) | Speedup | Reduction |
|---:|---:|---:|---:|---:|
| 0 | 0.000109 | 0.000008 | 13.63x | 92.66% |
| 1 | 0.002012 | 0.001726 | 1.17x | 14.21% |
| 499 | 0.762387 | 0.005768 | 132.18x | 99.24% |
| 500 | 0.734679 | 0.005893 | 124.67x | 99.20% |
| 501 | 0.700800 | 0.006991 | 100.24x | 99.00% |
| 1,000 | 1.367753 | 0.013473 | 101.52x | 99.01% |
| 2,834 | 3.917200 | 0.037074 | 105.66x | 99.05% |
| 10,000 | 13.617709 | 0.202428 | 67.27x | 98.51% |
| 50,000 | 62.637162 | 1.060386 | 59.07x | 98.31% |
| 100,000 | 129.068769 | 1.409597 | 91.56x | 98.91% |

![Execution time](graphs/01_execution_time.png)

![Speedup](graphs/02_speedup.png)

## Batch-size sensitivity

Eight batch sizes were evaluated:
1, 10, 50, 100, 250, 500, 1000 and 2000.

Four workloads were tested with five repetitions
per batch size and database engine.

Larger batches can improve performance further.
A batch size of 500 was retained as a conservative
balance between execution time, statement size
and parameter count.

The experimental batch size of one is not identical
to the original implementation.

![Batch-size comparison](graphs/03_batch_size.png)

## Resource profiling

Five repetitions were collected for each combination
of database, workload and profiling configuration.

The following tables compare the original implementation
with the committed 500-row batch implementation.

### mariadb: 2,834 records

| Metric | Original | Optimized | Reduction |
|---|---:|---:|---:|
| Insertion time (s) | 1.1518 | 0.0195 | 98.31% |
| Database CPU time (s) | 0.2700 | 0.0100 | 96.30% |
| Application CPU time (s) | 0.7800 | 0.7000 | 10.26% |
| Database writes (MiB) | 11.7266 | 0.3203 | 97.27% |
| Peak application RSS (MiB) | 132.3477 | 132.3633 | -0.01% |
| INSERT statements | 2834.0000 | 6.0000 | 99.79% |

### mariadb: 10,000 records

| Metric | Original | Optimized | Reduction |
|---|---:|---:|---:|
| Insertion time (s) | 3.2354 | 0.0678 | 97.90% |
| Database CPU time (s) | 0.9200 | 0.0300 | 96.74% |
| Application CPU time (s) | 0.9200 | 0.7500 | 18.48% |
| Database writes (MiB) | 41.1055 | 0.7578 | 98.16% |
| Peak application RSS (MiB) | 135.1836 | 134.9297 | 0.19% |
| INSERT statements | 10000.0000 | 20.0000 | 99.80% |

### mariadb: 100,000 records

| Metric | Original | Optimized | Reduction |
|---|---:|---:|---:|
| Insertion time (s) | 33.2458 | 0.5000 | 98.50% |
| Database CPU time (s) | 9.3600 | 0.2800 | 97.01% |
| Application CPU time (s) | 3.1800 | 0.8800 | 72.33% |
| Database writes (MiB) | 410.3789 | 6.5586 | 98.40% |
| Peak application RSS (MiB) | 167.3555 | 167.5195 | -0.10% |
| INSERT statements | 100000.0000 | 200.0000 | 99.80% |

### mysql84: 2,834 records

| Metric | Original | Optimized | Reduction |
|---|---:|---:|---:|
| Insertion time (s) | 4.0790 | 0.0393 | 99.04% |
| Database CPU time (s) | 0.8300 | 0.0400 | 95.18% |
| Application CPU time (s) | 0.8400 | 0.7200 | 14.29% |
| Database writes (MiB) | 37.1523 | 1.2109 | 96.74% |
| Peak application RSS (MiB) | 133.9023 | 134.2422 | -0.25% |
| INSERT statements | 2834.0000 | 6.0000 | 99.79% |

### mysql84: 10,000 records

| Metric | Original | Optimized | Reduction |
|---|---:|---:|---:|
| Insertion time (s) | 13.9157 | 0.1318 | 99.05% |
| Database CPU time (s) | 2.9300 | 0.0800 | 97.27% |
| Application CPU time (s) | 1.1900 | 0.7300 | 38.66% |
| Database writes (MiB) | 118.4609 | 2.1758 | 98.16% |
| Peak application RSS (MiB) | 136.7617 | 136.6992 | 0.05% |
| INSERT statements | 10000.0000 | 20.0000 | 99.80% |

### mysql84: 100,000 records

| Metric | Original | Optimized | Reduction |
|---|---:|---:|---:|
| Insertion time (s) | 133.6067 | 1.3957 | 98.96% |
| Database CPU time (s) | 27.7600 | 0.6200 | 97.77% |
| Application CPU time (s) | 5.3800 | 0.9200 | 82.90% |
| Database writes (MiB) | 1062.7031 | 32.9766 | 96.90% |
| Peak application RSS (MiB) | 168.9883 | 169.3633 | -0.22% |
| INSERT statements | 100000.0000 | 200.0000 | 99.80% |

![CPU consumption](graphs/04_cpu_consumption.png)

![Storage writes](graphs/05_storage_writes.png)

![Memory consumption](graphs/06_memory_consumption.png)

## Validation

| Validation category | MariaDB | MySQL | Total |
|---|---:|---:|---:|
| Original and optimized benchmark runs | 60 | 60 | 120 |
| Compatibility assertions | 72 | 72 | 144 |
| Failure-handling assertions | 24 | 24 | 48 |
| Regression assertions, before and after | 54 | 54 | 108 |
| Corrected Unicode assertions, before and after | 200 | 200 | 400 |
| Batch-size measurements | 160 | 160 | 320 |
| Resource-profiling measurements | 75 | 75 | 150 |

All checks and measurements listed above passed.
These are mixed assertions and measurements, not
independent unit tests.

Compatibility coverage includes integer and string
identifiers, InnoDB and MyISAM, empty lists, batch
boundaries, record ordering and duplicate IDs.

## Limitations

- Measurements concern LIST cache insertion, not
  end-to-end login or general page loading.
- Older hardware benefits have not been directly measured.
- Concurrent production workloads were not benchmarked.
- Single-record MariaDB insertion was slower in the
  initial microbenchmark; the absolute difference was small.
- Database CPU measurements include background activity
  within the measurement window.
- Database CPU counters have approximately 10 ms resolution.
- Storage writes are process-level observations, not
  physical SSD writes or SSD endurance measurements.
- Delayed writes may occur outside the measurement window.
- Peak application RSS is not total server memory.
- Unusually small SQL packet limits were not tested.
- An underlying encoding issue with certain unflagged
  Perl strings remains outside the scope of this change.
- PostgreSQL and Oracle implementations are unchanged.

## Conclusion

Batched LIST cache population substantially improves
the measured insertion workloads on MariaDB and MySQL.
It reduces database resource consumption without a
substantial increase in measured application memory.

The results support adopting the proposed optimization
for the tested MySQL-compatible cache population path.
