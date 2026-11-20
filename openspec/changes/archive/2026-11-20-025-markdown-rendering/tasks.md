# Tasks

Every visual check needs a display and the operator's eyes. It is made against
`markdown-samples/sample.md` beside `sample.org`. Those files are untracked and
never committed. All edits are in `config/doom/my/markdown-beautify.el`.

## 1. Remove what fights editing

- [x] 1.1 Delete markup hiding and the per-line reveal:
  - `my/current-line`
  - `my/unhide-current-line`
  - `my/refontify-on-linemove`
  - `my/markdown-unhighlight`
  - its `markdown-mode-hook` entry

  Doom leaves `markdown-hide-markup` at `nil`, which was confirmed at runtime,
  so nothing has to switch it off.

  Look:
  - moving the cursor never changes the layout
  - the struck-through word on line 3 is full height (runtime showed hiding
    was what shrank it)

  Validation: `cd ~/NixOS && f=config/doom/my/markdown-beautify.el && ! grep -qE 'unhide-current-line|refontify-on-linemove|markup-hiding|hide-markup|hide-urls|post-command-hook' $f && echo HIDING-GONE`

- [x] 1.2 Replace `my/setup-markdown-faces` and its `doom-load-theme-hook`
  entry with face specs that only inherit:
  - `markdown-header-face-N` from `org-level-N`
  - `markdown-code-face` from `org-block`
  - `markdown-inline-code-face` from `org-code`

  Load `org-faces` for this, not `org` or `org-modern`. Checking
  `(featurep 'org)` in Doom cannot tell the two apart, because Doom loads org
  at idle, so the check runs in a bare Emacs.

  Look: the headings match the org sample's colours. Switching theme
  (`SPC h t`) recolours both modes.
  Validation: `cd ~/NixOS && f=config/doom/my/markdown-beautify.el && grep -q 'org-level-1' $f && ! grep -qE 'doom-load-theme-hook|doom-color' $f && emacs -Q --batch --eval "(progn (require 'org-faces) (princ (if (featurep 'org) 'ORG-LOADED 'FACES-INHERIT)))"`

## 2. Render like org

- [x] 2.1 Give the opening and closing fence lines `org-block-begin-line` and
  `org-block-end-line`, extended to the full width. Hide nothing.

  Look: each block shows a dim bar with its language above it
  and a dim bar below. `x` on a backtick deletes that backtick.
  Validation: `cd ~/NixOS && grep -q 'org-block-begin-line' config/doom/my/markdown-beautify.el && echo FENCES-STYLED`

- [x] 2.2 Add buffer-local font-lock keywords in `markdown-mode-hook` that
  give each table row a `display` glyph for every pipe, and each separator
  row a glyph for every character:
  - pipes become `│`
  - in the separator row, `-` and `:` become `─`, and pipes become `├ ┼ ┤`

  Add `display` to `font-lock-extra-managed-props` in the same hook. Match
  only lines inside a table: use `markdown-table-at-point-p`, or a regex
  anchored at the start of the line.

  Look:
  - the table shows rules in `org-table`'s colour
  - adding a word to a cell and pressing `TAB` re-aligns it
  - `C-u C-x =` on a rule still reports `|`
  - deleting the table leaves no glyphs behind

  Validation: `cd ~/NixOS && grep -q 'font-lock-extra-managed-props' config/doom/my/markdown-beautify.el && echo TABLE-RULES`

- [x] 2.3 Extend the same keywords to show list checkboxes `[ ]` and
  `[x]`/`[X]` as `☐` and `☒` in `org-checkbox`. Match only after a list
  marker, so a literal `[x]` in prose stays as it is.

  Look:
  - both task lines show glyphs like the org sample
  - `C-c C-x C-x` (or Doom's toggle) still flips the box
  - `[x]` in a sentence is untouched

  Validation: `cd ~/NixOS && grep -q '☐' config/doom/my/markdown-beautify.el && echo CHECKBOXES`

## Unreconciled

## Workflow follow-up

- Delete `markdown-samples/` once the operator has signed off.
- Archive after review.
