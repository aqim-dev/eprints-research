# Finding 02 — Toolbox search failure

Status: Correction implemented and validated.

## Problem

The idSearchEprints and xmlSearchEprints Toolbox commands
fail because Search::Condition::process receives a positional
session argument instead of the required named arguments.

An undefined ordering parameter also generates a warning.

## Correction

Pass the session and dataset as named arguments and handle
undefined ordering parameters explicitly.

## Validation

Both commands were tested with six search conditions:

- All records
- Empty ordering parameter
- Archived records
- Buffer records
- Inbox records
- Empty result set

Results: 12/12 functional checks passed on each database,
MariaDB 10.11.14 and MySQL 8.4.13.

## Source contribution

https://github.com/aqim-dev/eprints3.5/tree/fix/toolbox-search

Commit: d311d875
