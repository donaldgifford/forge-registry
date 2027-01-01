name        = "blood-workspace"
description = "Blood workspace: packages under pkg/, an example program, and a test gate"
version     = "0.1.0"
tags        = ["blood", "workspace"]

variable "project_name" {
  description = "Name of the project"
  type        = string
  required    = true

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.project_name))
    error_message = "project_name must be lowercase kebab-case (letters, digits, hyphens; starts with a letter)."
  }
}

variable "project_owner" {
  description = "Owner of the project"
  type        = string
  required    = true

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]*$", var.project_owner))
    error_message = "project_owner must be lowercase kebab-case (letters, digits, hyphens; starts with a letter)."
  }
}

variable "project_description" {
  description = "Description of the project"
  type        = string
  required    = true
}

variable "license" {
  description = "License type"
  type        = string
  default     = "Apache-2.0"

  validation {
    condition     = contains(["MIT", "Apache-2.0", "BSD-3-Clause", "none"], var.license)
    error_message = "license must be one of: MIT, Apache-2.0, BSD-3-Clause, none."
  }
}

# A Blood package name is also its namespace and its directory, so it
# cannot carry the hyphens a project name may have. Default expressions
# have no string functions (forge exposes replace() and snakeCase() to
# templates only), so the default is the project name as it stands and
# a hyphenated project has to set this variable. The names refused
# below are packages the blueprint itself creates.
variable "package_name" {
  description = "Name of the first package (pkg/<package_name>), which is also its namespace"
  type        = string
  default     = project_name

  validation {
    condition     = can(regex("^[a-z][a-z0-9_]*$", var.package_name))
    error_message = "package_name must be lowercase snake_case (letters, digits, underscores; starts with a letter). It defaults to project_name, so set it when project_name has hyphens."
  }

  validation {
    condition     = !contains(["demo", "consumer", "c_abi", "std"], var.package_name)
    error_message = "package_name must not be demo, consumer, c_abi or std: the blueprint or Blood already uses those names."
  }
}

# The only place a Blood version is chosen. It reaches mise.toml, which
# CI installs from, and `toolchain:` in every workspace.blood. The
# templates were written against 0.0.30, and a 0.0.30 or newer compiler
# refuses an older pin.
variable "blood_version" {
  description = "Blood toolchain version to pin, 0.0.30 or newer (mise.toml and every workspace.blood)"
  type        = string
  default     = "0.0.30"

  validation {
    condition     = can(regex("^[0-9]+\\.[0-9]+\\.[0-9]+$", var.blood_version))
    error_message = "blood_version must be a release number such as 0.0.30, with no leading v."
  }
}

variable "blood_ffi" {
  description = "Add a C conformance package (tests/conformance/c_abi) and the FFI rules in CLAUDE.md"
  type        = bool
  default     = false
}

variable "blood_spikes" {
  description = "Add spikes/ with a toolchain baseline spike, docs/evidence/, and the just test-spikes recipe"
  type        = bool
  default     = false
}

variable "project_component_type" {
  description = "Backstage Entity Component Type"
  type        = string
  required    = true
}

variable "project_component_system" {
  description = "Backstage Entity Component reference System"
  type        = string
  required    = true
}

variable "project_component_lifecycle" {
  description = "Backstage Entity Component lifecycle"
  type        = string
  required    = true
}

variable "project_component_owner" {
  description = "Backstage Entity Component Owner"
  type        = string
  required    = true
}

# Provider identity, pinned to GitHub like the rust blueprints. There is
# no forgejo path, so the `.forgejo/` tree is dropped in `defaults
# { exclude }` and the object exists to keep the template surface the
# same as the multi-provider blueprints. `org` tracks `project_owner`.
variable "git_provider" {
  description = "Git provider this repo lives on, and the values derived from it"
  type = object({
    name                   = string
    org                    = string
    host                   = string
    renovate_config_prefix = string
  })
  default = {
    name                   = "github"
    org                    = project_owner
    host                   = "github.com"
    renovate_config_prefix = "github"
  }

  validation {
    condition     = contains(["forgejo", "github"], var.git_provider.name)
    error_message = "git_provider.name must be one of: forgejo, github."
  }
}

# `mise.toml` is the registry default. blood/_defaults ships
# `mise.toml.tmpl`, which renders to the same path under a different
# source name, so the inherited one has to be excluded by hand.
defaults {
  exclude = [
    "mise.toml",
    ".forgejo/PULL_REQUEST_TEMPLATE.yml",
    ".forgejo/workflows/lint.yml.tmpl",
    ".forgejo/workflows/labels-sync.yml.tmpl",
    ".forgejo/ISSUE_TEMPLATE/bug.yml",
    ".forgejo/ISSUE_TEMPLATE/config.yml",
    ".forgejo/ISSUE_TEMPLATE/documentation.yml",
    ".forgejo/ISSUE_TEMPLATE/feature-core.yml",
    ".forgejo/ISSUE_TEMPLATE/feature-plugin.yml",
    ".forgejo/ISSUE_TEMPLATE/refactor.yml",
  ]
}

condition {
  when    = !blood_ffi
  exclude = ["tests/conformance/"]
}

condition {
  when    = !blood_spikes
  exclude = ["spikes/", "docs/evidence/"]
}

# forge writes every file without its executable bit, so the second hook
# puts it back on the shell scripts. Nothing depends on it: the justfile
# and the scripts call each other through `bash`. That matters today,
# because forge does not run post_create hooks at all yet (forge#41).
hooks {
  post_create = [
    "git init",
    "find . -name '*.sh' -not -path './.git/*' -exec chmod +x {} +",
  ]
}
