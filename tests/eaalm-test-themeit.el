;;; eaalm-test-themeit.el --- The knobs in the user file work  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'themeit (expand-file-name "lib/themeit" eaalm-test-root))

(defun eaalm-test--look-values ()
  "Return what init-look sets: an alist of (VARIABLE . FORM)."
  (let* ((form (car (eaalm-test-forms 'init-look 'themeit)))
         (pairs (cdr (cadr (memq :init form)))))
    (cl-loop for (variable value) on pairs by #'cddr
             collect (cons variable value))))

(defun eaalm-test--user-file-values ()
  "Return the commented knobs of the user file: (VARIABLE . FORM)."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "user-defaults.el" eaalm-test-root))
    (let ((knobs nil))
      (while (re-search-forward "^;; \\((setq themeit/.*\\)" nil t)
        (pcase-let ((`(setq ,variable ,value) (read (match-string 1))))
          (push (cons variable value) knobs)))
      (nreverse knobs))))

(ert-deftest themeit-the-user-file-shows-the-values-in-use ()
  "It says these are EaaLM's values, so a change in init-look goes there
too.  Three are left out: the startup screen is the commander, and the
themes are the pair on F8, which `themeit/theme' would fight with."
  (let ((name< (lambda (a b) (string< (car a) (car b))))
        (hidden '(themeit/startup-screen themeit/theme-builtin themeit/theme)))
    (should (equal (sort (eaalm-test--user-file-values) name<)
                   (sort (seq-remove (lambda (knob) (memq (car knob) hidden))
                                     (eaalm-test--look-values))
                         name<)))))

(ert-deftest themeit-apply-touches-only-what-changed ()
  "The user file applies the knobs a second time, after the packages.
By then spacious-padding has brought back the fringes `minimal-ui' took
away: applying everything again would take them away once more."
  (let ((themeit/minimal-ui t)
        (themeit/silent-bell t)
        (calls nil))
    (themeit/apply)
    (cl-letf (((symbol-function 'themeit--minimal-ui)
               (lambda () (push 'minimal-ui calls))))
      (setq themeit/silent-bell nil)
      (themeit/apply)
      (should-not calls)
      (should-not ring-bell-function)
      (setq themeit/minimal-ui nil)
      (themeit/apply)
      (should (equal calls '(minimal-ui))))))

(ert-deftest themeit-a-knob-turned-off-undoes-itself ()
  "Reloading the user file is enough; nobody has to restart."
  (with-temp-buffer
    (emacs-lisp-mode)
    (let ((themeit/line-numbers nil)
          (themeit/alpha-background nil)
          (default-frame-alist nil))
      (themeit/apply)
      (setq themeit/line-numbers 'relative
            themeit/alpha-background 90)
      (themeit/apply)
      (should (eq display-line-numbers 'relative))
      (should (eql 90 (alist-get 'alpha-background default-frame-alist)))
      (setq themeit/line-numbers nil
            themeit/alpha-background nil)
      (themeit/apply)
      (should-not display-line-numbers)
      (should-not (memq #'display-line-numbers-mode prog-mode-hook))
      (should (eql 100 (alist-get 'alpha-background default-frame-alist))))))

;;; eaalm-test-themeit.el ends here
