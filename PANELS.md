# Finite panel audit

How many columns should we keep if their classification may change after we choose them? This small Lean 4 example proves exact minima for two explicit families. A separate Python program checks the result using integer masks.

| Admissible settings | Smallest common panel | All optimal choices |
| --- | ---: | --- |
| All 16 settings | 5 | 12356, 12456 |
| 12 settings with switch 5 implying switch 6 | 4 | 1235, 1245 |

Each digit denotes one column. The same panel must work within every allowed setting. We never require a panel to tell two settings apart.

## Run locally

With Lean 4.19.0 and Python 3.10 or later, run these commands here. Both programs use only their standard libraries.

```sh
lean -DwarningAsError=true Panel.lean
python3 check.py
```

Lean exits silently on success. The Python output lists switch settings in order 1, 2, 5, 6, followed by counts of distinct outputs, distinct input/output pairs and the local minimum. The common minima are encoded as masks 55 and 59, then 23 and 27. Column 1 is the low bit.

## Experiment

Each setting generates 45 rows from three levels (0–2), five tests (0–4) and three actions. A column is flagged when both level and test meet its thresholds.

| Column | Minimum level | Minimum test | Change when switched |
|---|---:|---:|---|
| 1 | 2 | 4 | Test threshold becomes 3 |
| 2 | 0 | 3 | Level threshold becomes 1 |
| 3, 4 | 1 | 4 | Fixed |
| 5, 6 | 1 | 2 | Level threshold becomes 3, disabling that column |

Action 0 returns the empty set, action 1 all flagged columns, action 2 only flagged columns among 5 and 6. Deduplicate the **outputs** before projection. A panel works if intersecting each distinct output with it leaves the same number of distinct outputs. Preserving input/output pairs would be a different objective.

## Proof guide

* In Panel.lean, Recode.leftWorks and rightWorks establish feasibility. Recode.universalNecessary uses the two settings with exactly one of 5 and 6 disabled. Each forces retention of the other column. Columns 3 and 4 always coincide.
* Ordered.minimum uses the setting with 6 alone disabled to bound all solutions. Ordered.enoughA and enoughJ check the two minima across the restricted family.
* Panels are canonical subsequences of the six columns. The bounds concern this finite model only. Changing a threshold requires rechecking both the proof and the mask implementation.

The code and documentation were prepared with AI assistance. No external datasets are needed.
