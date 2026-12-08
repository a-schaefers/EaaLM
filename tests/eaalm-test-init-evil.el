;;; eaalm-test-init-evil.el --- Evil stays in its module  -*- lexical-binding: t; -*-

;;; Commentary:

;; Most users are on holy keys, and nothing done for Evil may reach them
;; (CLAUDE.md, "Evil").  These tests read the files; what a real start
;; with Evil, or without it, does is checked in tests/first-start.el.

;;; Code:

(require 'eaalm-helper)

(defun eaalm-test-evil--files (&rest patterns)
  "Return the files of the repository that PATTERNS, wildcards, match."
  (let ((default-directory eaalm-test-root))
    (mapcan #'file-expand-wildcards patterns)))

(defun eaalm-test-evil--symbols (tree)
  "Return the symbols in TREE, a form, whose names start with evil-."
  (let ((found nil)
        (stack (list tree)))
    (while stack
      (let ((x (pop stack)))
        (cond ((and (symbolp x) (string-prefix-p "evil-" (symbol-name x)))
               (push x found))
              ((consp x) (push (car x) stack) (push (cdr x) stack))
              ((vectorp x) (setq stack (append x stack))))))
    (delete-dups found)))

(defun eaalm-test-evil--package-p (name)
  "Return t if the package NAME is Evil or one of its family."
  (and (string-match-p "\\`evil\\(?:-\\|\\'\\)" (symbol-name name)) t))

(defun eaalm-test-evil--use-packages (file)
  "Return the top-level `use-package' forms of FILE."
  (seq-filter (lambda (form) (eq (car-safe form) 'use-package))
              (eaalm-test-read file)))

(ert-deftest init-evil-is-the-only-evil-in-the-core ()
  "A holy user's Emacs runs every module but init-evil.  Code there that
names Evil runs without it, and fails or changes something for nobody's
good.  A package's Evil tuning goes in init-evil instead."
  (dolist (file (seq-remove
                 (lambda (file) (equal file "modules/init-evil.el"))
                 (eaalm-test-evil--files "modules/*.el" "lib/*.el" "init.el"
                                         "early-init.el" "user-defaults.el")))
    (ert-info (file)
      (should-not (eaalm-test-evil--symbols (eaalm-test-read file))))))

(ert-deftest init-evil-alone-installs-evil-packages ()
  "`:ensure' comes before `:if' in `use-package-keywords': a form that
installs an Evil package installs it for holy users too, whatever its
condition says.  Only init-evil, which loads with Evil, may."
  (dolist (file (eaalm-test-evil--files "modules/*.el" "contrib/*.el"
                                        "user-defaults.el"))
    (unless (equal file "modules/init-evil.el")
      (dolist (form (eaalm-test-evil--use-packages file))
        (ert-info ((format "%s: %s" file (cadr form)))
          (should-not (and (eaalm-test-evil--package-p (cadr form))
                           (cadr (memq :ensure form)))))))))

(ert-deftest init-evil-contrib-tunes-evil-in-one-guarded-form ()
  "A contrib module tunes Evil for its own packages in a form for evil
that installs nothing and is off unless init-evil loaded."
  (dolist (file (eaalm-test-evil--files "contrib/*.el"))
    (dolist (form (eaalm-test-read file))
      (when (eaalm-test-evil--symbols form)
        (ert-info ((format "%s: %S" file (seq-take form 2)))
          (should (eq (car-safe form) 'use-package))
          (should (eq (cadr form) 'evil))
          (should (memq :ensure form))
          (should-not (cadr (memq :ensure form)))
          (should (equal (cadr (memq :if form))
                         '(boot-loaded-p 'init-evil))))))))

(declare-function eaalm-evil-lookup "init-evil" ())

(ert-deftest init-evil-K-is-the-documentation-key ()
  "K shows what C-c C-d d shows, in every language: the server's or the
manual's documentation (init-lsp), with or without a server.  Where no
mode has the key, it is Evil's man page."
  (eaalm-test-define 'init-evil 'evil)
  (eaalm-test-configure 'init-lsp 'prog-mode)
  (let ((shown nil))
    (cl-letf (((symbol-function 'eaalm-doc-at-point)
               (lambda () (interactive) (setq shown 'documentation)))
              ((symbol-function 'woman)
               (lambda () (interactive) (setq shown 'man))))
      (with-temp-buffer
        (prog-mode)
        (eaalm-evil-lookup)
        (should (eq shown 'documentation)))
      (with-temp-buffer
        (text-mode)
        (eaalm-evil-lookup)
        (should (eq shown 'man))))))

;;; eaalm-test-init-evil.el ends here
