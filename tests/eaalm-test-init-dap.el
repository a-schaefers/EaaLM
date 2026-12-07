;;; eaalm-test-init-dap.el --- What F7 does  -*- lexical-binding: t; -*-

;;; Commentary:

;; F7 starts a debugger whatever is installed, may download one, and may
;; compile the program first.  Here is which debugger it picks, and what
;; it must never do on the way.  dape itself is not needed.

;;; Code:

(require 'eaalm-helper)
(provide 'dape)
(defvar dape-adapter-dir)
(defvar my/dape-adapters)
(defvar my/dape-fetchers)
(defvar my/dape-fetch-declined)
(defvar my/debug-plain-debuggers)
(eaalm-test-define 'init-dap 'dape)

(defun eaalm-test--choose (usable answers)
  "Return the config F7 picks for TypeScript, and what it asked.
USABLE are the configs whose adapter is installed, ANSWERS what the user
says to each question in turn."
  (let ((asked nil))
    (cl-letf (((symbol-function 'my/dape-usable-p)
               (lambda (name) (memq name usable)))
              ((symbol-function 'my/dape-fetcher-installed-p) #'ignore)
              ((symbol-function 'my/dape-fetcher-ready-p) #'always)
              ((symbol-function 'my/dape-fetch) #'ignore)
              ((symbol-function 'y-or-n-p)
               (lambda (prompt)
                 (push prompt asked)
                 (pop answers))))
      (with-temp-buffer
        (setq major-mode 'typescript-ts-mode)
        (list (my/dape-choose) (length asked))))))

(ert-deftest init-dap-which-adapter ()
  "The first one installed, in order of preference.  A missing one that is
preferred is offered first, once: no means no for the whole session."
  (let ((my/dape-fetch-declined nil))
    (should (equal '(js-debug-tsx 0)
                   (eaalm-test--choose '(js-debug-tsx js-debug-node) nil)))
    (should (equal '(fetching 1) (eaalm-test--choose nil '(t))))
    (should (equal '(js-debug-node 1)
                   (eaalm-test--choose '(js-debug-node) '(nil))))
    (should (equal '(js-debug-node 0)
                   (eaalm-test--choose '(js-debug-node) nil)))
    (should (equal '(nil 0) (eaalm-test--choose nil nil)))))

(ert-deftest init-dap-a-fetched-adapter-is-one-that-is-used ()
  "The lists name each other's entries by hand.  A fetcher for a config
that no language has would download what F7 never starts."
  (let ((configs (apply #'append (mapcar #'cdr my/dape-adapters))))
    (pcase-dolist (`(,id . ,plist) my/dape-fetchers)
      (ert-info ((symbol-name id))
        (should (seq-intersection (plist-get plist :configs) configs))
        (should (= 1 (seq-count (lambda (key) (plist-get plist key))
                                '(:script :open-vsx :command))))))))

(ert-deftest init-dap-a-build-never-overwrites-the-projects-files ()
  "F7 in foo.c builds foo, and the directory may have a foo already: a
launcher script, say, that is in no repository."
  (eaalm-test-with-directory directory
    (let ((file (expand-file-name "foo" directory)))
      (should (equal file (my/dape-c-program file)))
      ;; A program some compiler wrote can be built again.
      (let ((coding-system-for-write 'binary))
        (write-region "\177ELF\2\1" nil file nil 'silent))
      (should (equal file (my/dape-c-program file)))
      (write-region "#!/bin/sh\n" nil file nil 'silent)
      (should (equal (concat file ".debug") (my/dape-c-program file)))
      (make-directory (concat file ".debug"))
      (should (equal (concat file ".debug2") (my/dape-c-program file))))))

(ert-deftest init-dap-a-remembered-command-forgets-where-to-stop ()
  "F7 offers the last command line again, but whether to stop at the
start depends on the breakpoints there are now, not on last time's."
  (should (equal '(:program "a" :args ["-x"] :stopOnEntry nil)
                 (my/dape-refresh-stop
                  '(:program "a" :stopOnEntry t :args ["-x"])
                  '(:program "b" :stopOnEntry nil)))))

;;; eaalm-test-init-dap.el ends here
