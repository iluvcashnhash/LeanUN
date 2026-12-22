# Replicating the 69-draft study

[Download the CSV](drafts.csv). Each row represents one Security Council draft vetoed in the study sample, which begins in 1993. The inputs come from the study’s extract of [UN Security Council voting data](https://psdata.un.org/dataset/DPPA-SCVOTES) and two research classifications. The second reading used AI agents assigned disjoint batches without the first labels or recorded votes. The readings differed in their access to supporting material. Agreement measures sensitivity to those choices.

## What is public

The release retains the counts and within-draft relationships needed for a recount. Draft IDs follow a random permutation. There are no document symbols, dates, country names, global seat identifiers, excerpts, narrative annotations or crosswalks. The combination of an unusual tally and a classification can still be recognizable against public records. This extract supports computational replication. Checking the documentary basis of an individual classification would require the source records and the original coding notes.

## Fields

| CSV field | Interpretation |
| --- | --- |
| id | D01 to D69, stable within this release. Numbers carry no chronological meaning. |
| yes, veto | Original affirmative count and number of negative votes by permanent members. The remaining seats neither support the draft nor exercise a veto. |
| group_A, group_B | Whole-draft scope classification in the initial (A) and repeat (B) readings. |
| core_A, core_B | Members with direct opposing claims under each reading, encoded as local masks. |
| wide_A, wide_B | Expanded sets including the core and additional contested links to the dispute. |
| panel | Position 1–6 in the [Lean experiment](../PANELS.md), or 0 outside the original six. |
| named, flag | Binary inputs for substantive naming and the narrower textual remedy. They coincide in the six cases but play different roles. Zero outside the panel is a placeholder. |

### Reading a mask

Each draft has its own 15 positions. Starting at bit zero, place the permanent negatives first, then all affirmative votes, then the remaining seats. Positions within each block are ordered by membership in the four coded sets. This preserves overlaps between the two readings within one draft. Positions cannot track countries between drafts.

For example, with two vetoes and ten affirmative votes, mask 7 selects positions 0, 1 and 2. Both vetoes disappear and the affirmative count falls to nine. Mask 15 also removes a second affirmative, leaving eight. These are examples of the encoding.

## Run from the repository root

Use Python 3.10+ with the standard library. No network access or credentials are required.

```sh
python3 reproduce.py
python3 -m unittest -v
python3 check.py
```

The first command regenerates four files under `results/`. Repeating it replaces those generated files. The tests compare the data-driven six-case calculation with the independent mask model across 16 × 45 combinations. Lean proofs are checked separately with `lake build`.

### Full sample

* **ballots.csv** contains 69 × 4 × 4 × 2 = 2,208 counterfactuals. The first mode letter chooses the scope reading and the second chooses the party reading. For example BA combines repeat scope with initial parties. For eligible drafts all members in the selected mask abstain. The output gives the applied mask, remaining affirmative count, surviving permanent negatives and passage indicator. A draft passes with at least nine affirmative votes and no surviving veto.
* **screens.csv** groups those outcomes by cumulative scope and party test. Each mode has a count and an ID list. Both and either measure intersection and union of AA and BB. The widest O/wide screen gives 6, 4, 8 and 6 drafts in AA, BA, AB and BB. AA and BB share three drafts.

| Scope | Newly included groups |
| --- | --- |
| E | None under the express-only baseline |
| F | F settlement and R regional settlement |
| M | M mixed measures |
| O | O operations and Q inquiries |

I (other), VII (Chapter VII) and VII* (partial Chapter VII) stay excluded. These are assumptions for sensitivity analysis.

### Fixed six and agreement

* **profiles.csv** contains 180 rows, one per mode and combination of three scopes, five party tests and three actions. Only the single permanent dissenter can change its vote here. Suspended and council produce no duty under these inputs. Named uses the naming field. Core and wide test the dissenter’s membership. Recorded keeps the vote, compliance replaces it when required, and flagged additionally requires the textual flag. Duty and passing are six-bit masks with weights 1, 2, 4, 8, 16 and 32 in panel order.
* **summary.json** contains agreement and the panel sweep. Group, tier and vote_pairs report matches, denominator and unweighted Cohen’s kappa. Tier is the first admitting scope or exclusion. Vote pairs compare AA and BB on the same 552 draft/scope/test combinations. Core, wide and joint are match counts, with joint requiring equal tier and both masks. Cross-draft country-level agreement statistics cannot be reconstructed from local seat labels.
* In each setting the four digits switch cases 1, 2, 5 and 6 from A to B. Cases 3 and 4 are invariant for the single-seat test. Counts give distinct passage patterns followed by distinct duty/passage pairs. For each of 64 subsets the script checks whether projection preserves every distinct passage pattern. Free and ordered report the smallest subsets that work simultaneously across all 16 or the restricted 12 settings. The ordered family excludes settings with case 5 switched and case 6 unchanged.

The 69-draft screen reselects cases. The fixed panel keeps the original six. Its sixth position, for example, remains present even when the second reading excludes that draft from scope.
