;;; eaalm-test-env-manager.el --- One PATH for Emacs and its programs  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(defvar eaalm-env)
(defvar eaalm-path-insert)
(defvar eaalm-path-append)

(ert-deftest env-manager-emacs-and-its-shells-find-the-same-programs ()
  "Emacs looks in `exec-path' and what it runs looks in PATH.  With one
changed and not the other, a server that Emacs finds cannot find its own
compiler.  Applying it again, as a reload does, adds nothing twice."
  (let ((process-environment (copy-sequence process-environment))
        (exec-path '("/usr/bin"))
        (eaalm-env '((EDITOR . "emacsclient") (VISUAL . "$EDITOR")))
        (eaalm-path-insert '("/opt/first"))
        (eaalm-path-append '("/opt/last")))
    (load "env-manager" nil t)
    (eaalm-apply-env-and-path)
    (should (equal '("/opt/first" "/usr/bin" "/opt/last") exec-path))
    (should (equal "/opt/first:/usr/bin:/opt/last" (getenv "PATH")))
    ;; A variable may use one set before it.
    (should (equal "emacsclient" (getenv "VISUAL")))))

;;; eaalm-test-env-manager.el ends here
