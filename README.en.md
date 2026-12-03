<sub>🌐 <a href="README.md">中文</a> · <b>English</b></sub>

# ml-mlr3 · an mlr3verse machine-learning modeling skill

> *"Anyone can write model code. The hard part is never quietly peeking at the test set."*

[![version](https://img.shields.io/github/v/tag/zhjx19/ml-mlr3?label=version)](CHANGELOG.md)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-ml--mlr3-blueviolet)](SKILL.md)
[![gates](https://github.com/zhjx19/ml-mlr3/actions/workflows/gates.yml/badge.svg)](https://github.com/zhjx19/ml-mlr3/actions/workflows/gates.yml)
[![Live Verify](https://img.shields.io/badge/verify_examples.R-24%2F24%20PASS-brightgreen)](#verification--testing)
[![Hallucination audit](https://img.shields.io/badge/documented_examples-172%20keys%2C%200%20hallucinated-brightgreen)](examples/EXAMPLE.md)
[![Evals](https://img.shields.io/badge/evals-6%20prompts%20%2B%20assertions-orange)](#verification--testing)
[![GitHub](https://img.shields.io/badge/GitHub-zhjx19%2Fml--mlr3-black)](https://github.com/zhjx19/ml-mlr3)
[![skills.sh](https://skills.sh/b/zhjx19/ml-mlr3)](https://skills.sh/zhjx19/ml-mlr3)
[![License: Apache 2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)

**It turns "mlr3 code that is easy to get wrong" into "a reproducible workflow that respects data splitting, leakage prevention, tuning and final evaluation from start to finish."**

**Evidence in 30 seconds**: two modeling prompts, each written twice — a "typical answer without the skill" and an "answer following this skill" — then scored with two rulers. The typical-answer side: **6 discipline violations, all FAIL** (`set.seed(42)`, slicing out the test set and hitting it during development, treating random CV as time-series resampling) **plus 8 keys that do not exist in the dictionary at all** (`po("imputehci")`, `rsmp("cs")`, `tsk("classif", formula=)`, `msr("classif.kappa")`, etc. — copy them and it breaks). The skill-following side: **9/9 assertions PASS, 0 hallucinated keys**. Raw answers, line-by-line output and re-run commands are in **[examples/EXAMPLE.md](examples/EXAMPLE.md)**.

![ml-mlr3 gates, real run](assets/evidence-card.svg)

[Join the chat on problems](#what-problem-it-solves) · [What it delivers](#what-it-delivers) · [Quick start](#quick-start) · [Triggers](#triggers) · [Safety boundaries](#safety-boundaries) · [Verification & testing](#verification--testing) · [Version & changelog](#version--changelog)

---

## What problem it solves

Ask an agent to write mlr3 modeling code and it will probably run. But look closely: the test set was already `predict()`-ed; scaling and SMOTE were done by hand on the full data before modeling; after tuning it reports "generalization performance" from the same CV that tuned it; parallelism maxes out every core and eats your memory without checking the machine. Each line looks "fine" on its own; together they inflate the entire performance estimate. mlr3's R6 reference semantics (`$select()` mutates in place) and its graph-learner syntax (`%>>%` mixed up with `|>`) make LLMs trip especially easily.

This skill is not an API manual — it encodes that discipline as hard rules the agent must follow: five absolute red lines + a default workflow + on-demand references. With it installed, the modeling flow an agent writes is disciplined by default.

## What it delivers

- A complete, runnable R workflow: `partition()` split → PipeOp feature engineering → `benchmark()` to compare learners → `auto_tuner()` tuning → nested resampling for unbiased evaluation → a one-shot test-set evaluation after authorization.
- Two **minimal skeletons** (classification / regression), verified live; complex needs are routed to 12 reference files.
- **Current syntax for four extension families**: survival (`mlr3proba`), causal (`DoubleML` + `grf`), spatial (`mlr3spatial`), time series (`mlr3forecast`), including their dedicated resamplings and parallel tiers.
- **Templates** for early-stopping hybrid tuning and SHAP interpretation, with three measured traps: the model wrapper inside graph learners, where early-stopping logs actually live, and a `pred_fun` that is ~90× faster.
- Active interception of violating requests: hitting the test set directly, preprocessing outside the graph, maxing out parallelism without checking the machine.

## Quick start

**Prerequisites**: R (≥ 4.2 recommended) + `mlr3verse`; the evals scorer needs Node ≥ 18 (optional). Zero API keys, everything runs locally.

Two entry points only: **skills.sh** (one command) and **GitHub** (clone + symlink, works for any agent's skills directory).

Option 1: skills.sh

```bash
npx skills add zhjx19/ml-mlr3
```

Option 2: GitHub (ZCode / Claude Code / OpenCode — anything that reads a skills directory)

```bash
git clone https://github.com/zhjx19/ml-mlr3.git
ln -s "$(pwd)/ml-mlr3" <your-agent-skills-dir>/ml-mlr3
```

Then say to the agent:

```text
Use mlr3verse to build a classification modeling workflow for this data:
split the data, compare a few algorithms, then evaluate.
```

## Triggers

- "Help me build a predictive model with mlr3 / mlr3verse"
- "Compare a few algorithms with mlr3 — which is better?"
- "How do I tune hyperparameters in mlr3 / how do I write auto_tuner?"
- "Where does SMOTE go so it does not leak?"
- "How do I do nested resampling?"
- "How do I build a GraphLearner / PipeOp / graph learner?"
- "Do feature selection and tuning together"
- "How do I wire early stopping into tuning / why does the final model have no early-stopping curve?"
- "How do I do SHAP interpretation for an mlr3 model?"

## Safety boundaries

| Red line | Behavior |
|---|---|
| Test set stays sealed | During development, no predict / summary / plot / tuning on `split$test`; final evaluation **must ask the user first** and is run once after permission |
| R6 reference semantics | Deep-copy with `$clone(deep = TRUE)` before modifying a Task/Learner; never pollute the original |
| No data leakage | All preprocessing (imputation / encoding / scaling / PCA / SMOTE / feature selection) goes inside a PipeOp graph, fitted within resampling |
| Size parallelism to the machine | Measures one fit first (`state$train_time`): ≲0.1 s → stay sequential, ≳1 s → parallelize; `workers = folds`, threads default to 1 and split across physical cores only for long fits; with 1 thread per fold use `multicore` on Linux and `multisession` on Windows, and always `multisession` once folds get multiple threads |
| Nested resampling purpose | Unbiased comparison only; real tuning goes through `auto_tuner$train()` |

It will not do: deep learning, non-tabular data, tidymodels workflows (it points you to that ecosystem instead), or lightweight exploratory grouped modeling (one `dplyr` `nest` + `map` is enough — no mlr3 needed).

## How it differs from the tidymodels skill

Both serve the same modeling goal with different object models — **do not mix the syntax**:

| Dimension | tidymodels skill | this skill |
|---|---|---|
| Preprocessing | `recipe()` + `workflow()` | R6 `Task` + PipeOp graph + `ppl("robustify")` |
| Tuning | `tune_grid()` and the tune suite | `auto_tuner()` / `to_tune()`, branch-routing tuning |
| Feature selection | recipes + finetune | `auto_fselector()` / `po("filter")` joint tuning |
| User names mlr3verse | refers you here | executes this skill's flow directly |

## File structure

```text
ml-mlr3/
├── SKILL.md                   # entry: live API checks, rules, five red lines, default workflow, minimal skeletons
├── evals.json                 # 6 eval prompts + machine-checkable assertions (mirrors tidymodels' official evals shape)
├── references/
│   ├── data-spending.md       # data splitting & test-set isolation
│   ├── resampling.md          # CV / repeated CV / holdout / grouped / time-series custom rolling folds
│   ├── feature-engineering.md + feature-engineering/  # PipeOp preprocessing overview + 4 deep dives
│   ├── tuning.md              # auto_tuner / auto_fselector
│   ├── evaluation.md          # metrics, visualization (mlr3viz scenario→plot table), benchmark, final evaluation
│   ├── interpretation.md      # model interpretation: 4-step SHAP template, ~90× faster pred_fun, additivity check
│   ├── advanced-workflows.md  # 5 advanced workflows (tuning benchmark / graph tuning / imbalance / joint tuning / early stopping)
│   └── extensions.md          # extensions: survival / causal / spatial / time-series tasks, resamplings, parallel tiers
├── scripts/
│   ├── verify_examples.R      # skeleton regression: 24 cases run live (with dictionary probes)
│   ├── verify_extensions.R    # extension regression: 6 self-contained cases; missing packages SKIP
│   ├── list_example_deps.R    # derive required R packages from the examples (CI no longer hand-copies the list)
│   ├── check_answer_api.R     # hallucinated-key audit: flag lrn()/po()/msr()/rsmp()/tnr()/tsk()/ppl() keys not in the dictionary
│   └── run_evals.mjs          # evals assertion scorer (zero-dependency Node)
├── examples/
│   ├── EXAMPLE.md             # evidence: baseline-vs-skilled replay + raw output of both rulers + re-run commands
│   └── replay/                # four real answers (baseline-* / skilled-*) consumed directly by the two scorers
├── assets/                    # evidence: live gate transcripts, the mlr3viz plot catalogue, a diffable SVG card
└── evals/outputs/             # where eval answers live (eval-<id>.md)
```

## Verification & testing

**Skeleton regression** (must be re-run after touching SKILL.md examples):

```bash
Rscript scripts/verify_examples.R
```

Most recent real run:

```text
[OK] version self-consistent v2.4.0 (SKILL.md / README.md / CHANGELOG.md)
[PASS] minimal skeleton · classification
[PASS] minimal skeleton · regression
[PASS] auto_tuner (svm conditional params)
[PASS] ppl(branch) branch tuning
[PASS] time series · custom rolling folds
[PASS] benchmark after tuning
[PASS] early stopping · best_valid_score
[PASS] selector · integer columns & symbolic selectors
[PASS] greplicate + materialize
[PASS] datefeatures calendar expansion
[PASS] Task · accessor semantics
[PASS] tuning archive · dtype & trafo scale
[PASS] learner$deadline
[PASS] dictionary probe · documented objects
[PASS] PipeOp type preconditions · splines/boxcox/subsample/select
[PASS] selector · integer & affected_cols semantics
[PASS] doc signatures · graph tuning & lts preset spaces
[PASS] resampling pitfalls · bootstrap/encapsulation fallback/strata/threads
[PASS] doc wording · spatialsign ownership / deps / validate='test' silence
[PASS] doc wording · robustify graph accessors / param ids / default overrides
[PASS] visualization · mlr3viz scenario matrix & preconditions
[PASS] parallel tiering · plan_parallel by measured fit time
[PASS] early stopping · internal rounds & fold logs from the archive
[PASS] interpretation · kernelshap fast pred_fun & additivity

=== summary: 24/24 PASS ===
```

**Extension regression** (re-run after touching `references/extensions.md`; missing packages SKIP):

```bash
Rscript scripts/verify_extensions.R
```

```text
=== summary: 6/6 PASS, 0 SKIP, 32.0 s ===
```

**Install dependencies**: the R packages the examples need are derived from the examples themselves, not hand-copied:

```bash
Rscript scripts/list_example_deps.R                       # what packages the examples need; what is missing locally
Rscript scripts/list_example_deps.R --print-list          # print package names only
Rscript scripts/list_example_deps.R --install             # install the missing packages
Rscript scripts/list_example_deps.R --mirror --repos <your CRAN mirror>   # preflight: does your mirror have it?
```

`.github/workflows/gates.yml` runs the same three gates per push / PR: all 24 cases (**ubuntu + windows**; no trimming cases / folds / budget) + a hallucinated-key audit over every documented example + the assertion-engine selftest; on failure the red light carries its own diagnosis (`FAIL:` / `[hallucinated]` lines and install receipts become annotations).

**Evals** (the 6 prompts in evals.json cover the standard flow / red-line interception / time series / imbalance / regression / nested-resampling trap): store answers in `evals/outputs/eval-<id>.md`, then:

```bash
node scripts/run_evals.mjs --selftest   # engine selftest (golden 0 FAIL, violations 5/5, unclosed fence 5/5)
node scripts/run_evals.mjs              # score every assertion; any FAIL exits 1
```

2026-09-26 two-way replay (local run):

- **A group** (answers following this skill's discipline ×6): all 26 assertions PASS — everything the skill teaches passes the red-line audit.
- **B group** (typical errors without the skill ×6, in `evals/outputs/negative/`): all 12 FAILs caught — common seeds, hitting the test set during development, out-of-graph SMOTE, random CV on time series, maxing parallelism without checking resources, confusing what nested resampling is for.

**Hallucinated-key audit** (the second ruler for the assertion engine). Assertions check discipline only, not "the code looks fine but `po("imputehci")` does not exist":

```bash
Rscript scripts/check_answer_api.R examples/replay/skilled-eval-1.md examples/replay/baseline-eval-1.md
```

It probes every first argument of `lrn()/po()/msr()/rsmp()/tnr()/tsk()/ppl()` in an answer against the mlr3verse dictionaries, names non-existent keys and appends the dictionary's own "Did you mean" hint, and exits 1. Locally: all 4+4 hallucinated keys in the `baseline-*` pair were caught; feeding `SKILL.md` + all `references/` + the 6 A-group answers + `examples/replay/skilled-*` gives **172 unique keys, 0 hallucinated** (this number changes as the prose changes — trust a fresh run).

## Version & changelog

**Current version: v2.8.0** (verified locally; the `v2.8.0` tag and push happen at release time). Version and per-release changes live in the repo:

**What v2.8.0 adds**: an **extension layer** — survival (`mlr3proba`), causal (`DoubleML` + `grf`), spatial (`mlr3spatial`), and time-series (`mlr3forecast`) tasks, their dedicated resamplings, prediction objects and parallel tiers, all in currently working syntax; plus `scripts/verify_extensions.R` (6 self-contained cases, SKIP when a package is absent). The core workflow and the five red lines are unchanged.

**What v2.6.1 fixes**: parallelism is tiered by **measured fit time** rather than "one fold → max threads" — ≲0.1 s stays sequential, ≳1 s is worth parallelizing, and learner threads default to 1 (LightGBM gets 9.4× slower with threads on small data; sub-100 ms fits run 1.5–2.6× slower with `future`). Also corrects a false claim about `validate =` in the `lrn()` constructor.

**What v2.6.0 adds**: parallel tiering from the machine, a new **SHAP template** (`kernelshap` + `shapviz`, with a measured ~90× faster `pred_fun` and an additivity check), and the missing "where do early-stopping logs live" answer. Skeleton regression goes 21 → **24 cases**.

| Where | What |
|---|---|
| [`CHANGELOG.md`](CHANGELOG.md) | version-by-version, each explaining **why** it changed, not just what; unreleased work accumulates under `[Unreleased]` |
| [tags](https://github.com/zhjx19/ml-mlr3/tags) | tagging = releasing: `v2.8.0` (pending) ← `v2.7.0` ← `v2.6.1` ← `v2.6.0` ← `v2.5.0` ← `v2.4.0` ← `v2.3.0` ← `v2.2.0` ← `v2.1.0`; the hero `version` badge reads the latest tag (now `v2.7.0`; `v2.8.0` pending) |
| `version:` in `SKILL.md` frontmatter | the copy that runtimes / marketplaces read |

## Acknowledgements

- [tidymodels/skills](https://github.com/tidymodels/skills) — its evals/assertion shape and "discipline first" methodology are this skill's benchmark.
- [mlr3book](https://mlr3book.mlr-org.com) and [mlr3gallery](https://mlr3gallery.mlr-org.com) — authoritative mlr3verse documentation.
- [krishi-shah/ml-engineer-skills](https://github.com/krishi-shah/ml-engineer-skills) — the "ML mistake checker" idea.
- [mlr-org](https://github.com/mlr-org) — the upstream mlr3 / mlr3pipelines / mlr3tuning / mlr3fselect packages.

## License

[Apache License 2.0](LICENSE)

---

*The mlr3 ecosystem moves fast: before copying any example, probe whether the object exists via SKILL.md "live API checks".*
