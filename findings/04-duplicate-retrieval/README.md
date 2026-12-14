# Finding 04 — Duplicate object retrieval

Status: Experimental correction; further review required.

## Problem

Database::get_dataobjs maps each requested ID to a single
array position. Repeated IDs overwrite earlier positions
in this lookup, causing duplicate occurrences to be lost.

## Experimental correction

Restore duplicate occurrences in their original positions
using independent deep copies of the retrieved data.

## Functional validation

On each tested database:

- Original duplicate retrieval: 10/20 assertions passed.
- Corrected duplicate retrieval: 20/20 passed.
- Metadata independence: 50/50 passed.
- Combined LIST regression suite: 55/55 passed.

## Performance evaluation

720 latency measurements and 60 SQL query-count
measurements were collected per database.

No additional SQL queries were observed in the tested
query-count workloads.

Median retrieval latency in milliseconds:

| Workload | MariaDB original | MariaDB fixed | MySQL original | MySQL fixed |
|---|---:|---:|---:|---:|
| Single | 5.1590 | 5.1980 | 9.7604 | 9.9787 |
| Unique 5 | 5.6695 | 6.0740 | 10.9810 | 11.2214 |
| Unique 10 | 6.7971 | 7.1031 | 12.3310 | 12.3174 |
| Duplicate 10 | 6.0655 | 6.5460 | 11.6380 | 12.0546 |
| Duplicate 100 | 9.4115 | 15.3664 | 15.8571 | 21.8650 |
| Duplicate 500 | 21.4680 | 54.3624 | 31.7605 | 66.6500 |

Duplicate-heavy workloads are not equal-work comparisons:
the corrected implementation returns all requested
occurrences, while the original returns fewer objects.

Timing variability prevents firm conclusions about small
performance changes in unique-ID workloads.

## Open questions

The intended duplicate-preservation contract requires
maintainer confirmation. The cost of deep copying also
requires consideration before adoption.

## Experimental source

https://github.com/aqim-dev/eprints3.5/tree/research/remaining-fixes

Commit: 9a1b22c1
