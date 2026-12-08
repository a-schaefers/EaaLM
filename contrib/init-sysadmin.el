;;; init-sysadmin.el --- systemd units, nginx, justfiles -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.\(?:service\|socket\|timer\|mount\|path\|target\)\'
;; Handles: /nginx/sites-\(?:available\|enabled\)/
;; Handles: \(?:\`\|/\)[Jj]ustfile\'\|\.just\'

;;; Commentary:
;;
;; The files of looking after a machine: its services (systemd units,
;; drop-ins and Podman's quadlets), its web server (nginx) and its chores
;; (a justfile of commands).  Each opens in its own mode, with its language
;; server when that is on PATH (init-lsp).  No global keys:
;;
;;   F5     in a systemd unit: check it with systemd-analyze
;;   C-c '  in a justfile: edit the recipe at point as shell
;;
;; Nothing has to be installed.  Used when on PATH: systemd-lsp, just-lsp,
;; systemd-analyze.  Nothing is personal.

;;; Code:

;; Units, drop-ins and Podman's quadlets are .ini files to Emacs, and the
;; package for them is no longer maintained: systemd-lsp completes and
;; explains the directives, and F5 checks a unit (not a drop-in or a
;; quadlet) without it.
(use-package conf-mode
  :ensure nil
  :defer t
  :mode (("\\.\\(?:automount\\|container\\|kube\\|link\\|mount\\|netdev\\|network\
\\|nspawn\\|path\\|pod\\|scope\\|service\\|slice\\|socket\\|swap\\|target\\|timer\
\\|volume\\)\\(?:\\.d/[^/]+\\.conf\\)?\\'"
          . eaalm-systemd-mode)
         ("/systemd/[^/]+\\.conf\\'" . eaalm-systemd-mode))
  :preface
  (define-derived-mode eaalm-systemd-mode conf-unix-mode "systemd"
    "Major mode for systemd units and the other files systemd reads."
    ;; systemd-analyze verify takes units only, not drop-ins or quadlets.
    (when (and buffer-file-name
               (string-match-p
                (concat "\\.\\(?:automount\\|mount\\|path\\|scope\\|service"
                        "\\|slice\\|socket\\|swap\\|target\\|timer\\)\\'")
                buffer-file-name))
      (setq-local compile-command
                  (concat "systemd-analyze verify "
                          (shell-quote-argument
                           (file-local-name buffer-file-name))))))
  (put 'eaalm-systemd-mode 'eglot-language-id "systemd"))

;; nginx: 4 spaces, as its own configuration files.
(use-package nginx-mode
  :ensure t
  :defer t
  :mode "/nginx/sites-\\(?:available\\|enabled\\)/")

;; Just: recipes 4 in, as just --fmt; what is in a recipe, as typed.  Not
;; just-ts-mode: it takes the indentation out of a script in a recipe.
;; This one does it to a region, where Python would change its meaning:
;; off, so without just-lsp C-c l f leaves a justfile alone.
(use-package just-mode
  :ensure t
  :defer t
  :mode "\\.just\\'"
  :preface
  (defun eaalm-just-style ()
    "Never indent the lines of a justfile together, in this buffer."
    (setq-local indent-region-function #'ignore))
  :hook (just-mode . eaalm-just-style))

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers '((just-mode) ("just-lsp")))
  (add-to-list 'eglot-autostart-servers '((eaalm-systemd-mode) ("systemd-lsp"))))

(provide 'init-sysadmin)
;;; init-sysadmin.el ends here
