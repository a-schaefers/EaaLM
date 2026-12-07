;;; init-env.el --- environment variables and PATH (env-manager) -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Environment variables and PATH through lib/env-manager.el.

;;; Code:

;; env-manager applies these once, when it loads.
(use-package env-manager
  :load-path "lib"
  :ensure nil
  :demand t
  :init
  (setq eaalm-env '((EDITOR . "emacsclient")
                    (VISUAL . "$EDITOR")
                    (PAGER  . "cat"))
        eaalm-path-insert '("~/bin"
                            "~/.local/bin"
                            "~/.cargo/bin"
                            "~/go/bin")
        eaalm-path-append '()))

(provide 'init-env)
;;; init-env.el ends here
