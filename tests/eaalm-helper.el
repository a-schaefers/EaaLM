;;; eaalm-helper.el --- What the tests share, and how they run  -*- lexical-binding: t; -*-

;;; Commentary:

;; A test file requires this and is run by tests/run, in an Emacs of its
;; own with nothing installed.  A module is a file of `use-package' forms,
;; so a test evaluates the form it is about, and not the whole module:
;; nothing starts a server, and no package is needed.

;;; Code:

(require 'cl-lib)
(require 'elec-pair)
(require 'ert)
(require 'use-package)

;; The modules ask it whether a default is on (lib/, on the load path).
(require 'eaalm-defaults)
;; The typing tests type in the house style, which a user switches on.
(setq eaalm-enabled-defaults '(house-style))
;; The helpers the language modules share (init-code loads it).
(require 'eaalm-code)

(defconst eaalm-test-root
  (file-name-directory
   (directory-file-name (file-name-directory (or load-file-name
                                                 buffer-file-name))))
  "The root of the repository being tested.")

;; Elpaca is not here: `:ensure' installs nothing, and `:load-path "lib"'
;; is relative to the repository, not to the user's own configuration.
(setq user-emacs-directory eaalm-test-root
      use-package-ensure-function #'ignore)

;; From better-defaults, which does too much else to load here.
(setq-default indent-tabs-mode nil)

;;;; Configuration forms

(defun eaalm-test-read (file)
  "Return the top-level forms of FILE, a name relative to the repository."
  (with-temp-buffer
    (insert-file-contents (expand-file-name file eaalm-test-root))
    (let ((forms nil))
      (condition-case nil
          (while t (push (read (current-buffer)) forms))
        (end-of-file (nreverse forms))))))

(defun eaalm-test-module-file (module)
  "Return the file of MODULE, in modules/ or contrib/."
  (let ((file (format "contrib/%s.el" module)))
    (if (file-exists-p (expand-file-name file eaalm-test-root))
        file
      (format "modules/%s.el" module))))

(defun eaalm-test-forms (module package)
  "Return MODULE's `use-package' forms for PACKAGE; fail if it has none."
  (or (seq-filter (lambda (form)
                    (and (eq (car-safe form) 'use-package)
                         (eq (cadr form) package)))
                  (eaalm-test-read (eaalm-test-module-file module)))
      (error "No form for %s in %s" package module)))

(defun eaalm-test-configure (module &rest packages)
  "Evaluate MODULE's `use-package' forms for PACKAGES, as a start does."
  (dolist (package packages)
    (dolist (form (eaalm-test-forms module package))
      (eval form t))))

(defun eaalm-test-init (module)
  "Evaluate the `:init' of each of MODULE's `use-package' forms.
A start does that whether or not a package loads, and it is where a
language adds its server and debuggers to their tables.  Nothing is
loaded, configured or bound."
  (dolist (form (eaalm-test-read (eaalm-test-module-file module)))
    (when (eq (car-safe form) 'use-package)
      (dolist (init (seq-take-while #'consp (cdr (memq :init form))))
        (eval init t)))))

(defun eaalm-test-define (module &rest packages)
  "Evaluate only the definitions in MODULE's forms for PACKAGES.
Those are the forms after `:preface'.  The package is not loaded or
configured, so it does not have to be installed."
  (dolist (package packages)
    (dolist (form (eaalm-test-forms module package))
      (dolist (definition (seq-take-while
                           #'consp (cdr (memq :preface form))))
        (eval definition t)))))

;;;; The machine

(defmacro eaalm-test-with-programs (programs &rest body)
  "Run BODY on a machine where only PROGRAMS are on PATH, by their names."
  (declare (indent 1))
  `(cl-letf (((symbol-function 'executable-find)
              (lambda (program &optional _remote)
                (and (member program ,programs) (concat "/bin/" program)))))
     ,@body))

(defmacro eaalm-test-with-directory (directory &rest body)
  "Run BODY with DIRECTORY, a variable, bound to a new temporary directory."
  (declare (indent 1))
  `(let ((,directory (file-name-as-directory
                      (file-truename (make-temp-file "eaalm" t)))))
     (unwind-protect
         (progn ,@body)
       (delete-directory ,directory t))))

;;;; Typing

(defun eaalm-test--press (char)
  "Type CHAR as a person does, electric modes and hooks included."
  (let ((last-command-event char))
    (call-interactively (if (eq char ?\n) #'newline #'self-insert-command))))

(defvar eaalm-test-dedent-modes
  '(python-ts-mode yaml-ts-mode haskell-mode elm-mode scala-ts-mode nim-mode)
  "Major modes where the typist picks the column of a line.
Indentation is syntax there, so the mode can only offer columns: DEL takes
the line out a level, and TAB moves it to the next column the mode allows.
In the others the mode has to find the column by itself.")

(defun eaalm-test--type (text)
  "Type TEXT without the indentation of its lines, which the mode gives.
In `eaalm-test-dedent-modes', first press DEL while the line is further in
than it goes, then TAB, at most a few times, while it is further out."
  (let ((lines (split-string text "\n")))
    (while lines
      (let* ((line (car lines))
             (column (progn (string-match "\\`[ \t]*" line) (match-end 0)))
             (last-command-event ?\d))
        (unless (string-empty-p line)
          (when (memq major-mode eaalm-test-dedent-modes)
            (while (> (current-column) column)
              (call-interactively (key-binding (kbd "DEL"))))
            (let ((last-command-event ?\t)
                  (tries 4))
              (while (and (< (current-column) column) (> tries 0))
                (setq tries (1- tries))
                (call-interactively (key-binding (kbd "TAB")))))))
        (mapc #'eaalm-test--press (substring line column)))
      (setq lines (cdr lines))
      (when lines
        (eaalm-test--press ?\n)))))

(defun eaalm-test-typing-differs (sample)
  "Type the file SAMPLE, from tests/typed/, in its own major mode.
Return nil if what comes out is SAMPLE, and otherwise the first line
that is not, as (SAMPLE LINE WANTED GOT).  Every bracket is typed, so none
closes itself."
  (let* ((electric-pair-mode nil)
         (electric-pair-open-newline-between-pairs nil)
         (file (expand-file-name (concat "tests/typed/" sample)
                                 eaalm-test-root))
         (wanted (with-temp-buffer
                   (insert-file-contents file)
                   (buffer-string)))
         (got (eaalm-test-with-directory directory
                (with-current-buffer
                    (find-file-noselect
                     (expand-file-name (file-name-nondirectory sample)
                                       directory))
                  (unwind-protect
                      (save-window-excursion
                        (set-window-buffer nil (current-buffer))
                        (eaalm-test--type wanted)
                        (delete-trailing-whitespace)
                        (buffer-string))
                    (set-buffer-modified-p nil)
                    (kill-buffer)))))
         (line 1))
    (cl-loop for a in (split-string wanted "\n")
             for b in (append (split-string got "\n") '(nil nil nil))
             unless (equal a b) return (list sample line a b)
             do (cl-incf line))))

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
