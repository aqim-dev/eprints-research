# Finding 03 — LIST cache ordering

Status: Correction implemented and validated.

## Problem

After an explicitly ordered LIST cache is created,
the original in-memory IDs remain populated.

Subsequent retrieval can therefore return the original
ID order instead of the newly ordered cache.

## Correction

Clear the stale in-memory IDs after assigning the
new ordered cache ID.

## Validation

Ascending and descending ordering were tested on
MariaDB and MySQL.

The MariaDB regression suite improved from 40/55
to 53/55 passing assertions with the ordering fix alone.

The remaining two failures concern duplicate object
retrieval, investigated separately in Finding 04.

With both corrections applied, all 55 assertions
passed on each tested database.

The combined result must not be attributed solely
to the ordering correction.

## Source contribution

https://github.com/aqim-dev/eprints3.5/tree/fix/list-ordering

Commit: 7435cff9
