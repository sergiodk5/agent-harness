# Improving skills

Every shared skill ends with a pointer here. Skills improve from real use, not from guessing.

## During a run: record findings
Note a `skill-finding:` (in your working notes, not in the files) whenever reality diverged from the skill:
- You had to ask the user something the skill should have answered.
- A step failed or didn't apply as written.
- A workaround took more than ~2 attempts.
- The user corrected you on something the skill should encode, or a reviewer stated a principle worth keeping.
- The skill should have triggered but didn't (or triggered when it shouldn't).

**Don't record:**
- one-off quirks of this task
- cases where the skill was right and you missed it
- pure taste

## After the run: propose, don't apply
If there are findings, list them at the end of your reply, grouped by skill:
```
skill-finding: <skill-name>
  What happened: <1 line>
  Proposed change: <edit to SKILL.md / reference / evals, 1–2 lines>
```
Apply edits only after the user agrees. Then edit the canonical file in `.agents/skills/<name>/`:
- Add missed trigger phrasings to `evals/trigger-eval.json`.
- Run the validator: `bash .agents/skills/create-skill/scripts/validate_skill.sh .agents/skills/<name>`.

If the gap is in a tool the skill wraps (a CLI or API bug), don't bend the skill around it silently. Add a short, removable warning with the workaround, and mention that the issue should be reported upstream.
