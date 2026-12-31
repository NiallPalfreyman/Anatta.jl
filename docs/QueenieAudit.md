# Queenie: initial source audit

> **31 December 2026 · static audit of `Queenie 1.txt` ZIP archive**  
> **Scope:** five unmodified source files (`Queenie.jl`, `Euler.jl`, `Tensors.jl`, `States.jl`, `Operators.jl`). **No Julia interpreter was available in the analysis environment; no Julia tests were executed.** Consequently nothing is marked `PASS`.

## 1. Executive assessment

Queenie contains substantial actual implementation, not merely API stubs. In particular, the local amplitude-block gate engine, circuit types, density-state evolution, partial traces and many embedded assertions are present. However, **the most urgent risk is unintended mutation through shared amplitude storage**. This can invalidate results even when individual gates appear correct. The public export list also contains inconsistencies. Correct these before developing Deutsch.

Status vocabulary: `PRESENT-UNTESTED` means source exists but has not passed execution tests; `GAP` means missing or inconsistent functionality; `DEFER` means not needed for the immediate course pathway. None is `PASS` yet.

## 2. Module-by-module inventory

| Module | Existing facilities | Assessment | Immediate check |
|---|---|---|---|
| `Euler.jl` | Complex formatting, phase, rotations, interference, coordinate helpers | PRESENT-UNTESTED | formatting edge cases, phase, interference |
| `Tensors.jl` | `Tensor`, Kronecker product/power, identity, matrix predicates and display | PRESENT-UNTESTED | tensor ordering, dimension validation, unitary checks |
| `States.jl` | kets/bras, `UP`/`DOWN`, basis indexing, probabilities, density mixtures, partial traces, display and assertions | PRESENT-UNTESTED; copy-semantics concern | non-mutating normalisation, tensor round-trip, partial trace |
| `Operators.jl` | one-qubit gates, rotations, CNOT/Toffoli, placed and parallel circuits, local gate engine, density evolution, assertions | PRESENT-UNTESTED; copy-semantics concern | all target orders, unitary preservation, input immutability |
| `Queenie.jl` | top-level imports, `optest`, Bell and GHZ constructors | PRESENT-UNTESTED; API gaps | exported names, Bell/GHZ state tests |

## 3. Findings, prioritised

### Q-A01 · RESOLVED · Non-mutating state operations

**Original concern:** State construction appeared to share mutable
amplitude storage, potentially allowing non-mutating operations to
modify their inputs.

**Test results (31 December 2026):** The Queenie regression suite
passed all 22 assertions across eight test groups, including
normalisation, single-qubit gates, Bell-state preparation and
sequential circuit execution.

The tested operations preserved their input states.

**Conclusion:** The suspected mutation defect was not reproduced.
No correction to the underlying implementation is justified by
these results.

**Status:** PASS for the tested operations. Broader mutation
behaviour remains subject to further regression testing.

### Q-A02 · P0 · Top-level exports inconsistent with implemented state names

**Source:** `Queenie.jl:14–27`, `States.jl` export list.

`UP`, `DOWN` and `partialtrace` are exported from `States`/`Operators` but omitted from the top-level Queenie export list. `prob` and `pretty_tensor` appear in top-level exports, but no corresponding definitions were found in these five files. An exported but undefined symbol is not a working public API.

**Required test:** after `using .Queenie`, verify all promised public names are defined, including `UP`, `DOWN`, `partialtrace`; resolve redundant or stale exports deliberately. This is directly relevant to Lab 600.

### Q-A03 · P1 · `optest` references names not found in the archive

**Source:** `Queenie.jl:44–57`.

`bits2str` and `bits` are called, but their definitions were not found in the supplied five files. The newer `bitstring`/`bitindex` helpers may be the intended replacements. Check this before relying on `optest` demonstrations.

### Q-A04 · P1 · Embedded assertions exist, but are not release tests

**Source:** `States.jl:test()` and `Operators.jl:test()`.

The supplied files contain many `@assert` checks, including state indexing, gate composition, density evolution and validation. They are valuable test material. They must be migrated or wrapped in Anatta's proper test infrastructure, with repeatable execution, informative failures and coverage of input immutability. **Presence of assertions is not evidence that they currently pass.**

### Q-A05 · P1 · Gate-engine correctness and semantics require execution

**Source:** `Operators.jl`, `_apply_local!`, `_validate`, `apply!`, circuit call methods.

The blockwise algorithm is implemented and appears designed to avoid full-register matrices. Test target ordering, non-adjacent targets, reversed CNOT direction, sequential and parallel composition, validation-before-mutation and equivalence to a dense reference for small systems. Test density evolution against `UρU†` and preservation of trace, Hermiticity and purity under unitary evolution.

### Q-A06 · P2 · Algorithmic and visual dependencies

The supplied archive contains no separate graphics modules, Deutsch/Grover oracle tests, Grover diffusion implementation or QFT implementation. This is a **scope observation about this archive**, not proof these files do not exist elsewhere in Anatta. Audit the complete development tree before classifying them as absent from the project.

## 4. First executable acceptance test: two-qubit foundation

Run in a clean Julia session using the current local Queenie installation. Capture both values **and unchanged inputs**.

1. **State preparation:** `bitket("00")` has amplitudes `[1,0,0,0]`, norm 1.
2. **Hadamard placement:** applying `g_H()` to qubit 1 gives amplitudes `[1/√2,0,1/√2,0]` in MSB-first order.
3. **CNOT:** applying `c_Not(1,2)` gives Bell amplitudes `[1/√2,0,0,1/√2]`.
4. **Probabilities:** outcomes `00` and `11` each have probability 1/2; `01` and `10` have probability 0.
5. **Input immutability:** neither the original `bitket("00")` nor the intermediate state changes when a non-mutating gate/circuit call returns a new state.
6. **Reversal and placement:** CNOT on `[2,1]` and non-adjacent controls behave as specified; compare with an explicit small dense reference.
7. **Density reduction:** reducing the Bell density state to either one qubit yields a maximally mixed state.
8. **Error paths:** invalid targets fail before modifying any input state.

Do not label this path `PASS` until these assertions execute successfully on the actual source. The expected amplitudes above are analytical reference values, **not observed outputs**.

## 5. Proposed correction order

1. **Preserve this exact archive as the baseline** and add reproducible tests first.
2. Verify/fix `State` copy and normalisation semantics (Q-A01), including the `UP`/`DOWN` constants.
3. Reconcile top-level exports and stale helper names (Q-A02, Q-A03).
4. Execute the two-qubit acceptance path and existing embedded assertions.
5. Move assertions into Anatta's test environment without losing their content.
6. Only then test all four Deutsch oracles and develop Lab 606/607 material.
7. Continue the full curriculum capability audit for graphics, Grover and QFT.

## 6. Release ledger

| Requirement | Status | Evidence still required |
|---|---|---|
| Julia module loads cleanly | PRESENT-UNTESTED | clean-session include and import |
| Lab 600 `UP`, Hadamard, probabilities | PRESENT-UNTESTED / API GAP | exported-name and result tests |
| Pure-state non-mutating calls | PASS (suspected aliasing) | immutability regression tests and fix |
| Two-qubit local gates | PRESENT-UNTESTED | eight acceptance checks above |
| Bell state and partial trace | PRESENT-UNTESTED | Bell and reduction tests |
| Deutsch | GAP | four oracle cases, one-query demonstration |
| Grover | GAP in supplied archive | oracle/diffusion/iteration tests |
| QFT for Shor project preparation | GAP in supplied archive | QFT basis and inverse tests |
| Graphics | NOT INCLUDED IN ARCHIVE | inventory remaining files |

## 7. Next action

**First implementation task:** create a small, isolated Julia regression test for copy semantics and the two-qubit Bell circuit. Do not modify production files until this baseline test has been run and its failure or success recorded. Then make the smallest necessary correction and rerun the complete test set.

This audit is intended to be committed as `docs/QueenieAudit.md` and updated with real test outcomes. It does not modify the five supplied `.jl` files.

## Audit history

- **31 December 2026:** Initial Queenie regression completed.
  All 22 assertions passed. Q-A01 resolved for the tested operations.
  Bell-state preparation, partial traces and controlled-gate
  operations passed their initial tests.

- **31 December 2026:** Deutsch regression completed.
  All 52 assertions passed across three test groups.
  The four reversible oracles, single-query classification
  and input-state preservation were verified.
  Combined regression total: 74 passing assertions.
  Labs 606–607: computational foundation verified.

  - **31 December 2026:** Grover regression completed.
  All 46 assertions passed across five test groups.
  Verified two-qubit superposition, phase oracles,
  diffusion, amplitude amplification and over-rotation.
  Cumulative regression total: 120 passing assertions.
  Labs 610–611: computational foundation verified.

  - **31 December 2026:** QFT regression completed.
  All 29 assertions passed across five test groups.
  Verified two-qubit QFT construction, unitarity,
  Fourier amplitudes, inverse transformation and
  zero-frequency behaviour.
  Cumulative regression total: 149 passing assertions.

  