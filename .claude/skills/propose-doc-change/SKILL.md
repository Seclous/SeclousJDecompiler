---
name: propose-doc-change
description: Propose a change to project documentation under docs/ (arc42, feature list, UI guidelines) or the root README, and apply it only after explicit user approval. Use whenever code changes, decisions or new findings make any non-CLAUDE.md documentation stale or incomplete.
---

# Propose a documentation change

Project rule (see `CLAUDE.md`): `CLAUDE.md` is self-maintained; **every other doc changes only
after the user explicitly approves it.**

## Steps

1. **Identify** which files are affected (`docs/arc42/*.md`, `docs/*.md`, `README.md`) and why
   (which decision, feature or code change triggered it).
2. **Draft** the change without touching the real files:
   - Small change: show a unified diff or before/after snippets in the chat.
   - Large change or new file: write the draft to the session scratchpad and give its full path.
3. **Ask** for approval with a short summary: the files affected, what changes, and why. Bundle related
   changes into one proposal. Don't mix in unrelated edits.
4. **Wait.** Only an explicit approval ("approved", "go ahead", "yes, apply") counts. If the user
   asks for changes, revise and propose again.
5. **Apply** exactly the approved content, keeping each file's status line
   `> Status: **Approved** (<YYYY-MM-DD>)` with today's date.
6. **Record** it in the `CLAUDE.md` decision log (`<date> | docs: <what> | User approval`).

## Do not

- Edit `docs/` "just to fix a typo" without approval.
- Treat approval of one proposal as approval of later ones.
- Put decisions only in `docs/`: the `CLAUDE.md` decision log is the index of all decisions.
