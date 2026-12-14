# Finding 05 — Unicode handling

Status: Investigation completed; underlying issue unresolved.

## Initial observation

Initial Unicode validation produced failures in both
the original and optimized implementations.

Some failures resulted from comparing raw database bytes
against decoded Perl character strings.

## Corrected validation

After explicitly decoding returned UTF-8 bytes,
all 100 assertions passed for each implementation
on each tested database.

This represents 400 successful corrected assertions.

The initial test results are retained for transparency,
but are superseded by the corrected validation.

## Separate encoding issue

Direct internal cache insertion with certain unflagged
Perl strings can produce invalid UTF-8 input.

The original implementation can continue after an
unsuccessful INSERT, whereas the batched implementation
explicitly detects execution failure.

This issue predates the cache optimization.

Its impact on normal application workflows has not
been established.

No encoding correction is proposed at this stage.

## Research notes

https://github.com/aqim-dev/eprints3.5/tree/research/remaining-fixes

Research documentation commit: ec3f7173
