# Changelog

All notable changes to this project are documented here. The format is
based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and
this project adheres to [Semantic Versioning](https://semver.org/).

## [0.3.0] - 2027-01-01

### Blueprint Changes

- *(blood/workspace)* Add the blood category and a workspace blueprint ([#49](https://github.com/donaldgifford/forge-registry/issues/49))

## [0.2.0] - 2026-12-05

### Features

- *(ci)* Add pr-semver-tag composite action ([#32](https://github.com/donaldgifford/forge-registry/issues/32))
- *(ci)* Gate blueprint changes on a version bump ([#33](https://github.com/donaldgifford/forge-registry/issues/33))
- *(ci)* Single-commit release flow, retire the changelog workflows ([#34](https://github.com/donaldgifford/forge-registry/issues/34))
- *(rust)* Port the just/mise project setup into rust/std and rust/esp32 ([#45](https://github.com/donaldgifford/forge-registry/issues/45))

### Bug Fixes

- *(ci)* Normalise dependabot's semver labels to patch ([#35](https://github.com/donaldgifford/forge-registry/issues/35))

### Documentation

- *(inv-0002)* CI enforcement of blueprint version bumps and registry sync ([#27](https://github.com/donaldgifford/forge-registry/issues/27))
- *(inv-0003)* Go/k8s scaffold audit with registry-source addendum ([#29](https://github.com/donaldgifford/forge-registry/issues/29))
- *(adr-0001)* Drop Forgejo as a render target, keep conditional rendering ([#31](https://github.com/donaldgifford/forge-registry/issues/31))
- Document the new PR to release lifecycle ([#36](https://github.com/donaldgifford/forge-registry/issues/36))

## [0.1.2] - 2026-08-19

### Bug Fixes

- Forgot to put a gitkeep in the dir ([#24](https://github.com/donaldgifford/forge-registry/issues/24))

## [0.1.1] - 2026-08-19

### Documentation

- *(impl-0003)* Mark Completed; refresh pins after the pass-2 squash merge ([#21](https://github.com/donaldgifford/forge-registry/issues/21))

### Miscellaneous Tasks

- Cleanup ([#22](https://github.com/donaldgifford/forge-registry/issues/22))
- Remove std/_defaults ([#23](https://github.com/donaldgifford/forge-registry/issues/23))

## [0.1.0] - 2026-08-19

### Blueprint Changes

- *(go/k8s)* Lockstep release train + fixes from first real-world use ([#17](https://github.com/donaldgifford/forge-registry/issues/17))

### Features

- Add forge-registry skill foundation and reference files (Phase 1)
- Add registry-list and registry-validate skills (Phase 2)
- Add blueprint-scaffold skill (Phase 3)
- Add mutation skills — update, add-template, bump-version (Phase 4)
- Add registry-review skill (Phase 5)
- Add rust defaults settings.json and update CLAUDE.md (Phase 6)
- *(go)* Add justfile, go/kubebuilder blueprint, docker integration, and cliff/release tooling ([#6](https://github.com/donaldgifford/forge-registry/issues/6))
- *(homelab)* Seed homelab/* category for IMPL-0005 monorepo split
- *(homelab)* Add homelab/go blueprint + flatten ${project_name}/ wrapper across registry ([#11](https://github.com/donaldgifford/forge-registry/issues/11))
- *(go)* Add go/k8s blueprint — Helm chart, k3d loop, registry-flagged release trains ([#15](https://github.com/donaldgifford/forge-registry/issues/15))
- Migrate all blueprints to forge v0.8 variable syntax (pass 1) ([#19](https://github.com/donaldgifford/forge-registry/issues/19))
- [**breaking**] Collapse the git-provider scalar cluster into one object variable (pass 2) ([#20](https://github.com/donaldgifford/forge-registry/issues/20))

### Bug Fixes

- Deps
- Resolve template variable mismatches and add missing YAML document start markers
- Complete v1→v2 template syntax migration ([#8](https://github.com/donaldgifford/forge-registry/issues/8))
- *(go)* Migrate justfile and cliff templates to HCL2 syntax ([#10](https://github.com/donaldgifford/forge-registry/issues/10))

### Documentation

- Add design doc and update docz indexes
- INV-0001 + IMPL-0003 — plan the registry-wide forge v0.8 migration ([#18](https://github.com/donaldgifford/forge-registry/issues/18))

### Miscellaneous Tasks

- Cleanup ([#13](https://github.com/donaldgifford/forge-registry/issues/13))
- *(docs)* Add examples/ with forge-vars.hcl var-file examples; refresh root README ([#16](https://github.com/donaldgifford/forge-registry/issues/16))

### Other

- Update ([#12](https://github.com/donaldgifford/forge-registry/issues/12))

