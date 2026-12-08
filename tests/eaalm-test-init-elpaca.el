;;; eaalm-test-init-elpaca.el --- The modules and the pins agree  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)

(defun eaalm-test--installed-packages (form)
  "Return the packages that FORM, and the forms in it, install with Elpaca."
  (let ((found nil))
    (when (eq (car-safe form) 'use-package)
      (pcase (cadr (memq :ensure form))
        ('nil)
        ((and (pred symbolp) package (guard (not (eq package t))))
         (push package found))          ; (use-package wl :ensure wanderlust)
        (`(,(and (pred symbolp) package
                 (guard (not (or (keywordp package) (memq package '(\` quote))))))
           . ,_)
         (push package found))          ; (use-package tex :ensure (auctex ...))
        (_ (push (cadr form) found))))
    (while (consp form)
      (setq found (append (eaalm-test--installed-packages (car form)) found)
            form (cdr form)))
    found))

(ert-deftest init-elpaca-every-package-has-a-pin ()
  "One without a pin would be at its newest for stable users as well,
and nobody would notice until it broke.  After adding a package to a
module: \\[eaalm-pins-installed]."
  (let ((pins (mapcar #'car (car (eaalm-test-read "pins.eld"))))
        (files (append (directory-files (expand-file-name "modules" eaalm-test-root)
                                        t "\\.el\\'")
                       (directory-files (expand-file-name "contrib" eaalm-test-root)
                                        t "\\.el\\'")
                       (list "user-defaults.el")))
        (packages nil))
    (dolist (file files)
      (dolist (form (eaalm-test-read file))
        (setq packages (append (eaalm-test--installed-packages form) packages))))
    (should (memq 'magit packages))
    (should-not (seq-difference packages pins))))

(defvar boot-disabled-packages)
(defvar boot--lisp-d-flag)

(ert-deftest init-elpaca-a-disabled-package-is-not-installed ()
  "A package the user turned off is not downloaded.
Its form would do nothing, so it expands to nothing and Elpaca never
queues it.  A form that only configures (no `:ensure') is left to its
`:if', so a user's own form for a package keeps working."
  (eval (seq-find (lambda (form) (equal (cadr form) 'eaalm-elpaca-skip-disabled))
                  (eaalm-test-read (eaalm-test-module-file 'init-elpaca)))
        t)
  (dolist (form (eaalm-test-read "init.el"))
    (when (memq (cadr form) '(boot--lisp-d-flag boot-package-disabled-p))
      (eval form t)))
  (let ((boot-disabled-packages '(evil))
        (handler (lambda (name &rest _) (list 'installed name))))
    (should-not (eaalm-elpaca-skip-disabled handler 'evil :ensure t nil nil))
    (should (eaalm-elpaca-skip-disabled handler 'evil :ensure nil nil nil))
    (should (eaalm-elpaca-skip-disabled handler 'magit :ensure t nil nil))
    ;; The user's own form in lisp.d installs their replacement.
    (let ((boot--lisp-d-flag t))
      (should (eaalm-elpaca-skip-disabled handler 'evil :ensure t nil nil)))))

;;; eaalm-test-init-elpaca.el ends here
