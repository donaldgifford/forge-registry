# Evidence

One record per experiment under [spikes](../../spikes/). A capability counts as
working only when a record here says so.

A record is a file named after its spike, such as `p00.md`. It states:

- the date and the revision of this repository
- the host, and the output of `blood --version`
- the commands that were run
- what was expected and what was observed
- what the spike did not cover

| Experiment | Status       | Record                                          |
| ---------- | ------------ | ----------------------------------------------- |
| P00        | Not recorded | Run `bash spikes/p00/run.sh` and write `p00.md` |

## Reruns

Spikes are rerun on every toolchain upgrade. A record keeps the compiler it was
first written against. Add a row here for each rerun, and note a change in
behaviour in the record.

| Date | Blood | Result | Changes |
| ---- | ----- | ------ | ------- |
