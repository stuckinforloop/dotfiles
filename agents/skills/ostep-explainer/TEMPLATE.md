# OSTEP Document Templates

Reference skeletons for [`ostep-explainer`](SKILL.md). Pick the template matching the requested mode.

---

## Mode A: Deep-Dive Chapter

```markdown
# The Abstraction: <Memorable Chapter Title>
### An OSTEP-Style Deep Dive into <Topic>

*Source code referenced: `<path1>`, `<path2>`.*

---

<2-3 paragraphs: concrete story of a customer/engineer hitting the failure in production (real and sourced, or labeled hypothetical), including the exact confusing symptom they observe.>

> **THE CRUX OF THE PROBLEM: <SHARP ONE-LINE QUESTION>**
>
> <2 sentences framing the core systems tension.>

> **TIP: <DURABLE SYSTEMS PRINCIPLE>**
>
> <Short, reusable lesson that frames the whole chapter.>

---

## 1.1 Primitive #1: <Lowest-Level Building Block>
<Plain-English explanation + byte/struct/memory ASCII diagram.>

> **ASIDE: <WHY IT WORKS THIS WAY>**
>
> <One tight paragraph answering the natural "why not just...?" question.>

## 1.2 Primitive #2: <Second Building Block / Process Boundary>
<How two components interact, where caches/state live.>

## 1.3 Primitive #3: <Protocol / Concurrency / Lifecycle Mental Model>
<Compare the intuitive-but-wrong model against the real wire/runtime model in ASCII.>

## 1.4 The Machine State in Our Real Code (`<file:line>`)
<Real structs/code from the repo showing the exact defect.>

### Clock-Tick Trace (Broken)
| Wall Clock / Step | Actor | Process A State | Process B State | Outcome |
|---|---|---|---|---|

## 1.5 Back to the Customer: Why This Hurts
<Reconnect the low-level trace to the concrete customer & on-call pain.>

## 1.6 The Solution: Separating Mechanism from Policy
<State-transition ASCII diagram + Mechanism list + Policy list + concrete code sketch + Clock-Tick Trace (Fixed).>

## 1.7 Summary
<3 crisp takeaways: Primitive, Bug, Fix.>
```

---

## Mode B: Multi-Issue Decision Workbook Item

```markdown
## [NN] <Crisp Problem Title>
- **Origin:** <Issue / PR / E2E> · **File:** `<path:line>` · **Priority:** <Severity>

> **The Crux:** <One sharp question framing the failure.>

### Why the Customer Feels This
<2-4 sentences painting the real human/customer/on-call pain when this hits production.>

### Low-Level Primitives (Read First)
<Expand acronyms and explain the 1-2 underlying OS / network / protocol / cache / language primitives needed to intuit the bug.>

> **TIP / ASIDE:** <Optional one-sentence durable mental model.>

### The Story & Live Proof
<Step-by-step execution trace + ASCII diagram + verbatim live E2E reproduction if available.>

### The Code (`<path:line>`)
<Minimal exact snippet showing the defect.>

### The Solutions (OSTEP Walkthrough)
*(Explain EVERY option with concrete code/config/diagram — never hand-wave Option B or C.)*

#### Option A (Recommended): <Title>
<Concrete code/config diff + before/after ASCII diagram or clock-tick trace.>

#### Option B: <Title>
<Concrete code/config diff + exact behavioral difference from Option A.>

#### Option C (if applicable): <Title>
<Concrete mechanics + exact behavioral difference.>

#### Tradeoff Comparison
| Dimension | **Option A (Recommended)** | **Option B** | **Option C** |
|---|---|---|---|
| **Core fix / behavior** | | | |
| **Pros** | | | |
| **Cons / Failure modes** | | | |
| **Effort & blast radius** | | | |
| **Choose this when...** | | | |

> **Your Decision:**
> - [ ] **OPTION_A** (...)
> - [ ] **OPTION_B** (...)
> - Timing: `[ ] Fix now   [ ] Post-merge PR   [ ] Skip`
> - Notes:
```
