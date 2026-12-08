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

(defun eaalm-t-style ()
  "Set up the house style in this buffer."
  (setq-local eaalm-t-local 'house)
  (add-hook 'post-self-insert-hook #'eaalm-t-electric nil t))

(defun eaalm-t-electric ()
  "Do nothing, after each key.")

(defmacro eaalm-test--in-house-style (&rest body)
  "Run BODY in a buffer of a mode with a house style."
  (declare (indent 0))
  `(let ((eaalm-t-mode-hook '(eaalm-t-style eaalm-t-other))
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
    (should-not (memq #'eaalm-t-electric post-self-insert-hook))
    (house-style-toggle)
    (should (equal '(eaalm-t-style eaalm-t-other) eaalm-t-mode-hook))
    (should (equal 2 eaalm-t-indent))
    (should (eq 'house eaalm-t-local))
    (should (memq #'eaalm-t-electric post-self-insert-hook))))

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
F6; its module's style must not come on then, nor an option of its."
  (eaalm-test--in-house-style
    (house-style-toggle)
    (add-hook 'eaalm-t-mode-hook #'eaalm-t-style)
    (eval '(use-package emacs :custom (eaalm-t-later-indent 2)) t)
    (eval '(defcustom eaalm-t-later-indent 4 "Loaded later." :type 'integer
             :group 'indent)
          t)
    (run-hook-with-args 'after-load-functions "some-file.el")
    (should (equal 4 eaalm-t-later-indent))
    (with-temp-buffer
      (eaalm-t-mode)
      (should (eq 'standard eaalm-t-local)))
    (house-style-toggle)
    (should (equal 2 eaalm-t-later-indent))))

(ert-deftest house-style-a-module-evaluated-again-stays-off ()
  "`boot-reload' puts a module's hooks and options back: while the
style is off, they must stay off, and F6 must still turn them on."
  (eaalm-test--in-house-style
    (house-style-toggle)
    (add-hook 'eaalm-t-mode-hook #'eaalm-t-style)
    (eval '(use-package emacs :custom (eaalm-t-indent 2)) t)
    (run-hook-with-args 'after-load-functions "init-t.el")
    (should (equal 4 eaalm-t-indent))
    (eaalm-t-mode)
    (should (eq 'standard eaalm-t-local))
    (house-style-toggle)
    (should (equal 2 eaalm-t-indent))
    (should (eq 'house eaalm-t-local))))

(ert-deftest house-style-starting-off-is-as-if-F6-was-pressed ()
  "EaaLM starts with Emacs's defaults unless the user turns the style on,
and then F6 turns it on.  Starting off again, as a module evaluated
again would, changes nothing once the user has pressed F6."
  (let ((house-style--switched-flag nil))
    (eaalm-test--in-house-style
      (house-style-start-off)
      (should house-style-is-off)
      (should (equal 4 eaalm-t-indent))
      (with-temp-buffer
        (eaalm-t-mode)
        (should (eq 'standard eaalm-t-local)))
      (house-style-toggle)
      (should (equal 2 eaalm-t-indent))
      (house-style-start-off)
      (should-not house-style-is-off)
      (with-temp-buffer
        (eaalm-t-mode)
        (should (eq 'house eaalm-t-local))))))

(ert-deftest house-style-a-value-of-the-users-own-stays ()
  "An option the user set to a value of their own is not the house's,
so turning the style off leaves it."
  (eaalm-test--in-house-style
    (setq eaalm-t-indent 3)
    (house-style-toggle)
    (should (equal 3 eaalm-t-indent))))

;;; eaalm-test-house-style.el ends here
