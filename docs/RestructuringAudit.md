# Anatta core restructuring: first audit (1 January 2027)

## Implemented in this increment

- `go(learner)` now ensures the learner's home exists and changes into it before presenting the restored Activity.
- The change preserves positional `go(learner)` and all Activity constructors.
- No automatic copying of development libraries has been added: laboratory requirements are not yet declared in the supplied files.

## Current workflow and gaps

- `install!` restores a three-line `.lnr` record and creates the home directory.
- `lab!` loads the Activity vector and saves progress. It does not declare or prepare resources or open the associated ScriptNNN.docx.
- `setup(library; force=false)` copies a whole directory from `src/Development/library` to the learner's home. It does not check whether the library is appropriate for the current lab; it leaves upgrades to manual `force`.
- `setup()` only ensures the home directory exists.
- `read_lab` evaluates lab source in a fresh module. Its compatibility with all legacy lab patterns requires testing against actual Labs.
- Ani's hint counts are not persisted. The fallback has no authored subject-specific guidance.

## Proposed next increment (not implemented)

1. Introduce a lab resource declaration that is optional for legacy labs.
2. Resolve and prepare declared resources automatically, without overwriting learner edits.
3. Locate the matching `Scripts/ScriptNNN.docx` and make its location available through Ani; avoid launching external applications unexpectedly.
4. Test `go`, resume, lab transitions, `setup`, and legacy constructors against the real repository.

## Dependency audit

`Project.toml` currently lists Agents, CSV, CairoMakie, Colors, DataFrames, DynamicalSystems, GLMakie, GeometryBasics, LinearAlgebra, Makie, Observables, Printf, Random, Statistics. The supplied core files do not directly import those packages. This does **not** establish which are removable: development modules and tests may use them. Do not edit `[deps]` until a repository-wide import/usage audit is available.

## Test status

Archive contents and the edit were inspected; Julia runtime tests could not be run in this environment. Treat as a candidate patch, not a verified release.
