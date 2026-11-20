;;; markdown-beautify.el --- Org-like look for markdown -*- lexical-binding: t; -*-

;; Inherits core org faces so markdown follows the theme the way org does. See
;; openspec change 025-markdown-rendering for why it hides no markup.

(after! markdown-mode
  ;; Defines the org-* faces without loading org itself.
  (require 'org-faces)

  (custom-set-faces!
    '(markdown-header-face-1 :inherit org-level-1)
    '(markdown-header-face-2 :inherit org-level-2)
    '(markdown-header-face-3 :inherit org-level-3)
    '(markdown-header-face-4 :inherit org-level-4)
    '(markdown-header-face-5 :inherit org-level-5)
    '(markdown-header-face-6 :inherit org-level-6)
    '(markdown-code-face :inherit org-block)
    '(markdown-inline-code-face :inherit org-code))

  ;; ponytail: an escaped \| inside a cell is drawn as a rule too; skip
  ;; backslash-preceded pipes if that ever shows up in real tables.
  (defun my/markdown-draw-tables (limit)
    "Draw box rules over the pipes and separator rows of tables up to LIMIT."
    (while (re-search-forward "^[ \t]*|.*$" limit t)
      (let ((bol (match-beginning 0))
            (eol (match-end 0)))
        (when (save-excursion (goto-char bol) (markdown-table-at-point-p))
          (let* ((sep (save-excursion
                        (goto-char bol)
                        (looking-at-p "[ \t]*|[ \t]*:?-[-:| \t]*$")))
                 (pipes (save-excursion
                          (goto-char bol)
                          (let (ps)
                            (while (search-forward "|" eol t)
                              (push (1- (point)) ps))
                            ps)))
                 (first (car (last pipes)))
                 (last (car pipes)))
            (save-excursion
              (goto-char bol)
              (while (re-search-forward (if sep "[-:|]" "|") eol t)
                (let* ((p (match-beginning 0))
                       (glyph (cond ((not (eq (char-after p) ?|)) "─")
                                    ((not sep) "│")
                                    ((= p first) "├")
                                    ((= p last) "┤")
                                    (t "┼"))))
                  (put-text-property p (1+ p) 'display
                                     (propertize glyph 'face 'org-table)))))))))
    nil)

  (defun my/markdown-org-look ()
    (setq-local font-lock-extra-managed-props
                (cons 'display font-lock-extra-managed-props))
    (font-lock-add-keywords
     nil
     '(;; A fence naming a language opens a block; a bare one is taken as the
       ;; close, since telling a bare opening fence apart needs block parsing.
       ("^[ \t]*\\(?:```\\|~~~\\)[ \t]*[^`~ \t\n].*\n?"
        0 'org-block-begin-line prepend)
       ("^[ \t]*\\(?:```\\|~~~\\)[ \t]*\\(?:\n\\|\\'\\)"
        0 'org-block-end-line prepend)
       (my/markdown-draw-tables)
       ("^[ \t]*\\(?:[-+*]\\|[0-9]+[.)]\\)[ \t]+\\(\\[[ xX]\\]\\)"
        1 (list 'face 'org-checkbox
                'display (if (equal (match-string 1) "[ ]") "☐" "☒"))
        prepend))
     'append))

  (add-hook 'markdown-mode-hook #'my/markdown-org-look))
