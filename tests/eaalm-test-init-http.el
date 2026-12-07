;;; eaalm-test-init-http.el --- Whose Lisp a request may run  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)

(defvar verb-mode nil)
(declare-function eaalm-verb-ask-trust "init-http" ())

(defun eaalm-test-verb (trusted answer &optional no-file)
  "Use Verb in a file, one in `trusted-content' if TRUSTED is non-nil.
ANSWER is the answer if Emacs asks.  With NO-FILE, in a buffer without
a file, as Magit shows a file of another revision.  Return (ASKED ON),
where ON says whether Verb went on, with the mode left on."
  (eaalm-test-with-directory directory
    (let ((trusted-content (and trusted (list (abbreviate-file-name directory))))
          (asked nil))
      (with-temp-buffer
        (unless no-file
          (set-visited-file-name (expand-file-name "api.org" directory) t))
        (setq-local verb-mode t)
        (cl-letf (((symbol-function 'y-or-n-p)
                   (lambda (_prompt) (setq asked t) answer))
                  ((symbol-function 'verb-mode)
                   (lambda (_arg) (setq verb-mode nil))))
          (let ((on (condition-case nil
                        (progn (eaalm-verb-ask-trust) t)
                      (user-error verb-mode))))
            (set-buffer-modified-p nil)
            (list asked on)))))))

(ert-deftest init-http-a-strangers-request-asks-before-it-runs-lisp ()
  "Sending a request evaluates what is between its braces.
A file that came with a checkout could do anything that way, so it waits
for a yes.  After a no the mode is off again: left on, the next key would
send without asking."
  (eaalm-test-define 'init-http 'verb)
  (should (equal '(t nil) (eaalm-test-verb nil nil)))
  (should (equal '(t t) (eaalm-test-verb nil t)))
  (should (equal '(nil t) (eaalm-test-verb t nil)))
  (should (equal '(t nil) (eaalm-test-verb nil nil t))))

;;; eaalm-test-init-http.el ends here
