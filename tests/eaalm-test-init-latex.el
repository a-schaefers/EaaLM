;;; eaalm-test-init-latex.el --- A paper brings no code  -*- lexical-binding: t; -*-

;;; Commentary:

;; A document may come from a stranger, with files beside it that a tool
;; would run.

;;; Code:

(require 'eaalm-helper)

(declare-function eaalm-latexmk-rc-option "init-latex" ())

(eaalm-test-define 'init-latex 'tex)

(ert-deftest init-latex-latexmkrc-only-in-trusted-content ()
  "A latexmkrc is Perl: latexmk reads the one beside a document you trust."
  (cl-letf (((symbol-function 'trusted-content-p) #'ignore))
    (should (equal (eaalm-latexmk-rc-option) "-norc")))
  (cl-letf (((symbol-function 'trusted-content-p) #'always))
    (should (equal (eaalm-latexmk-rc-option) ""))))

(ert-deftest init-latex-style-files-are-your-own ()
  "AUCTeX loads Lisp from these directories when a document opens.
A relative name, its default, is one beside the document, where a
stranger's code is."
  (let ((options (cdr (memq :custom (car (eaalm-test-forms 'init-latex
                                                           'tex))))))
    (dolist (option '(TeX-auto-local TeX-style-local))
      (should (file-name-absolute-p
               (eval (or (car (alist-get option (seq-take-while #'consp options)))
                         "auto")
                     t))))))

;;; eaalm-test-init-latex.el ends here
