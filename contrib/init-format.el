;;; init-format.el --- format on save -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Save a file, and its language's formatter writes it out (apheleia):
;; Prettier, ruff, rustfmt, gofmt, shfmt and many more.  It runs beside
;; Emacs, so saving does not wait for it, and only the lines that change
;; are touched, so you stay where you are in the file.
;;
;;   C-x C-s     save; the formatted text is saved right after
;;   C-c l f     the same formatter, without saving; with a region, or
;;               where no formatter is installed, what it is without this
;;               module: the language server, or the indentation rules
;;   M-x apheleia-mode   off, and on again, in this buffer
;;
;; Only in `trusted-content' (set in ~/.personal.el).  A formatter runs
;; code that the project brings: Prettier its plugins and its own copy in
;; node_modules, rubocop what .rubocop.yml requires, mix the .formatter.exs.
;;
;; A project's configuration (.prettierrc, .editorconfig, pyproject.toml,
;; .clang-format...) decides how the code looks, and without one the
;; result is what the code modules indent to as you type.
;;
;; Needs the formatters themselves, and diff.  One that is not installed
;; changes nothing and says nothing.
;;
;; To use another one, in lisp.d/:
;;
;;   (with-eval-after-load 'apheleia
;;     (setf (alist-get 'python-ts-mode apheleia-mode-alist) 'black))
;;
;; nil instead of a name turns a language off.  For one project,
;; .dir-locals.el can set `apheleia-inhibit' to t.

;;; Code:

(use-package apheleia
  :ensure t
  :defer t
  :preface
  (defvar apheleia-formatters)
  (defvar apheleia-mode-alist)
  (declare-function apheleia-format-buffer "apheleia")
  (declare-function apheleia--get-formatters "apheleia-formatters")
  (defun eaalm-format-untrusted-p ()
    "Return t if no formatter may run on this buffer.
For `apheleia-skip-functions', which every way to format asks: a
.dir-locals.el may turn `apheleia-mode' on, so not turning it on here
would not be enough."
    (not (trusted-content-p)))
  (defun eaalm-formatter-installed-p (formatter)
    "Return t if FORMATTER, of `apheleia-formatters', can run here.
apheleia-npx, which some go through, uses the project's own copy first."
    (let* ((command (ensure-list (alist-get formatter apheleia-formatters)))
           (npx (equal (car command) "apheleia-npx"))
           (root (and npx (locate-dominating-file default-directory
                                                  "node_modules")))
           (exec-path (if root
                          (cons (expand-file-name "node_modules/.bin" root)
                                exec-path)
                        exec-path)))
      (or (functionp (car command))
          (and (executable-find (if npx (cadr command) (car command))) t))))
  (defun eaalm-format-buffer ()
    "Format the buffer with the formatter that saving it runs.
With a region, or where none runs, do `eaalm-format-dwim' instead."
    (interactive)
    (require 'apheleia)
    (let ((formatters (and (not (use-region-p))
                           (not (eaalm-format-untrusted-p))
                           (not (file-remote-p default-directory))
                           (apheleia--get-formatters))))
      (if (and formatters
               (seq-every-p #'eaalm-formatter-installed-p formatters)
               ;; Without a .clang-format it changes nothing: indent instead.
               (not (and (memq 'clang-format formatters)
                         (eaalm-format-options-unless
                          '(".clang-format" "_clang-format") t))))
          (apheleia-format-buffer
           formatters
           (lambda ()
             (message "Formatted with %s"
                      (mapconcat #'symbol-name formatters ", "))))
        (eaalm-format-dwim))))
  (defun eaalm-format-options-unless (files &rest options)
    "Return OPTIONS unless one of FILES is in this directory or above it.
They are a formatter's where the project does not configure it."
    (unless (locate-dominating-file
             default-directory
             (lambda (directory)
               (seq-some (lambda (file)
                           (file-exists-p (expand-file-name file directory)))
                         files)))
      options))
  (defun eaalm-format-rust-edition ()
    "Return rustfmt's option for the edition of this crate, or nil.
rustfmt alone assumes 2015, where async is an error; cargo fmt tells it
the crate's.  That is in its Cargo.toml, or in the workspace's above."
    (let ((edition nil))
      (locate-dominating-file
       default-directory
       (lambda (directory)
         (let ((file (expand-file-name "Cargo.toml" directory)))
           (when (file-exists-p file)
             (with-temp-buffer
               (insert-file-contents file)
               (when (re-search-forward
                      "^edition[ \t]*=[ \t]*[\"']\\([0-9]+\\)" nil t)
                 (setq edition (match-string 1))))))))
      (and edition (list "--edition" edition))))
  :hook (elpaca-after-init . apheleia-global-mode)
  ;; C-c l f (init-lsp), wherever that is bound.
  :bind ([remap eaalm-format-dwim] . eaalm-format-buffer)
  :config
  (add-hook 'apheleia-skip-functions #'eaalm-format-untrusted-p)
  ;; Emacs's indentation would override the project's .prettierrc.  Not in
  ;; `:custom', where F6 would take it for a part of the house style.
  (setq apheleia-formatters-respect-indent-level nil)
  (pcase-dolist
      (`(,formatter . ,command)
       '(;; Nothing where no .clang-format says how, not LLVM's style.
         (clang-format "clang-format" "--fallback-style=none"
                       "-assume-filename" filepath)
         (google-java-format "google-java-format" "--aosp" "-") ; 4 spaces
         (rustfmt "rustfmt" "--quiet" "--emit" "stdout" (eaalm-format-rust-edition))
         ;; Their default is tabs.
         ;; The width in use, so after F6 they keep Emacs's.
         (shfmt "shfmt" (eaalm-format-options-unless
                         '(".editorconfig")
                         "-i" (number-to-string
                               (or (bound-and-true-p sh-basic-offset) 4))
                         "-ci")
                "-filename" filepath "-")
         (stylua "stylua" "--search-parent-directories"
                 (eaalm-format-options-unless
                  '("stylua.toml" ".stylua.toml" ".editorconfig")
                  "--indent-type" "Spaces"
                  "--indent-width" (number-to-string
                                    (or (bound-and-true-p lua-ts-indent-offset) 2)))
                 "-")))
    (setf (alist-get formatter apheleia-formatters) command))
  (pcase-dolist
      (`(,mode . ,formatter)
       '((python-mode . ruff)
         (python-ts-mode . ruff)
         ;; Not Prettier, which needs a plugin for Ruby.
         (ruby-mode . rubocop)
         (ruby-ts-mode . rubocop)
         (terraform-ts-mode . terraform)
         ;; It is a CSS mode too, and would get the CSS parser.
         (mhtml-ts-mode . prettier-html)
         ;; There is no formatter for Lisp, only Emacs's indentation, which
         ;; is wrong for any macro this Emacs has not loaded.
         (emacs-lisp-mode . nil)
         (lisp-mode . nil)
         (common-lisp-mode . nil)))
    (setf (alist-get mode apheleia-mode-alist) formatter)))

(provide 'init-format)
;;; init-format.el ends here
