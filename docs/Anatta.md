# Anatta: project, philosophy and pedagogy

> **Living project document · initial draft · 31 December 2026**  
> **Status:** working account, not a substitute for Niall Palfreyman's authoritative essay *Constructing Lived Cognition* (`Palfreyman2026.pdf`). Proposed additions must be reviewed before becoming settled project policy.

## 1. Purpose

Anatta is a Julia-based environment for **self-directed learning** about nature as processes rather than isolated things. Learners investigate problems through guided computational activities, simulations, discussion and written reflection. The project connects computation, incompleteness, agent-based modelling, dynamical modelling and quantum computation to questions about life, cognition, explanation and ethical action.

The central ambition is not merely to teach techniques. It is to help learners construct and question explanations, attending to how coordinated processes maintain or transform their organisation.

## 2. Philosophical starting point

The project's primary philosophical reference is Palfreyman's *Constructing Lived Cognition* (`Palfreyman2026.pdf`). Its account of narrative stabilisation seeks to naturalise normativity, intentionality and biological autonomy through dynamically coordinated structural relations.

### 2.1 Working concepts

- **Autonomy:** in this project, primarily a biological notion, constituted by narrative stabilisation of invariance and covariance. Do not use it casually as a synonym for independent student work.
- **Narrative stabilisation:** the ongoing stabilisation of coordinated processes amid stochastic structural variation. An anattaic unity is an ongoing achievement, not an independently existing finished object.
- **Syrropeia:** recursively causally effective coordination arising from component states and, in turn, constraining their stochastic transitions, producing coordinated population-level action. Its precise empirical criteria remain a research task.
- **Choosing, Deciding, Questioning:** a working distinction between normatively consequential choice, algorithmically structured decisions and intentional investigation/perception. Their interdependence requires further development.
- **Ethical orientation:** respect the autonomy of oneself, other living systems and potentially autonomous encompassing systems; tensions between these levels are genuine research questions.

These are **Anatta's philosophical proposals**, not claims of established consensus across biology or physics.

### 2.2 Intellectual commitments

- Investigate biological organisation through developmental, genetic and ecological stability, rather than assuming an externally fixed fitness function.
- Treat processes and relationships as explanatory subjects.
- Distinguish physical evidence, mathematical formalism, interpretation and philosophical conjecture.
- Explore possible relations among syrropeia, quantum phenomena and computation without asserting their identity. See [QuantumEvidence.md](QuantumEvidence.md).

## 3. Pedagogy: meaning through investigation

A learner-facing narrative should make clear:

1. **Situation:** what the learner currently expects or understands.
2. **Conflict:** what observation or question makes that understanding insufficient.
3. **Investigation:** what the learner can actually do to explore the conflict.
4. **Resolution:** what the investigation establishes, and what it does not.
5. **Continuation:** what new question motivates the next activity or lab.

These are narrative functions, not necessarily five Activities. Every Activity should advance the learner's understanding of a visible problem. State the **subject narrative and lab narrative plainly at the beginning of the relevant learning materials**, while not disclosing the puzzle's answer in advance.

Use accessible, active, personal language. Introduce terms before relying on them. Invite the learner's reaction rather than prescribe it. Give one clear task at a time. Distinguish predictions, observations, simulations and explanations.

### 3.1 Script and lab as one preparatory unit

A lab comprises **`Labs/LabNNN.jl` and `Scripts/ScriptNNN.docx`**. The script carries explanations, figures, written predictions and reflection spaces. Ani's Activities guide transitions, setup, executable investigations and feedback. Each handoff must say exactly where to go and how to return. **Never ask in Ani for an answer already recorded in the script merely to duplicate it.**

A successful `reply()` advances Ani automatically; do not demand a redundant `askme()`.

### 3.2 Formatting conventions to consolidate

- **Julia:** generally one module per file; public types first; group associated methods; clearly separated sections; tab indentation with a four-space tab width; concise explanatory comments; short lines; equals-based section delimiters must begin immediately with `#=` and end with `#`, avoiding unintended multiline comments; validate the exact delimiter syntax in the source. Verify code against the actual project before release.
- **Activities:** respect the actual `Activity` constructor, `demo` and `success` mechanisms; preserve working Queenie operations; align constructor arguments consistently.
- **Word scripts:** 12 pt default body, justified with 6 pt below; five heading levels; zero below headings and 12 pt above top-level headings; wider inside margin for filing. Apply **Coding** to all inline and standalone code, **Activity** to learner tasks. Aim for two A4 sides where feasible, preserving useful writing space. Diagrams must place analyser-axis labels **on their respective apparatuses**.

These conventions need their own authoritative documents: `JuliaConventions.md`, `LabConventions.md` and `ScriptConventions.md`.

## 4. Technical architecture

Anatta's Julia environment includes Ani's learner session and Activity progression, subject labs and scripts, and reusable development libraries. Queenie is integrated into Anatta, not maintained as a separate learner-installed package. Learner setup should increasingly remove manual directory and executable management. Reorganise this without breaking the existing course material.

### 4.1 Queenie

Queenie is the quantum computation teaching and simulation environment: tensors, states, operators, gates, circuits, measurements and visualisation. Its interfaces and correctness must be checked against actual source and tests. The curriculum defines required functionality; missing functionality becomes a tracked development dependency, not an excuse to erase an educational goal.

## 5. Subject 6: Quantum Computation (2027)

**Course period:** 15 March to the end of June 2027. Sixteen preparatory labs precede an independently assessed algorithm project in the last three to four weeks of June. Two 90-minute discussion lectures are scheduled weekly, subject to semester and holiday constraints.

**Subject question:** *How can we construct reliable computations when the physical world does not behave according to our familiar expectations about properties and measurement?*

**Narrative:** familiar assumptions about physical properties and measurement fail; learners develop quantum mathematical and computational reasoning; quantum behaviour becomes a resource for algorithms; the course examines the power and limits of that reasoning.

**Algorithmic landmarks:** Deutsch, Grover and Shor. Period finding belongs within the motivated investigation of Shor, rather than necessarily occupying a separate lab.

**Lab 600 question:** Why is a repeated `z` measurement predictable, while inserting an `x` measurement changes subsequent `z` probabilities? A Stern–Gerlach puzzle and Queenie experiment give a first predictive resolution; the mathematical account motivates later labs.

**Reference baseline:** preserve the user-reviewed `Script600 3.docx` and `Lab600 2.txt` as the current best versions until reviewed successors exist. Their narrative, learning outcome and handoffs still require improvement. Never reconstruct or discard their working code without checking the baseline.

### 5.1 Planned curriculum work

1. Specify all sixteen lab narratives, outcomes, prerequisites and Queenie dependencies.
2. Audit Queenie's existing interfaces and tests against those dependencies.
3. Implement and verify missing capabilities, prioritising the March teaching deadline.
4. Revise scripts and labs incrementally against preserved baselines.
5. Complete Anatta's learner setup improvements.

## 6. Research discipline and maintenance

- Label each statement **established result**, **interpretation**, **Anatta conjecture**, **open question**, or **design decision** as appropriate.
- Cite primary sources for empirical claims; record contrary findings and alternative explanations.
- Keep the evidence register in [QuantumEvidence.md](QuantumEvidence.md).
- Make small, reviewable Git commits. Approved material is not silently rewritten.
- Update this master document when project principles change; record dated decisions in Git history.

## 7. Immediate open questions

- What measurable criterion would distinguish syrropeic coordination from ordinary quantum correlations or interference?
- How should the sixteen lab narratives be paced around Deutsch, Grover and Shor?
- Which Queenie operations are implemented, tested and missing?
- How can Anatta make learner setup invisible without obscuring the educational role of Julia?
- How should ethical questions about biological and encompassing autonomy enter the course without overstating the quantum analogy?

## References and provenance

- Niall Palfreyman, *Constructing Lived Cognition*, `Palfreyman2026.pdf`, authoritative philosophical source to review in full before expanding this account.
- Anatta project source and course materials, especially the preserved Lab 600 and Script 600 baselines.
- This document incorporates project decisions established through 31 December 2026. It is an initial synthesis, not a complete historical or technical specification.
