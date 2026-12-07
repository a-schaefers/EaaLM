;;; eaalm-test-init-focus.el --- What C-c z puts back  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)

(defvar olivetti-mode)
(declare-function eaalm-focus "init-focus" ())

(ert-deftest init-focus-undoes-itself-when-turned-on-twice ()
  "A mode hook may turn it on in a buffer where C-c z already did.
What was hidden the first time is what has to come back."
  (eaalm-test-define 'init-focus 'olivetti)
  (with-temp-buffer
    (setq-local header-line-format "breadcrumbs"
                display-line-numbers t)
    (dolist (olivetti-mode '(t t))
      (eaalm-focus)
      (should-not (or mode-line-format header-line-format
                      display-line-numbers)))
    (let ((olivetti-mode nil))
      (eaalm-focus))
    (should (equal "breadcrumbs" header-line-format))
    (should display-line-numbers)
    ;; Not a copy: the buffer follows the default again.
    (should-not (local-variable-p 'mode-line-format))))

;;; eaalm-test-init-focus.el ends here
