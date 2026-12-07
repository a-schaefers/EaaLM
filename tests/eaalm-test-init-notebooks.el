;;; eaalm-test-init-notebooks.el --- A notebook from somebody else is safe to open  -*- lexical-binding: t; -*-

;;; Commentary:

;; Notebooks are downloaded and shared, with the directory they are in.
;; jupytext runs a .jupytext.py it finds there, code-cells calls the command
;; a notebook names as its mode, and its own way to save a notebook drops
;; every output.  The module stops all three.  A small program stands in for
;; jupytext, so that nothing has to be installed.

;;; Code:

(require 'eaalm-helper)

(defvar code-cells-mode)
(defvar code-cells-convert-ipynb-style nil "Set by the form, as code-cells is not here.")
(declare-function eaalm-notebook-mode nil)
(declare-function eaalm-notebook-setup nil)

(eaalm-test-configure 'init-notebooks 'code-cells)

(defconst eaalm-test-notebooks-jupytext
  "#!/bin/sh
pwd >> \"$EAALM_LOG\"
while [ $# -gt 0 ]; do
  if [ \"$1\" = --output ]; then cat >> \"$2\"; fi
  shift
done
"
  "A jupytext that logs its directory and adds its input to the --output file.")

(ert-deftest init-notebooks-jupytext-stays-out-of-the-project-and-keeps-outputs ()
  "Opening and saving run it in /, and saving starts from the file on disk."
  (eaalm-test-with-directory directory
    (let* ((default-directory directory)
           (log (expand-file-name "log" directory))
           (program (expand-file-name "jupytext" directory))
           (notebook (expand-file-name "my notebook.ipynb" directory))
           (process-environment
            `(,(concat "EAALM_LOG=" log)
              ,(format "PATH=%s:%s" (directory-file-name directory)
                       (getenv "PATH"))
              ,@process-environment)))
      (write-region eaalm-test-notebooks-jupytext nil program)
      (set-file-modes program #o755)
      (write-region "outputs\n" nil notebook)
      (with-temp-buffer
        (setq default-directory directory)
        (setq-local code-cells-mode t)
        (let ((buffer-file-name notebook))
          (eaalm-notebook-setup))
        (insert "script\n")
        (pcase-let ((`(,save ,open . ,_) code-cells-convert-ipynb-style))
          (apply #'call-process-region nil nil (car open) nil nil nil (cdr open))
          (apply #'call-process-region nil nil (car save) t t nil (cdr save)))
        (should (equal (buffer-string) "outputs\nscript\n")))
      (with-temp-buffer
        (insert-file-contents log)
        (should (equal (buffer-string) "/\n/\n"))))))

(ert-deftest init-notebooks-a-notebook-cannot-name-a-command ()
  "Its language picks a mode from a list; any other language gets none."
  (eaalm-test-with-programs '("jupytext")
    (pcase-dolist (`(,language . ,mode) '(("R" . ess-r-mode)
                                          ("emacs-lisp" . fundamental-mode)))
      (with-temp-buffer
        (insert (format "{\"cells\": [], \"metadata\": {\"kernelspec\": {\"language\": \"%s\"}}}"
                        language))
        (should (eq (eaalm-notebook-mode) mode))))))

;;; eaalm-test-init-notebooks.el ends here
