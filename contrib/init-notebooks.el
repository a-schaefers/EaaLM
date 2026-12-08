;;; init-notebooks.el --- Jupyter notebooks as scripts, R and Julia -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.\(?:jl\|[Rr]\|ipynb\)\'

;;; Commentary:
;;
;; Data work without a browser: a Jupyter notebook opens as a script with
;; `# %%' cells and is saved as a notebook again, and R and Julia get modes
;; and REPLs.  A cell runs in the language's REPL, not in a Jupyter kernel.
;; The outputs in the notebook stay in it, and are never shown.
;;
;; Start the REPL first: C-c C-p in Python, M-x R in R, C-c C-z in Julia.
;; The cells, in notebooks and in scripts that have them:
;;
;;   C-c % e   run the cell            C-c % n  C-c % p   next, previous cell
;;   C-c % s   run it and go on        C-c % a  run the cells above
;;
;; After one of them the last key alone repeats (`repeat-mode').
;;
;; On PATH, each optional: jupytext (notebooks), R, julia, and the language
;; servers air (R) and jetls (Julia).  Nothing here is personal.

;;; Code:

(use-package code-cells
  :ensure t
  :defer t
  :preface
  (defvar eaalm-notebook-modes
    '(("python" . python-mode) ("R" . ess-r-mode) ("julia" . julia-ts-mode))
    "Major modes of notebooks: (LANGUAGE . MODE), as a notebook spells them.")
  ;; A list, because code-cells calls whatever LANGUAGE-mode the file names.
  (defun eaalm-notebook-mode ()
    "Return the major mode for the notebook in this buffer, which is JSON."
    (cond ((file-remote-p default-directory)
           (user-error "A remote notebook stays JSON: copy it here to edit it"))
          ((not (executable-find "jupytext"))
           (user-error "Install jupytext to open a notebook as a script")))
    (goto-char (point-min))
    (let-alist (alist-get 'metadata (json-parse-buffer :object-type 'alist))
      (major-mode-remap
       (alist-get (or .kernelspec.language .language_info.name)
                  eaalm-notebook-modes #'fundamental-mode nil #'equal))))
  (defun eaalm-notebook-setup ()
    "Edit this notebook in cells, and keep its outputs when it is saved."
    (unless code-cells-mode (code-cells-mode 1))
    (setq-local code-cells-convert-ipynb-style
                `(("sh" "-c" ,eaalm-notebook-save-script "sh" ,buffer-file-name)
                  ,@(cdr code-cells-convert-ipynb-style))))
  ;; jupytext always runs in /: it runs the .jupytext.py it finds in the
  ;; current directory or above it, which a project may bring.
  (defconst eaalm-notebook-save-script
    "new=$(mktemp -d) && trap 'rm -rf \"$new\"' EXIT && cd / &&
{ [ ! -e \"$1\" ] || cp \"$1\" \"$new/n.ipynb\"; } &&
jupytext --quiet --to ipynb --update --output \"$new/n.ipynb\" - &&
cat \"$new/n.ipynb\""
    "Shell script that turns its input, a script, into a notebook.
The outputs come from the notebook as it is on disk, $1.")
  :custom
  (code-cells-convert-ipynb-style
   '(("sh" "-c" "cd / && exec jupytext --to ipynb")
     ("sh" "-c" "cd / && exec jupytext --to auto:percent")
     eaalm-notebook-mode
     code-cells-convert-ipynb-hook))
  (code-cells-convert-ipynb-hook '(eaalm-notebook-setup))
  :hook ((python-base-mode ess-r-mode julia-ts-mode) . code-cells-mode-maybe)
  :config
  (add-to-list 'code-cells-eval-region-commands
               (cons 'ess-r-mode
                     (lambda (start end) (ess-eval-region start end nil))))
  (add-to-list 'code-cells-eval-region-commands
               '(julia-ts-mode . eaalm-julia-send-region)))

(use-package ess-r-mode
  :ensure ess
  :defer t
  :preface
  (defun eaalm-ess-r-style ()
    "Indent R as Air does, in this buffer."
    (ess-set-style 'RStudio)
    ;; Eglot tells Air the indentation with it.
    (setq-local tab-width 2))
  :hook (ess-r-mode . eaalm-ess-r-style)
  :custom
  ;; It would run R and the .lintr of the project on every file.
  (ess-use-flymake nil))

(use-package julia-ts-mode
  :ensure t
  :defer t
  :mode "\\.jl\\'"
  :preface
  ;; The mode's own rules need a finished block: without its `end' they put
  ;; every line at the margin.
  (defun eaalm-julia-ts-style ()
    "Indent Julia by its keywords, as `julia-mode' does, in this buffer."
    (setq-local indent-line-function #'julia-indent-line
                indent-region-function nil))
  :hook (julia-ts-mode . eaalm-julia-ts-style)
  :config
  ;; The package pins the grammar, but does not install it.
  (treesit-ensure-installed 'julia))

(use-package julia-repl
  :ensure t
  :defer t
  :preface
  (defun eaalm-julia-send-region (start end)
    "Send the text from START to END to the Julia REPL."
    (let ((current-prefix-arg nil))     ; C-u means no newline at the end
      (save-mark-and-excursion
        (goto-char start)
        (push-mark end t t)
        (julia-repl-send-region-or-line))))
  :hook (julia-ts-mode . julia-repl-mode)
  :config
  (julia-repl-set-terminal-backend 'eat))

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers '((ess-r-mode) ("air" "language-server")))
  (add-to-list 'eglot-autostart-servers
               '((julia-ts-mode) ("jetls" "serve" "--stdio"))))

(provide 'init-notebooks)
;;; init-notebooks.el ends here
