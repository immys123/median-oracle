# Gas and storage notes

This note explains the storage layout in `MedianOracle.sol` for reviewers who are learning Solidity.

## Reporter storage

- `_reports` stores the latest value for each reporter.
- `_hasReport` marks active reporters because `0` is a valid report.
- `_reporterIndex` stores a 1-based position in `_reporters`.
- `_reporters` keeps the active set compact for median reads.

## Why the index is 1-based

Solidity mappings return zero for missing keys. A 1-based index lets `removeReporter` tell missing reporters apart from the first reporter. Removal swaps the last reporter into the removed slot, updates the moved index, and then pops the array.

## Median cost

`median()` copies active values into memory and runs insertion sort. The reporter cap is 64, so the quadratic sort is bounded. Reads are free when called from an off-chain client, but an on-chain caller pays gas for the copy and sort.

## Bounds and zero

Bounds are inclusive. A value of zero is valid when `minValue` is zero. The separate `_hasReport` flag prevents zero from being mistaken for an absent reporter.

## Batch helper

`batchReport` is admin-only and writes several reports in one transaction. It still applies the same bounds and reporter cap checks as `report`.

## Edge cases

- One reporter returns that reporter value.
- Two reporters return the lower value plus half the difference.
- An empty reporter set reverts with `NoReports`.
