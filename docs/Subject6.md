# Subject 6: Quantum Computation

> **Narrative and Queenie dependency specification · draft 0.1 · 31 December 2026**  
> **Status:** proposed curriculum for review, not approved lab content or evidence of tested software. Preserve the reviewed Lab 600 and Script 600 baselines.

## 1. Subject narrative: the learner's journey

**Our question:** *How can we construct reliable computations when the physical world does not behave according to our familiar expectations about properties and measurement?*

We begin with physical measurements that challenge the expectation that objects simply carry definite properties awaiting inspection. We then build mathematical descriptions of states, amplitudes and transformations, discover that interference can perform computational work, and construct algorithms that use these resources. Finally we ask what quantum algorithms can and cannot accomplish, and what distinguishes algorithmic computation from the biological autonomy explored in Anatta.

**What learners should ultimately be able to do:** explain a quantum experiment in terms of states and measurement; construct and test small circuits in Queenie; construct and evaluate Deutsch's and Grover's algorithms; investigate the mathematical and computational components needed for an independent Shor project; formulate, implement and critically evaluate a small independent algorithm investigation.

The **subject narrative and the particular lab narrative must be stated plainly at the beginning of each lab and script**, identifying the question without prematurely giving away the outcome.

### Four acts

1. **Puzzlement (600–603):** Why do familiar physical descriptions fail?
2. **Representation (604–607):** What mathematical language makes predictions possible?
3. **Computation (608–612):** How can transformations and interference answer computational questions?
4. **Power and limits (613–615):** How far can quantum algorithms take us?

These boundaries are provisional. The algorithmic progression is **Deutsch, Grover, then student-led Shor**. Shor is a project destination, not a complete taught solution. We will introduce algorithmic motivation before the final act. Period finding is a motivated component of Shor, not a detached mathematical destination.

## 2. Design contract for every lab

Each lab is one preparatory unit: `Labs/LabNNN.jl` plus `Scripts/ScriptNNN.docx`. Its design specification records **situation, conflict, investigation, resolution, continuation, learning outcome, prerequisites and Queenie dependencies**. The learner's story advances through Ani and the script together, not in two duplicated narratives.

**Script:** historical and conceptual context, figures, written predictions, observations and reflection. **Ani:** clear handoffs, setup, executable Queenie investigations and feedback. Each handoff names the destination, task and return action. A successful `reply()` advances automatically. One Activity should not repeat a worksheet answer merely to elicit it twice.

A lab is releasable only after the paired files have been tested from a learner-style setup and visually reviewed. Avoid unintroduced technical vocabulary and overlong worksheets; target two A4 sides per script while retaining useful response space.

## 3. Sixteen lab narratives and requirements

Each **resolution** below is an instructor-facing intended discovery, not text to reveal at the start of the learner's lab.

### Lab 600 · Stern–Gerlach: what did measurement change?
- **Situation:** We expect an atom's magnetic properties to behave like a tiny classical arrow.
- **Conflict:** Silver atoms produce discrete outcomes; repeating a `z` analysis differs from inserting an `x` analysis before another `z` analysis.
- **Investigation:** Predict both analyser sequences on the script, then run the existing Queenie `UP`, `g_H()` and `probability` demonstrations through Ani; compare predicted and simulated exit probabilities.
- **Resolution:** Repeated `z` selection is certain in the ideal model; selecting along `x` changes the probabilities for the subsequent `z` result. A classical fixed-arrow story is insufficient.
- **Continuation:** How can a mathematical state predict these results?
- **Outcome:** Distinguish preparation, prediction, measurement outcome, probability and atom count.
- **Prerequisites:** None of the earlier Anatta subjects; Julia setup must be explicitly guided.
- **Queenie:** `UP`, `g_H()`, `probability`, display, learner setup. **Status:** operations used in preserved draft; integration and tests not yet certified.
- **Baseline:** user-reviewed `Script600 3.docx` and `Lab600 2.txt` are protected. Repair narrative, axis labels and handoffs without replacing their working Queenie code.

### Lab 601 · Why are probabilities not enough?
- **Situation:** Ordinary probabilities describe uncertain outcomes.
- **Conflict:** Probabilities alone do not predict how quantum alternatives subsequently interfere.
- **Investigation:** Compare equal-probability states with different phases using simple Queenie examples and an Argand view.
- **Resolution:** Complex probability amplitudes contain information beyond their squared magnitudes.
- **Continuation:** How do phases combine?
- **Outcome:** Relate amplitude magnitude to probability; read a complex number in Cartesian and polar form.
- **Prerequisites:** 600, elementary arithmetic.
- **Queenie:** Euler complex formatting, amplitude and Argand visualisation. **Status:** API indicated; visual readiness unverified.

### Lab 602 · When do alternatives reinforce or cancel?
- **Situation:** Alternatives seem to add their probabilities.
- **Conflict:** Coherent alternatives can reinforce or cancel.
- **Investigation:** Add complex amplitudes graphically and numerically; compare resulting probabilities with naive probability addition.
- **Resolution:** Relative phase controls interference; amplitude addition precedes probability calculation.
- **Continuation:** What operation changes these amplitudes?
- **Outcome:** Predict constructive and destructive interference in a simple example.
- **Prerequisites:** 601.
- **Queenie:** Euler interference helpers and phase-coloured graphics. **Status:** indicated; test required.

### Lab 603 · How can a calculation change a state?
- **Situation:** A state appears to be a list of amplitudes.
- **Conflict:** A valid physical transformation must preserve total probability.
- **Investigation:** Apply small matrices to amplitude pairs and inspect normalisation.
- **Resolution:** Matrix transformations describe changes of state; unitary ones preserve norm.
- **Continuation:** Why does the choice of basis matter?
- **Outcome:** Multiply a 2×2 matrix by a two-component vector and test norm preservation.
- **Prerequisites:** 601–602, introductory vector arithmetic.
- **Queenie:** Tensors, `Operator`, matrix display, `isunitary`. **Status:** interfaces indicated; execution unverified.

### Lab 604 · Is a quantum state an arrow or a vector?
- **Situation:** `UP` and `DOWN` look like labels attached to objects.
- **Conflict:** The same state can have different amplitude descriptions in different measurement bases.
- **Investigation:** Construct kets, compare `z` and `x` bases, compute inner products and probabilities.
- **Resolution:** States are vectors; measurement probabilities depend on the selected basis.
- **Continuation:** Can we deliberately rotate between bases?
- **Outcome:** Express a one-qubit state in a chosen basis and calculate a simple outcome probability.
- **Prerequisites:** 603.
- **Queenie:** `State`, `ket`, `basis`, `amps`, `probability`, Hadamard. **Status:** interfaces indicated; tests required.

### Lab 605 · How do spin and rotation fit together?
- **Situation:** The Stern–Gerlach experiment gives only two outcomes along an axis.
- **Conflict:** The axis can vary continuously even though each measured component has discrete outcomes.
- **Investigation:** Explore Pauli operators, simple rotations and Bloch/Argand representations.
- **Resolution:** Rotations transform state and measurement probabilities without creating a classical fixed spin arrow.
- **Continuation:** Can such rotations be used as computing operations?
- **Outcome:** Predict how a simple rotation changes selected measurement probabilities.
- **Prerequisites:** 604.
- **Queenie:** `s_x`, `s_y`, `s_z`, `g_Rx`, `g_Ry`, `g_Rz`, state graphics. **Status:** operator names indicated; graphics and tests pending.

### Lab 606 · How do we construct a quantum computation?
- **Situation:** We have applied individual transformations to one-qubit states.
- **Conflict:** A useful computation needs several gates acting in a specified order, sometimes on different qubits.
- **Investigation:** Prepare two independent qubits, combine them as a product state, apply Hadamard and controlled-NOT, and inspect the outputs of short gate sequences. Begin with gates whose action can be checked on basis states.
- **Resolution:** A circuit is an ordered, testable composition of operations on specified qubits. A two-qubit product register and reversible oracle-like gates can be understood without first studying entanglement formally.
- **Continuation:** Can such a circuit answer a question about a function with fewer queries?
- **Outcome:** Construct, execute and test a simple two-qubit circuit, including gate placement and order.
- **Prerequisites:** 603–605; introduce tensor-product notation only as much as needed, with full treatment in 608.
- **Queenie:** `UP`, `DOWN`, `⊗`, `g_H`, `g_X`, `c_Not`, `GateApplication`, `▷`, `apply!`, probabilities. **Status:** interfaces indicated; two-qubit execution tests required.

### Lab 607 · Can one quantum query reveal a function's character? (Deutsch)
- **Situation:** We can construct small circuits, but their computational advantage remains unclear.
- **Conflict:** For a promised one-bit function, determining whether its outputs agree or differ takes two deterministic classical queries.
- **Investigation:** Prepare the two-qubit input and helper states, test a supplied reversible oracle for each of the four Boolean functions, and apply Hadamard interference before measuring the input qubit.
- **Resolution:** Deutsch's algorithm determines whether the function is constant or balanced with one oracle query in the promised query model; it does not reveal both function values or prove general quantum speedup.
- **Continuation:** How do joint quantum states differ from separate qubits, and what other algorithmic resources might they provide?
- **Outcome:** Trace the roles of preparation, oracle, phase kickback, interference and measurement; verify all four cases.
- **Prerequisites:** 602–606. The learner has already built and tested two-qubit circuits.
- **Queenie:** circuit operations from 606 plus four reversible oracle implementations and tests. **Status:** oracle and full Deutsch tests required.

### Lab 608 · Are two qubits just two separate states?
- **Situation:** We can describe one qubit.
- **Conflict:** A combined system needs four amplitudes, not two unrelated descriptions.
- **Investigation:** Construct tensor products; apply local gates to selected qubits; inspect joint outcomes.
- **Resolution:** Composite state spaces use tensor products, while local gates act on specified factors.
- **Continuation:** Must every joint state factor into independent states?
- **Outcome:** Build and interpret a two-qubit product state and its probabilities.
- **Prerequisites:** 604, 606–607.
- **Queenie:** `⊗`, `kpow`, `nbits`, local gate engine. **Status:** core interface indicated; correctness tests required.

### Lab 609 · What makes entanglement different?
- **Situation:** A pair of qubits might be two separate state descriptions.
- **Conflict:** Some joint states cannot be written as products of individual pure states.
- **Investigation:** Prepare a Bell state and compare joint measurements in more than one basis; optionally examine a reduced density state.
- **Resolution:** Entanglement is a property of joint state structure, not evidence of a classical signal between separated outcomes.
- **Continuation:** Can correlated amplitudes be useful in an algorithm?
- **Outcome:** Identify a simple entangled state and distinguish joint from marginal probabilities.
- **Prerequisites:** 608.
- **Queenie:** `bell_state`, `density`, partial trace/reduction, measurement. **Status:** Bell interface indicated; reduction and measurement audit required.

### Lab 610 · How do we recognise a desired answer? (Grover I)
- **Situation:** Searching an unstructured set by classical queries takes repeated checks.
- **Conflict:** A quantum search cannot simply inspect every candidate and read them all out.
- **Investigation:** Construct a tiny phase oracle that marks a target and compare marked/unmarked amplitudes.
- **Resolution:** An oracle can encode the desired property as a phase change without directly revealing the answer.
- **Continuation:** How can that phase change affect measurement probability?
- **Outcome:** Explain phase marking and build a small reversible oracle.
- **Prerequisites:** 602, 607–609.
- **Queenie:** phase gates, controlled operations, oracle construction. **Status:** components indicated; oracle implementation/test required.

### Lab 611 · Can we amplify the answer? (Grover II)
- **Situation:** Marking a state changes phase, not its immediate probability.
- **Conflict:** We need the marked state to become more likely when measured.
- **Investigation:** Apply the diffusion step, visualise amplitudes and repeat a small Grover iteration.
- **Resolution:** Interference redistributes amplitudes; iteration count matters and excessive iterations can reduce success probability.
- **Continuation:** How should we test a claimed algorithmic improvement?
- **Outcome:** Explain amplitude amplification and estimate success probabilities in a small search.
- **Prerequisites:** 610.
- **Queenie:** Grover diffusion operator, circuit composition, probability visualisation, test examples. **Status:** algorithm-level work required.

### Lab 612 · How do we evaluate a quantum algorithm?
- **Situation:** A demonstration may succeed once.
- **Conflict:** One measurement outcome is not a performance guarantee.
- **Investigation:** Compare repeated runs or exact predicted probabilities for Deutsch and Grover; vary oracle cases and problem sizes within safe simulation limits.
- **Resolution:** Algorithm claims require specified problems, resource measures, success criteria and reproducible tests.
- **Continuation:** Can mathematical structure enable a different kind of advantage?
- **Outcome:** Write a falsifiable claim, tests and interpretation for a small quantum circuit.
- **Prerequisites:** 606, 611.
- **Queenie:** seeded sampling or exact distributions, circuit tests, simple reporting. **Status:** testing/reporting facilities to audit.

### Lab 613 · What mathematical structure might make factoring tractable?
- **Situation:** We can multiply integers, but reversing multiplication into factors can be difficult.
- **Conflict:** A naive search does not exploit the structure of modular arithmetic.
- **Investigation:** Explore small modular powers and their repeating pattern; connect a period to a factoring attempt, including cases where it fails.
- **Resolution:** Repetition in modular powers suggests a useful mathematical subproblem. Learners see how a candidate period can sometimes yield factors, but are not given a complete Shor implementation.
- **Continuation:** How might a quantum circuit reveal the period?
- **Outcome:** Explore modular powers, identify a small period, and formulate what an algorithm would need to determine it.
- **Prerequisites:** arithmetic, 612; modular arithmetic introduced here.
- **Queenie:** small classical modular arithmetic examples, optional visualisation. **Status:** helper code needed; no large quantum simulation required yet.

### Lab 614 · How can a Fourier transformation reveal structure?
- **Situation:** A repeating modular sequence contains hidden structure.
- **Conflict:** Measuring a superposition directly does not simply reveal its period.
- **Investigation:** Construct and test a small quantum Fourier transform on simple, prepared periodic amplitude patterns; investigate how phase relationships affect measured frequencies. Do not assemble the complete Shor circuit.
- **Resolution:** Fourier interference can encode information about periodic structure in measurement probabilities. Recovering and using a useful period is left as a project problem.
- **Continuation:** How could we combine reversible modular arithmetic, Fourier sampling and classical verification into an independently tested algorithm?
- **Outcome:** Implement and verify a tiny QFT; describe what further operations and tests a Shor project would require without receiving a completed solution.
- **Prerequisites:** 602–609, 613.
- **Queenie:** QFT/inverse QFT, controlled phase gates, small test states and probability displays. **Status:** QFT development/testing required. Modular exponentiation, period recovery and integrated factoring remain project work, with optional instructor scaffolding rather than a provided solution.

### Lab 615 · What can quantum computation tell us about computation itself?
- **Situation:** Deutsch, Grover and Shor exhibit different algorithmic ideas.
- **Conflict:** Neither quantum advantage nor a successful simulation establishes unlimited computational power or biological autonomy.
- **Investigation:** Compare Deutsch and Grover; review the modular arithmetic and QFT components needed for Shor; propose a bounded independent project with tests and milestones; examine the syrropeia analogy critically.
- **Resolution:** Learners have sufficient component knowledge to plan, but not a supplied solution to, a bounded Shor investigation. Whether quantum coordination is syrropeic remains an open question.
- **Continuation:** Independent June project: hypothesis, implementation, testing, results and critical discussion.
- **Outcome:** Produce a project proposal identifying an independently chosen Shor-related question, needed components, acceptance tests, limitations and fallback scope.
- **Prerequisites:** 600–614, with differentiated project scope.
- **Queenie:** stable examples, tests, learner-facing API, project scaffolding. **Status:** integrated release gate pending.

## 4. Queenie capability and validation map

**These are planning classifications, not certified functionality.** Names below are drawn from previously inspected Queenie exports and the preserved Lab 600 draft. An exported name is not proof of correct implementation; source and tests must be inspected before marking a feature **PASS**.

| Dependency | Relevant labs | Candidate interfaces or work | Current assessment | Acceptance evidence |
|---|---|---|---|---|
| Learner setup | All | `setup("Queenie")`, loading and paths | Known local workflow; redesign planned | Fresh learner-home end-to-end test |
| States and probability | 600, 604–615 | `UP`, `State`, `amps`, `probability` | Used or exported; not certified | Normalisation and measurement tests |
| Complex geometry | 601–602, 605 | Euler, EulerGraphics | Core utilities indicated; graphics pending | Phase and interference examples |
| Linear algebra | 603–605 | Tensors, `Operator`, `isunitary` | Interfaces indicated | Matrix, norm and inverse tests |
| Local gates and circuits | 606–615 | `g_H`, `g_X`, `c_Not`, `▷`, `apply!` | Interfaces indicated | Basis-state and multi-qubit regression tests |
| Composite states | 608–615 | `⊗`, `nbits`, local placement | Interfaces indicated | Tensor ordering and gate placement tests |
| Entanglement and mixed states | 609, 615 | `bell_state`, `density`, reduction | Partial interfaces indicated | Bell preparation and partial-trace tests |
| Deutsch | 607, 612 | Promise oracles and one-query circuit | Algorithm harness not verified | Constant/balanced cases and query accounting |
| Grover | 610–612 | Phase oracle, diffusion, iteration | Algorithm-level gap | Small-search probabilities and over-rotation |
| Shor project preparation | 613–615 | Modular arithmetic and QFT foundations; integration reserved for project | QFT gap; full Shor not a teaching deliverable | QFT unit tests and project readiness criteria |
| Release and project | 615 | tests, examples, documentation | Pending | Learner dry run and project reproducibility |

**Status labels for future audits:** `PASS` (tested on current code), `PRESENT-UNTESTED`, `GAP`, `DEFER`. Do not infer `PASS` from the table above.

### Prioritised implementation sequence

1. **P0:** learner setup, Lab 600 operators and displays, state/probability correctness, reproducible tests.
2. **P1:** complex graphics, matrices, basis changes, circuit placement and two-qubit tests, sufficient for circuits at 606 and Deutsch at 607.
3. **P2:** entanglement and reduced states, Grover oracles and diffusion, algorithm test fixtures.
4. **P3:** small tested QFT and modular arithmetic examples; leave Shor integration for the independent project.
5. **Optional polish:** advanced graphics and animation, only after the teaching path works.

## 5. Schedule and decision gates

**Teaching starts 15 March 2027;** all sixteen preparatory lab/script pairs, the essential Queenie path and Anatta learner setup should be ready before then. The independently assessed algorithm project is planned for the last three to four weeks of June. Bank holidays and weekend preparation affect the eventual lecture calendar; do not treat the lab numbers as fixed dates.

- **Gate A, immediately:** approve narrative progression and check conceptual prerequisites. No Lab 600 rewrite before this.
- **Gate B, early January:** audit actual Queenie source and tests; identify minimal runnable path for every proposed investigation.
- **Gate C, January–February:** develop lab/script pairs in dependency order, retaining the approved content of each previous version.
- **Gate D, early March:** learner-style dry runs and regression tests; stop feature expansion in favour of release reliability.

**Boundary:** Do not teach or provide the complete Shor implementation. Prepare and test its prerequisites; provide an appropriately scoped project brief, milestones and support. Student assessment must distinguish independent integration from instructor-supplied components.

## 6. Open decisions for review

1. **Resolved:** circuit construction precedes Deutsch (606 → 607). Confirm the exact Queenie two-qubit API by executable tests.
2. Are 603–605 too dense for learners without prior linear algebra?
3. **Proposed:** formal entanglement follows Deutsch. The two-qubit product register and oracle are introduced in 606 without assuming entanglement.
4. **Resolved in principle:** teach modular arithmetic and QFT components, but reserve Shor integration and validation for the independent project. Decide project scaffolding and minimum viable scope.
5. Which subject-specific learner setup changes are indispensable before 15 March?
6. Which graphical representations are essential for each lab, rather than merely attractive?

## 7. Source and maintenance notes

- [Anatta.md](Anatta.md) establishes the philosophical and pedagogical conventions.
- [QuantumEvidence.md](QuantumEvidence.md) tracks the syrropeia/quantum conjecture, including contrary evidence.
- Preserve `Script600 3.docx` and `Lab600 2.txt` as the current reviewed baseline.
- The earlier `Workplan.docx` contains a different provisional lecture map and implementation schedule. This specification **proposes** a revised map with circuits before Deutsch, Grover in two labs and Shor as a student project; it does not silently supersede that workplan until reviewed.
- Technical names are provisional until checked against the latest local Queenie source. Each release requires tests, not merely exported symbols.

**Next action:** review the sixteen *questions and dependencies* as a single sequence. Then perform the Queenie audit, recording concrete `PASS / PRESENT-UNTESTED / GAP / DEFER` results here. Only then revise the Lab 600 pair surgically.

## 8. Decision record · 31 December 2026

- **Chosen:** Lab 606 introduces two-qubit circuit construction, including product states and controlled operations; Lab 607 develops Deutsch using that preparation.
- **Chosen:** Shor is the basis for the independent project, not a fully presented classroom algorithm. Labs 613 and 614 introduce motivated modular arithmetic and QFT components; Lab 615 frames project questions, milestones and evaluation.
- **Open:** exact degree of instructor-provided project scaffolding and verified Queenie APIs, to be decided after the capability audit.

### References for technical planning

- IBM Quantum Learning, [Deutsch's algorithm](https://eu-de.quantum.cloud.ibm.com/learning/courses/fundamentals-of-quantum-algorithms/quantum-query-algorithms/deutsch-algorithm), for the one-query promise problem and circuit structure.
- IBM Quantum Learning, [Shor's algorithm](https://eu-de.quantum.cloud.ibm.com/learning/courses/fundamentals-of-quantum-algorithms/phase-estimation-and-factoring/shor-algorithm), for the distinction between order-finding, quantum phase estimation and classical factoring steps. These references inform instructor planning, not a ready-made student solution.
