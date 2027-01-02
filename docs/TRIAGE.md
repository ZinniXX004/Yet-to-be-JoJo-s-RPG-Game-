# Issue and defect handling

This project simulates battles deterministically. A seed plus a command sequence
reproduces a fight exactly, on any machine, forever. That has one consequence
that governs everything below: **an unreproducible bug report here is a report
that was written badly, not a hard problem.** The reproduction standard is
therefore strict, because meeting it is cheap.

---

## 1. Three classes of report

| Class | Means | Goes to |
| --- | --- | --- |
| **Defect** | The code does something other than what it says it does | An issue, `type: bug` |
| **Balance finding** | The code is correct and the numbers are wrong | An issue, `type: balance`, and eventually an entry in [BALANCE-LOG.md](BALANCE-LOG.md) |
| **Task** | Planned work from [ROADMAP.md](ROADMAP.md) | An issue, `type: task`, linked to its milestone |

The distinction matters more than it looks. "The boss is too easy" is not a
defect and must never be fixed by editing code; "the boss takes damage from its
own ally" is a defect and must never be fixed by editing `data/`. Filing one as
the other is the fastest way to a wrong fix.

---

## 2. Labels

Create these once in *Issues → Labels*, or run
[`tools/setup_labels.ps1`](../tools/setup_labels.ps1) (§7); the issue forms
apply them automatically.

| Label | Colour | Use |
| --- | --- | --- |
| `type: bug` | `d73a4a` | Behaviour contradicts documented intent |
| `type: balance` | `0e8a16` | Measured win rate, or an encounter that is not the fight it claims to be |
| `type: task` | `1d76db` | Planned milestone work |
| `type: docs` | `0075ca` | Documentation only |
| `area: core` | `5319e7` | `rpg-core`: rules, scheduler, resolution, AI, RNG |
| `area: bridge` | `8250df` | `rpg-bridge`: the FFI boundary |
| `area: godot` | `478cbf` | `src/game/`: scenes, GDScript, presentation |
| `area: content` | `006b75` | `data/*.json` |
| `area: ci` | `444444` | Workflows, gates, tooling |
| `sev: blocker` | `b60205` | `main` is broken, or a release cannot be cut |
| `sev: major` | `d93f0b` | A feature is unusable; no acceptable workaround |
| `sev: minor` | `fbca04` | Wrong but survivable |
| `needs: repro` | `e4e669` | Cannot be acted on until a seed is supplied |
| `wontfix` | `ffffff` | Closed deliberately, with the reason written in the issue |

Severity is about consequence, not annoyance. A cosmetic label that says
`Defeat` on a win is `sev: major`, because the player cannot tell what happened.

Every issue should end triage with **one `type:`, one `area:`, and, for a
defect, one `sev:`**. Anything else is a queue that cannot be filtered.

---

## 3. What a defect report must contain

A report without the first three items gets `needs: repro` and nothing else:

1. **The seed**, and the encounter or matchup id.
2. **The command sequence**, or a statement that the battle ran unattended. The game
   writes it to `last_battle.json`, which has the seed and the version too. Attach it
   before the next battle replaces it
   ([where it is](DEVELOPMENT.md#31-choosing-the-encounter-and-the-seed)).
3. **The version**: a tag such as `v0.3.0`, or a commit SHA.
4. Expected behaviour, quoting the document or doc-comment that states it.
5. Observed behaviour, pasted verbatim: console output, panic message, or the
   relevant lines of the event log. Not a description of the output.

The fastest reproduction for anything below the UI is the harness itself:

```powershell
cd src
cargo run -q -p rpg-core --bin balance -- --only matchup.dio_boss --json --no-fail
```

If the harness reproduces it, the Godot layer is not involved and
`area: godot` is the wrong label.

---

## 4. What a balance finding must contain

A balance claim is a measurement or it is an opinion:

1. The `balance` report, pasted, not summarised.
2. Which declared band in `data/matchups.json` the number contradicts.
3. The commit the numbers were produced at.

And one warning that has already caught this project out: **a rules change resets
the series.** RNG draw order is part of the rules, so after any edit to `ai.rs`,
`resolve.rs` or `battle.rs`, the same seed no longer produces the same battle.
Numbers measured across that boundary are not comparable, and comparing them
anyway produces a confident, wrong conclusion. Say which side of the boundary
your numbers come from.

Remember what the harness is and is not. It plays worse than a competent player,
and 300 seeds leave about 6 percentage points of noise either way, so 44% and 48%
are the same reading. A finding that depends on a smaller difference is not a
finding.

---

## 5. Triage rules

1. **Reproduce before you diagnose.** A theory formed before the seed runs is a
   guess wearing a lab coat.
2. **Label the area from where it reproduces**, not from where it was noticed. A
   wrong damage number noticed in Godot is `area: core` if the harness shows it
   too.
3. **A defect that reaches `main` gets a regression test in the same PR.** Every
   entry in the `### Fixed` sections of [CHANGELOG.md](../CHANGELOG.md) exists
   because something was not covered; a fix without a test invites the same bug
   back under a different name.
4. **A balance finding gets a log entry, with the prediction written before the
   run.** Seven of nine predictions in `0.3.0` were wrong. That number is only
   knowable because the predictions were written down first.
5. **Do not widen a band to make CI green.** The gate exists to contradict you.
   Widening it on the day it does its job converts the harness into decoration.
6. **Close with a reason.** `wontfix` is legitimate; a silent close is not.

---

## 6. Where a report is not the right tool

- **Tooling absent on your machine** (`pwsh`, `typos`, `cargo deny` not found)
  is a setup step, not a defect. See
  [DEVELOPMENT.md](DEVELOPMENT.md#5-troubleshooting), which lists every one of
  these that has actually happened here.
- **A transient network failure** in `cargo deny check`, `git push` or the
  `markdown links` job is not a defect either. Re-run it. If it recurs, it
  becomes `area: ci` with the job log attached.
- **A question about how something works** belongs in a discussion or a
  documentation issue. If the answer is not in `docs/`, that absence is the
  defect.

---

## 7. Creating the labels

Fourteen labels typed by hand is fourteen chances to mistype one, and a
mistyped label fails silently: the form still opens the issue, the label is
simply absent, and nothing anywhere reports it. Prefer the script:

```powershell
cd C:\Users\Jeremia\Yet-to-be-JoJo-s-RPG-Game-
.\tools\setup_labels.ps1 -WhatIf   # prints what it would do, changes nothing
.\tools\setup_labels.ps1           # applies the table in section 2
gh label list --repo ZinniXX004/Yet-to-be-JoJo-s-RPG-Game-
```

It needs the GitHub CLI, once:

```powershell
winget install --id GitHub.cli
# restart the shell so gh lands on PATH, then:
gh auth login
```

The script is idempotent: it uses `gh label create --force`, so running it
again repairs a label whose colour or description was edited by hand, and adds
nothing twice. It never deletes anything, so GitHub's seven default labels
(`bug`, `enhancement`, `question`, and so on) survive. **Delete those by hand.**
Leaving them means two labels mean "bug", which is how a triage query starts
missing issues.

If you would rather not install the CLI, *Issues → Labels → New label* takes
the three columns of the section 2 table directly. It is the same result, more
slowly.

---

## 8. How the issue forms actually behave

Four things about `.github/ISSUE_TEMPLATE/` are not obvious, and three of them
look like bugs the first time you meet them.

**They only take effect from the default branch.** That is `development`, set
in [RELEASING.md](RELEASING.md) section 4, so an edit to a form or to
`pull_request_template.md` is live as soon as its pull request merges there.
It does not wait for a release to reach `main`.

**A form is a questionnaire, not a wrapper.** Each `id` in the YAML becomes a
`### heading` in the issue body, with the answer underneath. That is why the
fields are worth arguing about: a field that exists gets answered, and a field
that does not exist gets left out, every time. `validations: required: true`
means GitHub refuses to open the issue until the box is filled, which is the
entire mechanism forcing a seed into every defect report.

**Labels in the `labels:` list are applied on submission.** `bug_report.yml`
applies `type: bug` **and** `needs: repro`, deliberately: a report starts
unproven, and you remove `needs: repro` once you have reproduced it yourself.
The area and severity are not in the list, because only triage can decide them
honestly: the reporter says where they noticed the problem, which is often not
where it lives.

**`config.yml` disables blank issues.** Every report therefore arrives in one of
the three shapes above. The contact links route setup problems to
`DEVELOPMENT.md` and open questions to Discussions, so the tracker stays a list
of things that can be closed.

To change a form, edit the YAML and open a PR like any other change. The forms
are not link-checked (lychee reads Markdown only) and not spellchecked as prose,
so a broken relative path inside a form will not fail CI; check those by hand.
