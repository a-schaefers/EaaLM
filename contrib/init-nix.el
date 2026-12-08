;;; init-nix.el --- Nix -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.nix\'

;;; Commentary:
;;
;; Nix files in nix-ts-mode, indented as nixfmt writes them, also while a
;; let has no in yet.  No keys of their own: the code keys (C-c l) are
;; the core's.
;;
;; Nothing has to be installed to edit: the grammar builds itself (git and
;; a C compiler).  Used when on PATH: nixd or nil, the language server.
;; Nothing is personal.

;;; Code:

;; Nix: 2 spaces, as nixfmt.  The mode's rules need a whole expression, and
;; a let without its in is none yet, so there the line above decides.
(use-package nix-ts-mode
  :ensure t
  :defer t
  :mode "\\.nix\\'"
  :preface
  (defun eaalm-nix-unfinished-p (node parent bol)
    "Return t if the line at BOL is in an expression still being typed.
A new line there may have the whole file as PARENT, and no NODE.
A MATCHER for `treesit-simple-indent-rules'."
    (or (eaalm-treesit-in-error-p node parent bol)
        (and (equal (treesit-node-type parent) "source_code")
             (treesit-node-check parent 'has-error))))
  (defun eaalm-nix-unfinished-column (_node _parent bol)
    "Return the column the line above gives the line at BOL.
One level in after a line that ends with what opens an expression, one
out for in, else and the end of a string, and a closing bracket back at
its opener's line.  An OFFSET for `treesit-simple-indent-rules', from
`column-0'."
    (save-excursion
      (goto-char bol)
      (if (looking-at-p "\\s)")
          (eaalm-brace-level-column bol nix-ts-mode-indent-offset)
        (let ((closes (looking-at-p "\\(?:in\\|else\\)\\_>\\|''")))
          (skip-chars-backward " \t\n")
          (let ((opens (looking-back "\\s(\\|''\\|=\\|\\_<\\(?:let\\|then\\|else\\)"
                                     (line-beginning-position))))
            (max 0 (+ (current-indentation)
                      (if opens nix-ts-mode-indent-offset 0)
                      (if closes (- nix-ts-mode-indent-offset) 0))))))))
  (defun eaalm-nix-ts-style ()
    "Indent Nix as nixfmt does, a let still being typed too, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'nix '((eaalm-nix-unfinished-p column-0 eaalm-nix-unfinished-column))))
  :hook (nix-ts-mode . eaalm-nix-ts-style)
  :config
  (add-to-list 'treesit-language-source-alist
               '(nix "https://github.com/nix-community/tree-sitter-nix" "v0.3.0"))
  (treesit-ensure-installed 'nix))

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers '((nix-ts-mode nix-mode) ("nixd") ("nil"))))

(provide 'init-nix)
;;; init-nix.el ends here
