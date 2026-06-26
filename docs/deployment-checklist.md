# Deployment checklist

Use this checklist before putting `MedianOracle` on a network.

## Before compile

- [ ] Install solc 0.8.20 or newer.
- [ ] Run `bash scripts/compile.sh --check`.
- [ ] Confirm `MedianOracle.sol` has the SPDX header.

## Constructor arguments

- [ ] Choose `initialMin`.
- [ ] Choose `initialMax`.
- [ ] Confirm `initialMin <= initialMax`.
- [ ] Decide the admin address. The deployer becomes admin.

## After deploy

- [ ] Call `minValue()` and `maxValue()` to confirm bounds.
- [ ] Add reporters with `report` or the admin `batchReport`.
- [ ] Read `median()` with at least one active reporter.
- [ ] Test `setPaused(true)` and confirm new reports revert.
- [ ] Test `removeReporter` and confirm `reporterCount()` drops.
- [ ] Transfer admin with `transferAdmin` when the final owner is ready.

## Operational notes

- Keep the reporter count below `MAX_REPORTERS`.
- Re-check bounds before a reporting round.
- Keep deployment artifacts out of version control.
