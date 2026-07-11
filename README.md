# median-oracle

A small Solidity oracle that collects bounded integer reports and returns the median. Reporter storage uses a mapping plus a compact address list, so removals do not scan the full set.

## Quick start

```sh
git clone https://github.com/immys123/median-oracle.git
cd median-oracle
bash scripts/compile.sh --check
```

The check target compiles `MedianOracle.sol` with solc and exits without writing artifacts.

## Contract surface

```solidity
function report(uint256 value) external;
function median() external view returns (uint256);
```

`report` accepts values inside the admin-defined bounds. `median` returns the middle value, or the rounded-down average of the two middle values when the reporter count is even.

## Compile flags

| Flag | Default | Purpose |
| --- | --- | --- |
| `--out DIR` | `build` | Directory for `--bin` and `--abi` artifacts. |
| `--solc PATH` | `solc` | Compiler binary to run. |
| `--check` | off | Compile to stdout and skip artifact output. |
| `--help` | off | Print usage and exit. |

| Variable | Default | Purpose |
| --- | --- | --- |
| `SOLC_BIN` | `solc` | Compiler used when `--solc` is omitted. |

| Exit code | Meaning |
| --- | --- |
| `0` | Compile or check finished. |
| `2` | Unknown or incomplete flag. |
| `127` | `solc` was not found. |

## Sample run

```sh
$ bash scripts/compile.sh --check
solc, the solidity compiler commandline interface
Version: 0.8.20
syntax check passed
```

## Tests and checks

```sh
bash scripts/compile.sh --check
```

The repository has no external test framework. The check command is the CI gate, and the contract keeps its reporter cap at 64 so median sorting stays bounded.

## Notes

- Bounds are inclusive and can be changed only by the admin.
- A zero report is valid, so `_hasReport` tracks active reporters.
- `batchReport` is an admin helper for initializing several reporters.
- See `docs/gas-storage-notes.md` and `docs/deployment-checklist.md`.
