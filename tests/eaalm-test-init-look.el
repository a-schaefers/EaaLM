;;; eaalm-test-init-look.el --- What the look loads, and when  -*- lexical-binding: t; -*-

;;; Commentary:

;; The look is the slowest module of the start.  The theme, the frame and
;; the tab bar must be there when the frame shows; what only acts later
;; (smooth scrolling, the clock, the current function in the header line)
;; waits until Emacs has been idle a second.

;;; Code:

(require 'eaalm-helper)

(ert-deftest eaalm-test-init-look-extras-wait ()
  "Smooth scrolling, the clock and which-func load once Emacs is idle.
They are built in, so nothing but their forms decides when they load."
  (let ((timers nil))
    (cl-letf (((symbol-function 'run-with-idle-timer)
               (lambda (secs _repeat &rest _)
                 (push secs timers))))
      (eaalm-test-configure 'init-look 'pixel-scroll 'time 'which-func))
    (should-not (featurep 'pixel-scroll))
    (should-not (featurep 'time))
    (should-not (featurep 'which-func))
    (should (equal timers '(1 1 1)))))

(ert-deftest eaalm-test-init-look-breadcrumbs-before-which-func ()
  "A file opened in the first second has breadcrumbs, with no function.
which-func is not loaded yet, and the header line must not fail."
  (eaalm-test-define 'init-look 'which-func)
  (should-not (boundp 'which-func-current))
  (with-temp-buffer
    (setq buffer-file-name (expand-file-name "x.el" temporary-file-directory))
    (should (string-match-p "x\\.el" (eaalm-breadcrumbs)))))

;;; eaalm-test-init-look.el ends here
