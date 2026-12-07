;;; init-direnv.el --- a project's own environment, with direnv -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; A project with an .envrc file (https://direnv.net) has its own PATH and
;; variables in the buffers of its files, and only there (envrc): the
;; language server, the linter, the formatter, the compiler, the terminal
;; and git get the project's virtualenv, Nix shell or bin directory.
;;
;;   C-c e a     allow this project's .envrc; needed once, and again
;;               after each change to it
;;   C-c e d     deny it again
;;   C-c e r     load it again, when what it reads has changed
;;   C-c e l     what direnv said: start here when something is missing
;;
;; An .envrc is a shell script.  It runs only after you allowed exactly
;; this text, here or with "direnv allow" in a shell; until then the echo
;; area says "denied".  That is direnv's own protection: it is the same in
;; `trusted-content' and outside.
;;
;; A server that only the project has does not start by itself in a buffer
;; that was open before C-c e a: C-c l l starts it there.
;;
;; The first file opened in a project waits for direnv.  When that takes
;; long (Nix), C-g lets it go on in the background (a second one may be
;; needed, when another buffer waits too).
;;
;; Needs direnv on PATH.  Without it nothing happens.

;;; Code:

(use-package envrc
  :ensure t
  :defer t
  :preface
  (defun eaalm-envrc-before-mode-hooks ()
    "Set the environment before the mode hooks run, not after them.
The linter is looked for in a mode hook (`eaalm-flymake-maybe'), and the
server right after them (`eglot-autostart'): both on the project's PATH.
For `envrc-global-mode-hook'."
    (remove-hook 'after-change-major-mode-hook
                 #'envrc-global-mode-enable-in-buffer)
    (if envrc-global-mode
        (add-hook 'change-major-mode-after-body-hook
                  #'envrc-global-mode-enable-in-buffer)
      (remove-hook 'change-major-mode-after-body-hook
                   #'envrc-global-mode-enable-in-buffer)))
  :hook ((elpaca-after-init . envrc-global-mode)
         (envrc-global-mode . eaalm-envrc-before-mode-hooks))
  :bind-keymap ("C-c e" . envrc-command-map))

(provide 'init-direnv)
;;; init-direnv.el ends here
