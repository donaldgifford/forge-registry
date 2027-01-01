# rust/esp32 — full example vars file.
#
# Usage:
#   forge create rust/esp32 --registry-dir . \
#     --output-dir weather-station \
#     --var-file docs/examples/rust-esp32.forge-vars.hcl
#
# Then, in the generated project:
#   mise trust && mise install
#   just ci               # host workspace + firmware formatting
#   just firmware-build   # cross-compile; the first run downloads ESP-IDF
#
# The same file works for rust/std: it declares the same variables, and
# `crate_name` there defaults to `project_name`.

# ─── Required ────────────────────────────────────────────────────────

# Lowercase kebab-case (letters, digits, hyphens; starts with a letter).
project_name  = "weather-station"
project_owner = "donaldgifford"

project_description = "ESP32-C3 weather station firmware"

# Backstage catalog-info.yaml identity — all four are required.
project_component_type      = "service"
project_component_system    = "embedded"
project_component_lifecycle = "experimental"
project_component_owner     = "donaldgifford"

# ─── Optional (blueprint defaults shown) ─────────────────────────────

# One of: MIT, Apache-2.0, BSD-3-Clause, none. `none` omits the license
# field and marks the crates `publish = false`.
license = "Apache-2.0"

# The host-testable crate under crates/. The firmware crate is always
# `<project_name>-firmware`. In vars files this must be a literal; the
# blueprint default is "<project_name>-core".
crate_name = "weather-station-core"

# Minimum supported Rust version: `rust-version` in the root Cargo.toml,
# which the CI MSRV job reads. Independent of the dev toolchain pinned
# in mise.toml and of the firmware nightly in
# firmware/rust-toolchain.toml.
rust_msrv = "1.92"
