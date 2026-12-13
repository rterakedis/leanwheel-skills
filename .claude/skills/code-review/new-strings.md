# Strings shipped vs approved (Pass D)

Read when the story has a `### New Strings` section. That list is the owner's approval, given in one batch when the story was written (DD-88). What counts as a user-facing string is defined once, in create-story → Write Story File → **New Strings**; it is not redefined here.

**What the diff ships.** Every user-facing string the diff adds or rewords, verbatim. On an Apple project the String Catalog already lists them, so use that list instead of extracting a second one: the added or changed keys of a CHECK this review ran (`skills/sync-string-catalog/SKILL.md`), else the `.xcstrings` hunks in the diff (dev-story commits the synced catalog). Take any string the catalog does not hold, and every string on other stacks (templates, locale files, UI code, messages a CLI or API shows its user), from the diff itself.

**Compare** each one with `### New Strings`, verbatim. `none` approves nothing.
- All approved → `STRINGS SHIPPED: match`.
- Any missing from the list, or worded differently → `STRINGS SHIPPED: {n} unapproved — "{text}" {file:line}; …`. Beside a reworded string, name the approved text it replaced.

Each unapproved string is a LOW `[Decision]` finding (ac-coverage): the owner approves it as shipped, which is recorded under `### New Strings`, or gives the wording, which becomes a patch. Do not reword it yourself, and do not accept it silently. A copy change is outside the fix-now ceiling.

An approved string the diff never ships is not reported here. It is Pass D's missing-implementation check.
