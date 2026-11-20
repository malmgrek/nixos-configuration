;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Quit Emacs without asking for confirmation
(setq confirm-kill-emacs nil)

;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets.
;; Read from the environment so no personal address is committed to this public
;; repository. Set NAME and EMAIL outside the repo, e.g. in ~/.profile, which
;; `git` also honours for commit authorship.
(setq user-full-name (or (getenv "NAME") "")
      user-mail-address (or (getenv "EMAIL") ""))

;; Fonts
;; Points, scaled by the pinned dpi.
(setq doom-font (font-spec :family "monospace" :size 10.5))

;; Add custom themes directory to load path
(add-to-list 'custom-theme-load-path
             (expand-file-name "my/themes" doom-user-dir))

;; Theme
;; Read at startup rather than interpolated, so editing this file needs no
;; rebuild. LIGHT_MODE is set from `lightMode.enable` in options.nix.
(setq doom-theme
      (if (equal (getenv "LIGHT_MODE") "1") 'doom-one-light 'doom-vibrant))

;; Markdown beautification
(load! "my/markdown-beautify")

;; Org setup
(setq org-directory "~/Documents/org/"
      org-journal-file (concat org-directory "journal.org"))
(after! org
  (add-to-list 'org-capture-templates
               '("J" "Custom journal" entry (file+olp+datetree org-journal-file)
                 "* %<%H:%M> %?\n")))

;; For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;;
;; Set 2-space indentation for web
;; ~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~~
;;
(setq-default
 ;; JavaScript
 js-indent-level 2                    ; built-in js-mode
 js2-basic-offset 2                   ; js2-mode (Doom default for JS)
 js3-indent-level 2                   ; js3-mode
 ;; TypeScript
 typescript-indent-level 2            ; typescript-mode
 typescript-ts-mode-indent-offset 2   ; tree-sitter TypeScript
 ;; Web mode (HTML/JS/CSS in one)
 web-mode-markup-indent-offset 2      ; HTML indentation
 web-mode-css-indent-offset 2         ; CSS indentation in <style>
 web-mode-code-indent-offset 2        ; JS indentation in <script>
 web-mode-attr-indent-offset 2        ; HTML attribute indentation
 web-mode-attr-value-indent-offset 2  ; HTML attribute value indentation
 ;; HTML
 sgml-basic-offset 2                  ; built-in SGML/HTML mode
 ;; CSS/SCSS/SASS
 css-indent-offset 2                  ; CSS
 scss-indent-offset 2                 ; SCSS
 sass-indent-offset 2                 ; SASS
 ;; JSON
 js-json-indent-level 2)              ; JSON files (uses js-mode)


;;
;; AI settings
;; ~~~~~~~~~~~
;;

;; Editor AI reaches only the server declared in home/default.nix (see the
;; README's Editor AI section); nothing here names a host, model or key.
(defun my/herostratos-env (var)
  "Value of session variable VAR, which declares the editor LLM server."
  (or (getenv var) (user-error "%s is unset; see the README's Editor AI section" var)))

(defun my/herostratos-key ()
  "The server's API key, read from its file on every request."
  (with-temp-buffer
    (insert-file-contents (my/herostratos-env "HEROSTRATOS_API_KEY_FILE"))
    (string-trim (buffer-string))))

(use-package! gptel
  :config
  ;; gptel ships a ChatGPT backend as the default. Dropped before the reads
  ;; below, so a failed read leaves no backend rather than a cloud one.
  (setq gptel--known-backends nil
        gptel-backend nil)
  (let ((url (url-generic-parse-url (my/herostratos-env "HEROSTRATOS_BASE_URL")))
        (model (intern (my/herostratos-env "HEROSTRATOS_MODEL"))))
    (setq gptel-default-mode 'markdown-mode
          gptel-use-tools nil ; gptel defaults to t; nil keeps the model from calling any tool
          gptel-model model
          gptel-backend (gptel-make-openai "Local"
                          :protocol (url-type url)
                          :host (format "%s:%d" (url-host url) (url-port url))
                          :endpoint (concat (url-filename url) "/chat/completions")
                          :key #'my/herostratos-key
                          :stream t
                          :models (list model)))))

;; Inline completion: off at startup; `SPC t C' turns it on for the session.
(use-package! minuet
  :commands minuet-auto-suggestion-mode
  :config
  ;; The provider's default endpoint is a cloud one. Cleared before the reads
  ;; below, so a failed read leaves no endpoint rather than that one.
  (setq minuet-provider 'openai-compatible)
  (plist-put minuet-openai-compatible-options :end-point nil)
  (let ((base (my/herostratos-env "HEROSTRATOS_BASE_URL"))
        (model (my/herostratos-env "HEROSTRATOS_MODEL")))
    (plist-put minuet-openai-compatible-options :end-point (concat base "/chat/completions"))
    (plist-put minuet-openai-compatible-options :model model))
  (plist-put minuet-openai-compatible-options :api-key #'my/herostratos-key)
  ;; Reasoning would spend a suggestion's small token budget before any code.
  ;; Engines differ in which switch they honour (MTPLX only the second).
  (minuet-set-optional-options minuet-openai-compatible-options :reasoning_effort "none")
  (minuet-set-optional-options minuet-openai-compatible-options
                               :chat_template_kwargs '(:enable_thinking :false))
  (map! :map minuet-active-mode-map
        "<backtab>" #'minuet-accept-suggestion
        "C-<iso-lefttab>" #'minuet-accept-suggestion-line
        "C-n" #'minuet-next-suggestion
        "C-p" #'minuet-previous-suggestion))

(define-globalized-minor-mode my/minuet-global-mode minuet-auto-suggestion-mode
  (lambda () (when (derived-mode-p 'prog-mode 'text-mode) (minuet-auto-suggestion-mode 1)))
  :group 'minuet)

(map! :leader :desc "AI completion (session)" "t C" #'my/minuet-global-mode)

;;
;; Nerd trees
;; ~~~~~~~~~~
;;

(after! treemacs
  ;; Reduce icon size for compact LazyVim-style appearance
  (setq treemacs-nerd-icons-icon-size 0.8)
  ;; Set treemacs window width
  (setq treemacs-width 40))

(after! neotree
  (setq neo-theme (if (display-graphic-p) 'nerd-icons)))

;;
;; LSP mode customizations
;; ~~~~~~~~~~~~~~~~~~~~~~~

(load! "my/lsp-booster")

(use-package! lazy-ruff
  ;; Enable automatic ruff formatting on save in Python buffers
  ;; :hook (python-mode . lazy-ruff-mode)
  ;; Don't lint, only format
  :config
  (setq lazy-ruff-only-format-block t
        lazy-ruff-only-format-region t
        lazy-ruff-only-format-buffer t))

(after! lsp-pyright
  (setq lsp-pyright-type-checking-mode "strict"
        ;; Override specific rules to be warnings instead of errors
        lsp-pyright-diagnostic-severity-overrides
        '(("reportDeprecated" . "warning")
          ("reportMissingTypeStubs" . "warning")
          ("reportMissingParameterType" . "warning")
          ("reportUnknownMemberType" . "warning")
          ("reportUnknownParameterType" . "warning")
          ("reportUnknownArgumentType" . "warning")
          ("reportUnknownVariableType" . "warning"))))

(after! lsp-ui
  (setq lsp-ui-sideline-enable t
        lsp-ui-sideline-show-hover nil
        lsp-ui-sideline-show-code-actions nil
        lsp-ui-sideline-show-diagnostics t
        lsp-ui-sideline-ignore-duplicate t
        lsp-ui-sideline-delay 0.5
        lsp-ui-sideline-update-mode 'line))
