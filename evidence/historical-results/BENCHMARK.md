# EPrints LIST Cache Performance Benchmark

## Environment

- EPrints 3.5 development
- Base commit: 9fe22040bc0f6703993f5ac72aa27254ddc99ac0
- Ubuntu 24.04 LTS
- Perl 5.38.2
- MariaDB 10.11.14
- 2 logical CPUs, 7.8 GiB RAM
- InnoDB, autocommit enabled
- innodb_flush_log_at_trx_commit = 1
- max_allowed_packet = 16 MiB
- Batch size: 500
- Three repetitions per workload

## Results

| Records | Original (s) | Optimized (s) | Speedup | Time reduction |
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

## Validation

- 60/60 benchmark runs passed.
- 72/72 compatibility assertions passed.
- 24/24 failure-handling assertions passed.
- 27/27 regression assertions passed before optimization.
- 27/27 regression assertions passed after optimization.
- Integer and string identifiers verified.
- InnoDB and MyISAM verified.
- Record ordering and duplicate identifiers preserved.

## Limitations

- Measurements cover LIST cache insertion only.
- Oracle MySQL was not independently tested.
- PostgreSQL and Oracle implementations are unchanged.
- Automatic rollback and cleanup are not introduced.
- Unicode identifiers and unusually small packet limits
  were not independently tested.
