;;; init-env.el --- environment variables and PATH (env-manager) -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Environment variables and PATH, through lib/env-manager.el, for Emacs
;; and everything it starts.  An Emacs started from a desktop does not read
;; your shell's files, so what a shell adds to PATH has to be said here.
;;
;; Yours go in ~/.personal.el, and are added to the ones below:
;;
;;   (setq eaalm-path-insert '("~/.local/share/mise/shims") ; before the rest
;;         eaalm-path-append '("/opt/tool/bin")             ; after the rest
;;         eaalm-env '((GOPATH . "$HOME/go")))
;;
;; To try one in a running Emacs, set it the same way and evaluate
;; (eaalm-apply-env-and-path).

;;; Code:

(use-package env-manager
  :load-path "lib"
  :ensure nil
  :demand t
  :init
  ;; The last one wins, so the personal file's come after these.
  (setq eaalm-env
        (delete-dups
         (append '((EDITOR . "emacsclient")
                   (VISUAL . "$EDITOR")
                   (PAGER  . "cat"))
                 (bound-and-true-p eaalm-env)))
        eaalm-path-insert
        (delete-dups
         (append
          ;; Homebrew's, which an Emacs started from the Dock does not have.
          (when (eq system-type 'darwin)
            (list "/usr/local/bin" "/opt/homebrew/bin"))
          (list "~/bin" "~/.local/bin" "~/.cargo/bin" "~/go/bin")
          (bound-and-true-p eaalm-path-insert)))
        eaalm-path-append (bound-and-true-p eaalm-path-append)))

(provide 'init-env)
;;; init-env.el ends here
