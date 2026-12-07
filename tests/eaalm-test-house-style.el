;;; eaalm-test-house-style.el --- F6 changes the style and nothing else  -*- lexical-binding: t; -*-

;;; Commentary:

;; `house-style-toggle' changes open buffers without starting their modes
;; over.  What it must not change is most of the contract.

;;; Code:

(require 'eaalm-helper)
(require 'house-style)

(defcustom eaalm-t-indent 4
  "An option a major mode has."
  :type 'integer
  :group 'indent)

(defvar eaalm-t-local 'standard
  "What the mode hook function sets in a buffer.")

(defvar eaalm-t-mode-hook nil)

(define-derived-mode eaalm-t-mode prog-mode "T")

(defun my/eaalm-t-style ()
  "Set up the house style in this buffer."
  (setq-local eaalm-t-local 'house)
  (add-hook 'post-self-insert-hook #'my/eaalm-t-electric nil t))

(defun my/eaalm-t-electric ()
  "Do nothing, after each key.")

(defmacro eaalm-test--in-house-style (&rest body)
  "Run BODY in a buffer of a mode with a house style."
  (declare (indent 0))
  `(let ((eaalm-t-mode-hook '(my/eaalm-t-style eaalm-t-other))
         (inhibit-message t))
     (cl-letf (((symbol-function 'eaalm-t-other) #'ignore))
       (eval '(use-package emacs :custom (eaalm-t-indent 2)) t)
       (with-temp-buffer
         (eaalm-t-mode)
         (unwind-protect
             (progn ,@body)
           (when house-style-is-off
             (house-style-toggle)))))))

(ert-deftest house-style-off-and-on-again-is-where-it-was ()
  "The order of a hook too, since its functions may depend on it."
  (eaalm-test--in-house-style
    (house-style-toggle)
    (should (equal '(eaalm-t-other) eaalm-t-mode-hook))
    (should (equal 4 eaalm-t-indent))
    (should (eq 'standard eaalm-t-local))
    (should-not (memq #'my/eaalm-t-electric post-self-insert-hook))
    (house-style-toggle)
    (should (equal '(my/eaalm-t-style eaalm-t-other) eaalm-t-mode-hook))
    (should (equal 2 eaalm-t-indent))
    (should (eq 'house eaalm-t-local))
    (should (memq #'my/eaalm-t-electric post-self-insert-hook))))

(ert-deftest house-style-the-rest-of-a-buffer-stays ()
  "Its text, its minor modes and what the user set in it: running the
major mode again would lose them, and a language server with them."
  (eaalm-test--in-house-style
    (insert "text")
    (setq-local compile-command "mine")
    (add-hook 'post-self-insert-hook #'eaalm-t-mine nil t)
    (house-style-toggle)
    (should (equal "text" (buffer-string)))
    (should (equal "mine" compile-command))
    (should (memq #'eaalm-t-mine post-self-insert-hook))))

(ert-deftest house-style-a-projects-own-setting-stands ()
  "What the file's or the directory's local variables say is the
project's style, and neither ours nor Emacs's to change."
  (eaalm-test--in-house-style
    (setq-local eaalm-t-local 'project
                file-local-variables-alist '((eaalm-t-local . project)))
    (house-style-toggle)
    (should (eq 'project eaalm-t-local))
    (house-style-toggle)
    (should (eq 'project eaalm-t-local))))

(ert-deftest house-style-off-holds-for-what-loads-later ()
  "Emacs loads a language when its first file opens, which may be after
F6; its module's style must not come on then."
  (eaalm-test--in-house-style
    (house-style-toggle)
    (add-hook 'eaalm-t-mode-hook #'my/eaalm-t-style)
    (run-hook-with-args 'after-load-functions "some-file.el")
    (should-not (memq #'my/eaalm-t-style eaalm-t-mode-hook))))

;;; eaalm-test-house-style.el ends here
