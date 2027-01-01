# Spikes

One directory per experiment. A spike asks one question about Blood or the
platform and uses as little of this project's package structure as it can, so a
failure points at the toolchain and not at a package design.

Each spike has a `run.sh`, run through `bash`, that prints one
`RESULT Pnn PASS|FAIL|BLOCKED` line and exits non-zero on failure.
`just test-spikes` runs them all. Spikes stay after the packages that depend on
their answer pass. They are rerun on every compiler upgrade.

| Spike       | Question                                                                      |
| ----------- | ----------------------------------------------------------------------------- |
| [p00](p00/) | Does the pinned toolchain build, test and run a workspace the same way twice? |

To add a spike:

1. Create `spikes/pNN/` with a `README.md` and a `run.sh`.
2. If it has its own `workspace.blood` or `package.blood`, add the directory to
   `blood_roots` in the `justfile`, so `just blood` checks and lints it.
3. Record the result under [docs/evidence](../docs/evidence/).
