;;; init-schemes.el --- Scheme and Racket -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.rkt\'

;;; Commentary:
;;
;; Scheme with Geiser, which talks to a running Guile, and Racket with
;; racket-mode.  Both with paredit, as Emacs Lisp and Common Lisp have it
;; (init-lisp), and with SLIME's keys where they do the same:
;;
;;   C-c C-z   the REPL and back        C-x C-e   eval the sexp before point
;;   C-M-x     eval the definition      C-c C-r   eval the region
;;   C-c C-k   load the file (Racket: run it)
;;   C-c C-d d documentation            M-.       the definition
;;
;; On the system, optional: guile and racket.  Racket's own checks (errors
;; on their line, what a name is bound to, C-c # r to rename) need its
;; package drracket-tool-text-lib, which a full Racket has.
;;
;; Reading a file never runs it.  Guile starts when you ask, and to check
;; a Racket file is to expand its macros, which runs code of the file's:
;; that happens in `trusted-content' only.
;;
;; Nothing here is personal.

;;; Code:

;; Scheme.  Another implementation is its own package, for the user file:
;; (use-package geiser-chez :ensure t :defer t).  C-c C-s picks one for the
;; buffer, and the default keeps a file from asking which as it opens.
(use-package geiser-guile
  :ensure t
  :defer t
  :custom
  (geiser-default-implementation 'guile))

(use-package geiser-mode
  :ensure nil
  :defer t
  :preface
  (defun eaalm-scheme-definition ()
    "Go to the definition of the symbol at point.
The REPL knows where when one runs; without one, the tags do."
    (interactive)
    ;; xref asks for a name unless this is its own command.
    (setq this-command (if (geiser-repl--connection*)
                           #'geiser-edit-symbol-at-point
                         #'xref-find-definitions))
    (call-interactively this-command))
  :bind (:map geiser-mode-map
         ("M-." . eaalm-scheme-definition))
  :config
  ;; C-. is not Geiser's to take: init-actions has it, and M-` completes a
  ;; module's name too.
  (keymap-unset geiser-mode-map "C-." t)
  (keymap-unset geiser-repl-mode-map "C-." t))

;; Racket.  C-c C-d d is the documentation in every language; here C-c C-d
;; is a command, and has to go before it can be a prefix.  C-c C-d m opens
;; the manual in the browser.
(use-package racket-mode
  :ensure t
  :defer t
  :preface
  (defun eaalm-racket-xp ()
    "Check this buffer as it is edited, if its code may run.
`racket-xp-mode' expands the macros of the file and of all it requires,
so only in `trusted-content'."
    (when (and (trusted-content-p) (executable-find racket-program))
      (racket-xp-mode)))
  :hook (racket-mode . eaalm-racket-xp)
  :config
  (keymap-unset racket-mode-map "C-c C-d" t)
  (keymap-set racket-mode-map "C-c C-d m" #'racket-documentation-search))

(use-package racket-xp
  :ensure nil
  :defer t
  :config
  (keymap-unset racket-xp-mode-map "C-c C-d" t)
  (keymap-set racket-xp-mode-map "C-c C-d d" #'racket-xp-describe)
  (keymap-set racket-xp-mode-map "C-c C-d C-d" #'racket-xp-describe)
  (keymap-set racket-xp-mode-map "C-c C-d m" #'racket-xp-documentation))

;; In the files; a REPL keeps its own RET, which paredit would take.
(use-package paredit
  :ensure nil
  :defer t
  :hook ((scheme-mode racket-mode) . enable-paredit-mode))

(provide 'init-schemes)
;;; init-schemes.el ends here
