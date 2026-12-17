---
name: rl-empirical-design
description: Rules for designing, running and reporting RL/MARL experiments (hypothesis first, seeds, hyperparameter protocol, bootstrap CIs, baselines), following Patterson et al., "Empirical Design in Reinforcement Learning", JMLR 25(318), 2024. Use before launching or analysing any RL or MARL experiment, sweep, ablation or results table, in any project.
---

# RL empirical design

For every RL/MARL experiment (any project), follow Patterson, Neumann, White and White, "Empirical Design in Reinforcement Learning", JMLR 25(318), 2024 (https://www.jmlr.org/papers/v25/23-0183.html). Goal of an experiment: understand an algorithm's properties, not pick winners.

Before running:
1. Write the question and a falsifiable hypothesis with the expected outcome before launching (no HARKing). Record it in the project's experiment log, together with what result would confirm or refute it.
2. Classify the study: scientific test of a property or failure mode (preferred), sensitivity study, idealised (tuned) performance, or deployment-style evaluation. Each needs a different hyperparameter protocol (rule 8).
3. Run diagnostic environments or a small pilot first when developing a method (cheap, high-confidence outcome); move to benchmarks after. Choose each environment deliberately for the question; more environments is not better. Do not modify an environment, cutoff or start-state distribution without justification, and never to make it easier for one's own method.
4. Fix the budget in environment steps, not episodes. Pick the length to match the question (early learning vs final performance); check from the learning curve whether it has plateaued. Avoid aggressive episode cutoffs; never treat a cutoff as termination (bootstrap from the last state).
5. State the performance measure up front: final performance (mean over the last x% of updates) or area under the curve; online vs offline return, with the reason. Do not search over metrics afterwards for one where the method wins.
6. Seeds: 3 or 5 runs are almost never enough; plan for 15-30+, more when the performance distribution is skewed or bimodal. The seed is never a tuneable hyperparameter: never select, drop or replace seeds. Investigate diverged or collapsed runs instead of rerunning them.
7. Control randomness for paired comparisons: same seeds across conditions, separate agent and environment seeds where the code allows (repeated measures), so differences can be analysed per seed.

Hyperparameters:
8. Make a plan matched to the study type.
   1. Sensitivity: sweep a range wide enough that the best value is not on the boundary (expand if it is); use log-spaced grids (powers of 2/10); report sensitivity curves, or violin plots across settings when there are several hyperparameters.
   2. Idealised performance: beware maximisation bias. Select on one set of seeds and report on fresh seeds (two-stage), or use the bootstrapped two-stage estimate.
   3. Give every compared algorithm the same tuning budget (same number of settings, seeds and steps). Defaults are neither tuned nor fair; untuned baselines and untuned ablations (components removed but hyperparameters kept) are invalid evidence.
9. Do not report performance at the best hyperparameters picked on the same runs.

Analysis and reporting:
10. Plot individual runs as well as aggregates. Report variability (sample standard deviation or tolerance intervals) separately from uncertainty in the mean (confidence intervals). Never report standard errors.
11. Default to percentile-bootstrap 95% CIs (10,000 resamples); use Student-t only after checking the distribution is near Gaussian. Small n with long tails breaks every interval; look at the per-seed distribution.
12. For comparisons, report the CI of the difference (paired per seed where possible) as the effect size; significant only when it excludes 0. Prefer intervals over p-values.
13. Multiple comparisons inflate false positives: prefer few focused pairwise comparisons against one reference; otherwise apply Bonferroni (or similar) and add runs.
14. IQM suits aggregation across environments; on a single environment it hides failure modes, so report the mean (and failures) alongside.
15. Add calibration baselines (random, scripted or oracle, simpler method) to give numbers meaning. If a simpler agent matches the method, say so.
16. Aggregating across environments (macro-environments) needs normalised scores, e.g. (G - G_worst) / (G_best - G_worst); report per-environment results as well.
17. Use behavioural metrics as well as return (for MARL: squad stability, switch rate, coordination statistics). Define learning-speed and stability measures explicitly (threshold plus consecutive steps).
18. Report every implementation detail and trick needed to reproduce, including all hyperparameters, seeds, steps, compute and how hyperparameters were chosen. Do not reuse others' code or numbers as baselines unless the implementation is trusted and the comparison isolates the change.
19. If compute cannot support a sound design, ask a smaller question that it can support; never run an under-powered version and claim the original result.
20. Prefer the simplest algorithm that works; when something fails, find out why before adding components. Report negative results and where the method does not help.
