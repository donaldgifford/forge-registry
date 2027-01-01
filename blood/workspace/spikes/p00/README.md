# P00 • Toolchain baseline

Run `bash run.sh`, or `just test-spikes` from the repository root. It needs the
pinned `blood`, a C compiler and `jq`.

`ws/` is a two-member workspace: `app` prints a string it gets from `helper`.
The runner copies it twice, builds each copy from an empty compiler database,
and expects the same test counts, output and binary hash from both, in the
development and release profiles.

Negative controls:

- A dependency named `missing` must fail `blood check`.
- An inverted assertion must fail `blood test`.
- A use of `helper` with no declared dependency must fail `blood check`, and
  must fail `tools/depcheck/depcheck.sh` when nothing is allowed.
- `app` copied out of the workspace must fail to find `helper`.

This is the first spike to rerun after a Blood upgrade. If it fails, the
toolchain is the problem and not this project's code.
