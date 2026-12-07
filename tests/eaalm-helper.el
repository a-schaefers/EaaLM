;;; eaalm-helper.el --- What the tests share, and how they run  -*- lexical-binding: t; -*-

;;; Commentary:

;; A test file requires this and is run by tests/run, in an Emacs of its
;; own with nothing installed.  A module is a file of `use-package' forms,
;; so a test evaluates the form it is about, and not the whole module:
;; nothing starts a server, and no package is needed.

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'use-package)

(defconst eaalm-test-root
  (file-name-directory
   (directory-file-name (file-name-directory (or load-file-name
                                                 buffer-file-name))))
  "The root of the repository being tested.")

;; Elpaca is not here: `:ensure' installs nothing, and `:load-path "lib"'
;; is relative to the repository, not to the user's own configuration.
(setq user-emacs-directory eaalm-test-root
      use-package-ensure-function #'ignore)

;;;; Configuration forms

(defun eaalm-test-read (file)
  "Return the top-level forms of FILE, a name relative to the repository."
  (with-temp-buffer
    (insert-file-contents (expand-file-name file eaalm-test-root))
    (let ((forms nil))
      (condition-case nil
          (while t (push (read (current-buffer)) forms))
        (end-of-file (nreverse forms))))))

(defun eaalm-test-forms (module package)
  "Return MODULE's `use-package' forms for PACKAGE; fail if it has none."
  (or (seq-filter (lambda (form)
                    (and (eq (car-safe form) 'use-package)
                         (eq (cadr form) package)))
                  (eaalm-test-read (format "modules/%s.el" module)))
      (error "No form for %s in %s" package module)))

(defun eaalm-test-configure (module &rest packages)
  "Evaluate MODULE's `use-package' forms for PACKAGES, as a start does."
  (dolist (package packages)
    (dolist (form (eaalm-test-forms module package))
      (eval form t))))

(defun eaalm-test-define (module &rest packages)
  "Evaluate only the definitions in MODULE's forms for PACKAGES.
Those are the forms after `:preface'.  The package is not loaded or
configured, so it does not have to be installed."
  (dolist (package packages)
    (dolist (form (eaalm-test-forms module package))
      (dolist (definition (seq-take-while
                           #'consp (cdr (memq :preface form))))
        (eval definition t)))))

;;;; Running

(defun eaalm-test--message (result)
  "Return what went wrong in RESULT, an ERT test result, as a string."
  (if (ert-test-result-with-condition-p result)
      (format "%S" (ert-test-result-with-condition-condition result))
    (format "%s" (type-of result))))

(defun eaalm-test--escape (text &optional property)
  "Return TEXT as a GitHub workflow command wants it.
PROPERTY non-nil means TEXT is a property's value, not the message."
  (let ((pairs '(("%" . "%25") ("\r" . "%0D") ("\n" . "%0A"))))
    (dolist (pair (if property
                      (append pairs '((":" . "%3A") ("," . "%2C")))
                    pairs)
                  text)
      (setq text (string-replace (car pair) (cdr pair) text)))))

(defun eaalm-test--line (file name)
  "Return the line of FILE that the test NAME starts on."
  (with-temp-buffer
    (insert-file-contents file)
    (if (re-search-forward (format "^(ert-deftest %s " (regexp-quote name)) nil t)
        (line-number-at-pos)
      1)))

(defun eaalm-test--annotate (file test)
  "Tell GitHub that TEST, in FILE, failed, so the pull request shows it."
  (let ((name (symbol-name (ert-test-name test))))
    (princ (format "::error file=%s,line=%d,title=%s::%s\n"
                   (eaalm-test--escape
                    (file-relative-name file eaalm-test-root) t)
                   (eaalm-test--line file name)
                   (eaalm-test--escape name t)
                   (eaalm-test--escape
                    (truncate-string-to-width
                     (eaalm-test--message (ert-test-most-recent-result test))
                     1000))))))

(defun eaalm-test--bad-p (test)
  "Return t if TEST, which has run, should fail the run.
One that is skipped does in CI: nobody would see that it never runs."
  (let ((result (ert-test-most-recent-result test)))
    (or (not (ert-test-result-expected-p test result))
        (and (getenv "CI") (ert-test-skipped-p result)))))

(defun eaalm-test-run-file ()
  "Run the tests of the file named on the command line, and exit.
A regexp may follow it, for the names of the tests to run.  Exit with 0
only when there were some and none is bad (`eaalm-test--bad-p')."
  (let* ((file (expand-file-name (pop command-line-args-left)))
         (selector (or (pop command-line-args-left) t)))
    (load file nil t t)
    (let* ((stats (ert-run-tests-batch selector))
           (bad (seq-filter #'eaalm-test--bad-p (ert-select-tests selector t))))
      (when (getenv "GITHUB_ACTIONS")
        (dolist (test bad)
          (eaalm-test--annotate file test)))
      (when (zerop (ert-stats-total stats))
        (message "No test matches"))
      (kill-emacs (if (or bad (zerop (ert-stats-total stats))) 1 0)))))

(provide 'eaalm-helper)
;;; eaalm-helper.el ends here
