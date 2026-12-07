;;; eaalm-test-init-direnv.el --- When the project's PATH is there  -*- lexical-binding: t; -*-

;;; Commentary:

;; A language server or a linter may be on the project's PATH only.  Both
;; are looked for once, while the file opens, so the environment has to be
;; there before: it is a matter of the order of the hooks.

;;; Code:

(require 'eaalm-helper)

;; What the module uses of envrc, which is not installed here.
(defvar envrc-command-map (make-sparse-keymap))
(define-minor-mode envrc-mode
  "Put the project's directory on `exec-path', in this buffer."
  :global nil
  (setq-local exec-path '("/project/bin")))
(define-globalized-minor-mode envrc-global-mode envrc-mode
  (lambda () (envrc-mode 1))
  :group 'eaalm-test)
(provide 'envrc)

(ert-deftest init-direnv-the-projects-path-is-there-first ()
  "The linter is looked for in a mode hook, the server right after them."
  (let ((found nil)
        (prog-mode-hook nil)
        (after-change-major-mode-hook nil)
        (change-major-mode-after-body-hook nil)
        (elpaca-after-init-hook nil))
    (cl-letf (((symbol-function 'eaalm-flymake-maybe)
               (lambda () (push (cons 'linter exec-path) found)))
              ((symbol-function 'eglot-autostart-maybe)
               (lambda () (push (cons 'server exec-path) found))))
      ;; As a start does: init-lsp, then this module, then Elpaca is done.
      (add-hook 'prog-mode-hook #'eaalm-flymake-maybe)
      (add-hook 'after-change-major-mode-hook #'eglot-autostart-maybe)
      (eaalm-test-configure 'init-direnv 'envrc)
      (run-hooks 'elpaca-after-init-hook)
      (with-temp-buffer
        (prog-mode)))
    (should (equal '((linter "/project/bin") (server "/project/bin"))
                   (nreverse found)))))

;;; eaalm-test-init-direnv.el ends here
