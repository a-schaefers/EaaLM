;;; eaalm-test-init-schemes.el --- When Racket may read a file  -*- lexical-binding: t; -*-

;;; Commentary:

;; To check a Racket file is to expand its macros, and a macro is a program:
;; a file you only opened to read would run.  So it is checked in trusted
;; content, like everything else that runs a project's code.

;;; Code:

(require 'eaalm-helper)

(eaalm-test-define 'init-schemes 'racket-mode)

(defvar racket-program "racket")

(defun eaalm-test-racket-checked-p (file trusted)
  "Return t if FILE is checked as it opens, with TRUSTED for `trusted-content'."
  (let ((trusted-content trusted)
        (checked nil))
    (cl-letf (((symbol-function 'racket-xp-mode)
               (lambda (&rest _) (setq checked t))))
      (with-temp-buffer
        (setq buffer-file-name file
              buffer-file-truename (abbreviate-file-name (file-truename file)))
        (eaalm-racket-xp)
        (set-buffer-modified-p nil)
        (setq buffer-file-name nil)))
    checked))

(ert-deftest init-schemes-a-racket-file-runs-only-where-you-trust-it ()
  "And without a Racket a file still opens: checking it would be an error."
  (eaalm-test-with-directory directory
    (let ((file (expand-file-name "cart.rkt" directory))
          (here (list (abbreviate-file-name
                       (file-name-as-directory (file-truename directory))))))
      (write-region "" nil file)
      (eaalm-test-with-programs '("racket")
        (should-not (eaalm-test-racket-checked-p file nil))
        (should (eaalm-test-racket-checked-p file here)))
      (eaalm-test-with-programs nil
        (should-not (eaalm-test-racket-checked-p file here))))))

;;; eaalm-test-init-schemes.el ends here
