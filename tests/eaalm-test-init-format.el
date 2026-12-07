;;; eaalm-test-init-format.el --- When saving may run a formatter  -*- lexical-binding: t; -*-

;;; Commentary:

;; A formatter runs what a project brings: plugins, its own copy of the
;; program, configuration that is code.  So none runs before the user
;; trusts the project, and C-c l f runs the one that saving does.

;;; Code:

(require 'eaalm-helper)

;; What the module uses of apheleia, which is not installed here.
(defvar apheleia-formatters '((prettier "apheleia-npx" "prettier")
                              (gofmt "gofmt")))
(defvar apheleia-mode-alist nil)
(defvar apheleia-skip-functions nil)
(defvar apheleia-formatters-respect-indent-level t)
(provide 'apheleia)
(eaalm-test-configure 'init-format 'apheleia)

(defun eaalm-test--write (file &optional text)
  "Write TEXT to FILE, in a directory made for it, and return FILE."
  (make-directory (file-name-directory file) t)
  (write-region (or text "") nil file nil 'silent)
  file)

(defmacro eaalm-test--visiting (file &rest body)
  "Run BODY in a buffer that visits FILE."
  (declare (indent 1))
  `(let ((buffer (find-file-noselect ,file)))
     (unwind-protect
         (with-current-buffer buffer ,@body)
       (kill-buffer buffer))))

(ert-deftest init-format-saving-runs-nothing-in-untrusted-code ()
  "`apheleia-skip-functions' is asked before each run, whoever turned
`apheleia-mode' on: the project's own .dir-locals.el can."
  (eaalm-test-with-directory directory
    (let ((trusted-content (list (abbreviate-file-name
                                  (concat directory "mine/")))))
      (pcase-dolist (`(,name . ,skipped) '(("mine/a.txt" . nil)
                                           ("theirs/a.txt" . t)))
        (eaalm-test--visiting (eaalm-test--write (concat directory name))
          (ert-info (name)
            (should (eq skipped (run-hook-with-args-until-success
                                 'apheleia-skip-functions)))))))))

(ert-deftest init-format-the-key-agrees-with-saving ()
  "\\`C-c l f' runs the formatter that saving does.
Where saving runs none it is what it was without the module, the server
or the indentation; a region always is, since formatters take files."
  (pcase-dolist (`(,trusted ,programs ,formatters ,region ,wanted)
                 '((t   ("gofmt") (gofmt)          nil (gofmt))
                   (nil ("gofmt") (gofmt)          nil dwim)
                   (t   ()        (gofmt)          nil dwim)
                   (t   ("gofmt") (gofmt prettier) nil dwim)
                   (t   ("gofmt") nil              nil dwim)
                   (t   ("gofmt") (gofmt)          t   dwim)))
    (let ((ran nil))
      (cl-letf (((symbol-function 'trusted-content-p) (lambda () trusted))
                ((symbol-function 'use-region-p) (lambda () region))
                ((symbol-function 'apheleia--get-formatters)
                 (lambda () formatters))
                ((symbol-function 'apheleia-format-buffer)
                 (lambda (formatters &rest _) (setq ran formatters)))
                ((symbol-function 'eaalm-format-dwim) (lambda () (setq ran 'dwim))))
        (eaalm-test-with-programs programs
          (eaalm-format-buffer)))
      (ert-info ((format "%S, trusted: %s, region: %s, on PATH: %S"
                         formatters trusted region programs))
        (should (equal wanted ran))))))

(ert-deftest init-format-the-projects-own-prettier-counts ()
  "Most projects install Prettier in node_modules, not on PATH."
  (eaalm-test-with-directory directory
    (let ((default-directory (concat directory "src/"))
          (exec-path nil))
      (make-directory default-directory)
      (should-not (eaalm-formatter-installed-p 'prettier))
      (set-file-modes (eaalm-test--write
                       (concat directory "node_modules/.bin/prettier"))
                      #o755)
      (should (eaalm-formatter-installed-p 'prettier)))))

(ert-deftest init-format-rustfmt-knows-the-crates-edition ()
  "A member of a workspace may leave its edition to the workspace.
Without it rustfmt reads 2015, and fails on every async."
  (eaalm-test-with-directory directory
    (eaalm-test--write (concat directory "Cargo.toml")
                       "[workspace.package]\nedition = \"2024\"\n")
    (eaalm-test--write (concat directory "old/Cargo.toml")
                       "[package]\nedition = \"2018\"\n")
    (eaalm-test--write (concat directory "new/Cargo.toml")
                       "[package]\nedition.workspace = true\n")
    (pcase-dolist (`(,crate . ,edition) '(("old/" . "2018") ("new/" . "2024")))
      (let ((default-directory (concat directory crate)))
        (should (equal (list "--edition" edition) (eaalm-format-rust-edition)))))))

;;; eaalm-test-init-format.el ends here
