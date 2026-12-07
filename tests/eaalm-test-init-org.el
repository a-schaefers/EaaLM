;;; eaalm-test-init-org.el --- When Org asks  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'org)

(defvar trusted-content)
(declare-function eaalm-org-babel-ask-p "init-org" (language body))

(defun eaalm-test-init-org--run (trusted)
  "Run a code block, in `trusted-content' if TRUSTED is non-nil.
Answer no if it asks.  Return the questions and the block's result."
  (eaalm-test-with-directory directory
    (let ((trusted-content (and trusted (list directory)))
          (questions 0)
          (result nil))
      (cl-letf (((symbol-function 'yes-or-no-p)
                 (lambda (&rest _) (cl-incf questions) nil)))
        (with-current-buffer (find-file-noselect
                              (expand-file-name "a.org" directory))
          (insert "#+begin_src emacs-lisp\n(+ 40 2)\n#+end_src\n")
          (goto-char (point-min))
          (setq result (org-babel-execute-src-block))
          (set-buffer-modified-p nil)
          (kill-buffer)))
      (list questions result))))

(ert-deftest init-org-asks-before-a-strangers-code ()
  "A block runs at once only where the user said that code may."
  (let ((org-confirm-babel-evaluate #'eaalm-org-babel-ask-p))
    (eaalm-test-define 'init-org 'org)
    (should (equal (eaalm-test-init-org--run t) '(0 42)))
    (should (equal (eaalm-test-init-org--run nil) '(1 nil)))))

(ert-deftest init-org-keeps-always-ask ()
  "Who sets `org-confirm-babel-evaluate' to t is asked everywhere.
That is Org's default too, so the module must not take it for unset."
  (let ((org-confirm-babel-evaluate t))
    (eaalm-test-configure 'init-org 'org)
    (should (equal (eaalm-test-init-org--run t) '(1 nil)))))

;;; eaalm-test-init-org.el ends here
