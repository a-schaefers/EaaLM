;;; eaalm-test-early-init.el --- What early-init.el takes away and gives back  -*- lexical-binding: t; -*-

;;; Commentary:

;; For a fast start, early-init.el turns off garbage collection and most
;; file name handlers while init runs.  Both must come back, or Emacs
;; grows without bound and cannot open a remote file.

;;; Code:

(require 'eaalm-helper)

(defvar eaalm-gc-cons-threshold)

(defun eaalm-test--start (body)
  "Load early-init.el as a start does, then call BODY.
The hooks and `gc-cons-threshold' are the test's own, and the real
`file-name-handler-alist' is put back afterwards."
  (let ((handlers (default-toplevel-value 'file-name-handler-alist))
        (gc-cons-threshold 800000)
        (after-init-hook nil)
        (emacs-startup-hook nil)
        (package-enable-at-startup t))
    (unwind-protect
        (progn
          (makunbound 'eaalm-startup--file-name-handlers)
          (set-default-toplevel-value
           'file-name-handler-alist
           '(("\\`/[^/:|]+:" . tramp-file-name-handler)
             ("\\.gpg\\'" . epa-file-handler)
             ("\\.gz\\'" . jka-compr-handler)))
          (load (expand-file-name "early-init.el" eaalm-test-root) nil t)
          (funcall body))
      (set-default-toplevel-value 'file-name-handler-alist handlers))))

(ert-deftest eaalm-test-early-init-handlers-come-back ()
  "Init runs without TRAMP's handlers, and gets all of them back after.
A handler a package adds during init stays, and comes first, as when it
is added to the whole list.  Compressed and encrypted files keep theirs
throughout."
  (eaalm-test--start
   (lambda ()
     (should (equal (mapcar #'cdr (default-toplevel-value 'file-name-handler-alist))
                    '(epa-file-handler jka-compr-handler)))
     (add-to-list 'file-name-handler-alist '("\\`/x:" . eaalm-test-handler))
     (run-hooks 'after-init-hook)
     (should (equal (mapcar #'cdr (default-toplevel-value 'file-name-handler-alist))
                    '(eaalm-test-handler tramp-file-name-handler
                      epa-file-handler jka-compr-handler))))))

(ert-deftest eaalm-test-early-init-gc-comes-back ()
  "No garbage collection during init; the runtime threshold once idle.
A threshold that init set, in lisp.d say, is the user's and stays."
  (cl-letf (((symbol-function 'run-with-idle-timer)
             (lambda (_secs _repeat function &rest args)
               (apply function args))))
    (eaalm-test--start
     (lambda ()
       (should (= gc-cons-threshold most-positive-fixnum))
       (run-hooks 'emacs-startup-hook)
       (should (= gc-cons-threshold eaalm-gc-cons-threshold))))
    (eaalm-test--start
     (lambda ()
       (setq gc-cons-threshold 12345678)
       (run-hooks 'emacs-startup-hook)
       (should (= gc-cons-threshold 12345678))))))

(defvar eaalm-startup-gc-backstop-seconds)

(ert-deftest eaalm-test-early-init-gc-comes-back-during-a-long-init ()
  "A first start that installs packages is never idle until it is over.
Garbage collection comes back anyway, while init still waits on a
process, so memory does not grow for the whole install."
  (let ((eaalm-startup-gc-backstop-seconds 0.2))
    (eaalm-test--start
     (lambda ()
       (should (= gc-cons-threshold most-positive-fixnum))
       ;; Init waiting for Elpaca's builds: no idle time, no startup hook.
       (let ((process (start-process "build" nil "sleep" "1")))
         (while (process-live-p process)
           (accept-process-output process 0.1)))
       (should (= gc-cons-threshold eaalm-gc-cons-threshold))))))

;;; eaalm-test-early-init.el ends here
