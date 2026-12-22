# LeanUN · Article 27 of the United Nations Charter in Lean 4

**When can mandatory abstention change a UN Security Council vote?** LeanUN formalizes voting in the modern 15-member Council. It separates the recorded tally, the duty of a party to a dispute to abstain, and the result if every designated party complies.

## Key findings

### Voting rules and formal proofs

- **Article 27 in Lean 4.** We formalized the rules for procedural and non-procedural votes, the permanent members’ veto and the duty of parties to a dispute to abstain.
- **An exact test for passage.** We proved [necessary and sufficient conditions](#when-does-compliance-change-the-result) for mandatory abstention to turn a failed non-procedural vote into passage.
- **Abstention can reverse a result in either direction.** It can remove a decisive veto or cost a proposal its ninth affirmative vote.
- **Compliance alone cannot prevent deadlock.** A proposal still fails if another permanent member’s negative vote stands or fewer than nine affirmative votes remain.

### Historical analysis

- **69 vetoed draft resolutions.** We examined Security Council votes dating back to 1993 and assessed which Council members might qualify as parties to each dispute.
- **Six potential reversals.** Under the broadest interpretation tested in the initial analysis, six drafts would have passed if all designated parties had abstained and every other vote had stayed fixed.
- **Only three cases overlapped.** A second, AI-assisted classification also identified six drafts under the broadest assumptions. Only three appeared in both selections.

### Which cases distinguish competing interpretations?

- **45 combinations produced six outcome patterns.** For the original six cases, we varied the scope of the rule, the test for party status and the treatment of the challenged vote. Under the initial classification, only six distinct sets of drafts would pass.
- **The tally conceals legal disagreements.** Recording both the duty to abstain and the outcome distinguished 14 patterns where passage alone distinguished six.
- **Five cases are necessary and sufficient.** A researcher choosing cases in advance needs five of the original six to preserve every distinction between outcomes within each of the 16 classifications tested.
- **An ordering assumption reduces the minimum to four.** If excluding case 5 from the rule’s scope also requires excluding case 6, four cases suffice across the 12 remaining classifications. No three do.

Lean verifies the consequences of the stated assumptions. The historical classifications remain open to legal review. The public repository includes the [abstract six-case model](PANELS.md) and its proofs. The [de-identified data for all 69 drafts](data/drafts.csv) and [replication guide](data/README.md) let readers recompute the reported counts.

## When does compliance change the result?

For a failed non-procedural ballot with at least nine affirmative votes, compliance turns failure into passage if and only if all three conditions hold.

1. The decision falls under Chapter VI or Article 52(3).
2. Every permanent member voting against the proposal is among the parties required to abstain.
3. The affirmative votes lost to abstention do not exceed the original margin above nine.

See [A27.criterion](Article27.lean). The theorem quantifies over every ballot and every choice of parties in the model. It covers multiple permanent negatives and the loss of affirmative votes from elected members.

## One ballot, several legal questions

Suppose fourteen members vote yes and one permanent member votes no. The checked example [worked_example](Bridge.lean) gives the following outcomes.

| Question or assumption | Yes | Result |
| --- | ---: | --- |
| Procedural question | 14 | Pass |
| Non-procedural question, recorded votes | 14 | Fail |
| Chapter VI, only the permanent dissenter must abstain and complies | 14 | Pass |
| Outside the proviso, same member designated | 14 | Fail |
| Chapter VI, only one elected supporter must abstain and complies | 13 | Fail |

Changing a vote to abstention can also defeat a proposal that passed. With exactly nine affirmative votes, losing one leaves eight. See [reversal_down and loss_iff](LeanUN.lean).

## From Charter text to code

The [Security Council’s voting guide](https://main.un.org/securitycouncil/en/content/voting-system) reproduces Article 27 and explains the treatment of permanent-member abstention. The [UN Charter](https://www.un.org/en/about-us/un-charter/full-text) supplies the references to Chapter VI and Article 52(3).

| Legal question | Formal representation |
| --- | --- |
| Article 27(1) · one vote per member | A ballot assigns one value to each of 15 seats. Indices 0–4 are permanent, 5–14 elected. |
| Article 27(2) · procedural decisions | `procedure_nine` proves that nine affirmative votes suffice and are necessary. |
| Article 27(3) · other decisions | `passes false` requires nine affirmative votes and no permanent negative. This follows Council practice on abstentions. |
| Article 27(3) · mandatory abstention | `duty` selects parties for the two specified bases. `fixed_iff_complies` characterizes when imposing compliance leaves the ballot unchanged. |
| Counterfactual result | `recount_iff` tracks both remaining support and veto coverage. `A27.same_mask` compares the two legal bases for an identical party set. |

**Scope.** This is a partial formalization of the Charter. Legal basis and party status are inputs. Lean checks what follows from those inputs. It cannot decide which states are parties, who may disregard a ballot, or whether a breach invalidates a vote. Replacing votes is a compliance experiment. Historical decisions retain their recorded status. A missing vote contributes neither support nor a veto in the optional tally model. This convention does not establish compliance by an absent member.

## How the six-case model works

[Panel.lean](Panel.lean) studies six abstract cases. Three assumptions about scope, five tests of party status and three treatments of the ballot give 45 combinations. Two combinations may produce identical outcomes despite different views of the underlying duty.

Cases 3 and 4 always give the same outcome in this model. Either can stand in for the other. Cases 5 and 6 can look equally interchangeable until a classification excludes just one of them. The [proof guide and parameter table](PANELS.md) show why the order of exclusion matters.

[Bridge.lean](Bridge.lean) proves when a single-seat intervention selected by a panel row corresponds to passage. It requires an initially failed ballot, coverage of every permanent negative and enough remaining affirmative votes. The panel column in the CSV links those six coordinates to the full sample. Source identifiers, narrative annotations and the manuscript remain outside this repository.

## Reproduce

Install Lean 4.19.0 with Lake. The project uses only the Lean standard library. Use Python 3.10+ to reproduce the empirical results. No third-party Python packages are required.

```sh
git clone https://github.com/iluvcashnhash/LeanUN.git
cd LeanUN
python3 reproduce.py
python3 -m unittest -v
python3 check.py
lake build
```

Start with `results/screens.csv` to compare the two readings. [reproduce.py](reproduce.py) regenerates 2,208 ballot scenarios, 180 fixed-panel profiles and the 16-setting sensitivity analysis. See the [data dictionary](data/README.md) for assumptions and limits of de-identification.

Lake checks [LeanUN](LeanUN.lean), [Article27](Article27.lean), [Panel](Panel.lean) and [Bridge](Bridge.lean). Python checks the panel minima independently using bit masks. It does not validate legal classifications.

## Research notes

The panel experiment is a downstream application of the voting model. Keeping legal inputs separate from tally rules allows a researcher to change one interpretation without rewriting the counting proofs. AI assisted with code, documentation and internal checks. This is an independent research project with no UN affiliation.
