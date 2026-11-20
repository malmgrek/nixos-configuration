## Why

Markdown buffers in Doom Emacs look and edit worse than org buffers in the same
editor, which `org-modern` renders well. Tables show raw pipes and dashes. Code
fences are hidden outright, so a block has no visible start, end or language,
and the per-line reveal in `config/doom/my/markdown-beautify.el` makes them
appear and vanish as the cursor crosses them, shifting the layout mid-edit.
Checkboxes stay raw, headings use a hand-picked palette unrelated to org's, and
struck-through text renders at a smaller height than the line around it.

## What Changes

- Tables draw vertical rules over their pipes and a horizontal rule over the
  separator row, as org tables do. The file's text is unchanged.
- Code fences are never hidden. Each stays on screen as one dim line naming
  the block's language, in the style of org's `src` label, so moving the
  cursor across a block never changes the layout.
- `[ ]` and `[x]` display as ☐ and ☒.
- Heading faces inherit org's `org-level-N`, replacing the hand-set palette.
- Strikethrough renders at the surrounding text's height.
- **Removed:** markup hiding and the per-line reveal (`my/unhide-current-line`,
  `my/refontify-on-linemove`). Emphasis markers, link URLs and heading `#`s
  stay visible. Org hides them and reveals the element under the cursor, but
  hiding was tried here with a per-element reveal and dropped: markers
  appearing and vanishing mid-line made the text jump, and plain markup is
  the simpler thing to edit.

## Capabilities

No capability's behaviour changes: this is editor styling, and no spec covers
the editor's appearance. `.openspec.yaml` sets `skip_specs: true`.

## Impact

`config/doom/my/markdown-beautify.el` only. It sits in a live directory, so the
change applies on Emacs restart with no rebuild and no `doom sync`. No new
package.

Out of scope:
- proportional fonts and a centred column
- inline images
- heading icons beyond what org shows
- live preview
- org-mode's own look
- the `valign` package, since org's tables reach their look without it
- any markup hiding or reveal, for the reason above
