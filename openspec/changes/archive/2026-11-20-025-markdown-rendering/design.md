# Design

## Decisions

| # | Decision | Why |
| - | -------- | --- |
| 1 | Faces inherit core org faces (`org-level-N`, `org-table`, `org-block`, `org-block-begin-line`, `org-checkbox`), never `org-modern`'s | The theme defines these, so both modes change together on a theme switch, and the `doom-load-theme-hook` re-apply goes away. Core faces come from `org-faces`, which loads without org or `org-modern`: cheap, though Doom loads org at idle anyway. |
| 2 | Code fences are only coloured, never hidden or replaced | Nothing in a fence is hidden, so nothing there has to reappear: every character stays where an evil motion expects it, and cursor movement cannot shift the layout. The fence still reads as a dim full-width bar with the language name, the `src` label's role in org. |
| 3 | Table rules are drawn character for character (`\|`→`│`, `-`→`─`, junctions `┼ ├ ┤`) with a `display` property | Each glyph takes the place of exactly one character, so columns line up with the file and `markdown-table-align` on `TAB` keeps working. The separator row stays a visible rule rather than an empty line. |
| 4 | Glyphs come from font-lock keywords added in `markdown-mode-hook`, with `display` in `font-lock-extra-managed-props` | Font-lock clears and re-applies them as the text changes, so `\|` typed into a cell renders at once, and a deleted table leaves no glyphs behind. Overlays would need their own cleanup. |
| 5 | Checkboxes swap the whole `[ ]` / `[x]` for one glyph | Unlike table rules, this changes the line's width, which is accepted because it never changes while the cursor moves. Toggling still works on the underlying text. |
| 6 | No markup hiding at all, and so no reveal | A per-element reveal, org-appear style, was built and tried: markers appearing and vanishing made the text jump while moving through a line. Leaving markup visible also keeps strikethrough at full height, which hiding shrank. |

## Context

See `proposal.md` -- Why. Today `config/doom/my/markdown-beautify.el` holds:
- hand-coloured heading faces, re-applied on every theme load, plus a grey,
  smaller `#` delimiter face. That override is dropped too, so delimiters take
  `markdown-mode`'s default, like the rest of the heading.
- a code-block background derived from the theme
- markup hiding with a per-line reveal that re-fontifies the buffer on every
  line change

`config.el` loads it with `load!`.

## Reaching the built system

Nothing reaches the NixOS system: `config/doom` is a live directory (dotfiles
spec), so the decision lives in `markdown-beautify.el` alone and takes effect
when Emacs restarts. A reader looks for it by grepping
`font-lock-extra-managed-props` or `org-level-` there.

If the file were removed, markdown would fall back to stock `markdown-mode`
under Doom, which is today's look without the colours and without the hiding.

Without decision 1 written down, a later edit could reasonably "fix" the
inheritance by depending on `org-modern`, which would load all of org for the
first markdown buffer.

## Risks / Trade-offs

- `markdown-mode`'s source is outside the jail, so which faces and
  properties it sets is checked at runtime against the sample, not read.
- The fence and checkbox keywords also match inside code blocks, so a
  `- [x]` line in a code example shows ☐/☒. This is accepted because only the
  display changes, never the text; table rules are limited by
  `markdown-table-at-point-p`, which skips code.
- None of this can be checked without a display. → Each task names what the
  operator looks at in the untracked markdown/org sample pair used for the
  comparison.
