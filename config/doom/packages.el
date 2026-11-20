;; packages.el -*- lexical-binding: t; -*-

;; gptel
(package! gptel :recipe (:nonrecursive t))

;; Inline completion on the editor LLM server
(package! minuet)

;; Ruff
(package! lazy-ruff
  :recipe (:host github :repo "christophermadsen/emacs-lazy-ruff" :files ("*.el")))

;; Icons
(package! nerd-icons)
