;;; eaalm-test-init-lsp.el --- Code keys and linters, with and without a server  -*- lexical-binding: t; -*-

;;; Commentary:

;; Language servers and linters are optional layers.  Every code key has
;; to do something sensible without one, and nothing may run a project's
;; code before the user trusts it.

;;; Code:

(require 'eaalm-helper)
(require 'eglot)
(require 'eglot-autostart)
(require 'flymake)
(require 'sh-script)
(eaalm-test-define 'init-lsp 'eglot 'prog-mode 'flymake)
;; The shell's server, as at a start.
(eaalm-test-init 'init-langs)

(defvar eaalm-code-keys)

(defun eaalm-test--reach (command capabilities)
  "Return the function COMMAND ends in when the server has CAPABILITIES.
nil CAPABILITIES means that no server runs.  The result is `user-error'
when COMMAND signals one, and `prompt' when it asks for a new name."
  (catch 'reached
    (cl-flet ((reach (function) (lambda (&rest _) (throw 'reached function))))
      (cl-letf (((symbol-function 'eglot-managed-p)
                 (lambda () (and capabilities t)))
                ((symbol-function 'eglot-server-capable)
                 (lambda (&rest wanted) (memq (car wanted) capabilities)))
                ((symbol-function 'call-interactively)
                 (lambda (function &rest _) (throw 'reached function)))
                ((symbol-function 'read-string) (reach 'prompt))
                ((symbol-function 'eglot-show-call-hierarchy)
                 (reach 'eglot-show-call-hierarchy))
                ((symbol-function 'eglot-format-buffer)
                 (reach 'eglot-format-buffer))
                ((symbol-function 'indent-region) (reach 'indent-region)))
        (condition-case nil
            (funcall command)
          (user-error 'user-error))))))

(ert-deftest init-lsp-a-code-key-works-with-and-without-a-server ()
  "It asks the server when that can do it, and otherwise something else.
Only what nothing else can do is an error.  A server that runs but lacks
the capability is no different from none."
  (pcase-dolist
      (`(,command ,capability ,with ,without)
       '((eaalm-rename-symbol :renameProvider eglot-rename prompt)
         (eaalm-format-dwim :documentFormattingProvider
                            eglot-format-buffer indent-region)
         (eaalm-find-type-definition :typeDefinitionProvider
                                     eglot-find-typeDefinition xref-find-definitions)
         (eaalm-find-implementations :implementationProvider
                                     eglot-find-implementation xref-find-references)
         (eaalm-who-calls :callHierarchyProvider
                          eglot-show-call-hierarchy xref-find-references)
         (eaalm-calls-who :callHierarchyProvider
                          eglot-show-call-hierarchy user-error)
         (eaalm-code-actions :codeActionProvider eglot-code-actions user-error)))
    (ert-info ((symbol-name command))
      (should (rassq command eaalm-code-keys))
      (with-temp-buffer
        (insert "name")
        (should (eq with (eaalm-test--reach command (list capability))))
        (should (eq without (eaalm-test--reach command '(:somethingElse))))
        (should (eq without (eaalm-test--reach command nil)))))))

(ert-deftest init-lsp-only-linters-that-read-run-on-untrusted-code ()
  "Flymake runs a backend outside `trusted-content' only if it is safe.
shellcheck, ruff and pyflakes read the file.  The others load a
project's configuration, which is code, or build it."
  (dolist (form (cdr (memq :config (car (eaalm-test-forms 'init-lsp 'flymake)))))
    (when (eq (car-safe form) 'dolist)
      (eval form t)))
  (pcase-dolist (`(,backend . ,safe) '((sh-shellcheck-flymake . t)
                                       (python-flymake . t)
                                       (ruby-flymake-auto . nil)
                                       (lua-ts-flymake-luacheck . nil)
                                       (rust-ts-flymake . nil)
                                       (elisp-flymake-byte-compile . nil)))
    (ert-info ((symbol-name backend))
      (should (eq safe (and (get backend 'flymake-always-safe) t))))))

(ert-deftest init-lsp-diagnostics-have-one-source ()
  "A server brings its own, so the linter is for where none will start.
Outside `trusted-content' none does, installed or not."
  (pcase-dolist (`(,programs ,trusted ,linter)
                 '((("shellcheck")                        t   t)
                   (("shellcheck" "bash-language-server") t   nil)
                   (("shellcheck" "bash-language-server") nil t)
                   (()                                    t   nil)))
    (with-temp-buffer
      (setq buffer-file-name "/p/a.sh"
            major-mode 'bash-ts-mode)
      (let ((eglot-autostart-mode t)
            (on nil))
        (cl-letf (((symbol-function 'trusted-content-p) (lambda () trusted))
                  ((symbol-function 'flymake-mode) (lambda (_) (setq on t))))
          (eaalm-test-with-programs programs
            (eaalm-flymake-maybe)))
        (setq buffer-file-name nil)
        (ert-info ((format "%s, trusted: %s" programs trusted))
          (should (eq linter on)))))))

(ert-deftest init-lsp-shellcheck-believes-the-first-line ()
  "`bash-ts-mode' calls every script bash, and then an array in a
#!/bin/sh script, which breaks it, would pass."
  (with-temp-buffer
    (insert "#!/bin/sh\na=(1 2)\n")
    (setq-local sh-shell 'bash)
    (eaalm-linter-setup "shellcheck")
    (should (eq 'sh sh-shell))))

;;; eaalm-test-init-lsp.el ends here
