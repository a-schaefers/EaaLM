;;; init-web.el --- JSON, YAML, JavaScript, TypeScript, HTML and CSS -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; The web languages, indented as Prettier writes them: 2 spaces a level,
;; as Claude writes them by default.  Proven like the others, by typing
;; demo files in Emacs until identical to Prettier's.  The tree-sitter
;; modes and grammars come from init-code; HTML needed nothing.

;;; Code:

;; The tables each language adds its server and debuggers to, and the
;; helpers every language's setup shares (init-code loads it too).
(use-package eaalm-code
  :ensure nil
  :load-path "lib"
  :demand t)

;; JavaScript: 2 spaces, not js.el's 4.  A method chain one level in
;; from the line it starts on, as TypeScript's own rule does, not lined
;; up past `return'; and a block's body one level in from its { line.
;; In both, the first line under an opener not yet closed (an object
;; literal, a constructor's body, parameters) is a parse error no rule
;; finds; bracket depth places it, after every rule of the mode's own.
(use-package js
  :ensure nil
  :defer t
  :init
  ;; Its language server and debuggers (init-lsp, init-dap), known from the
  ;; start, before the mode loads.  TypeScript has the same server, so a
  ;; project has one, and js-debug debugs both.
  (add-to-list 'eglot-autostart-servers
               '((js-ts-mode typescript-ts-mode tsx-ts-mode js-mode)
                 ("typescript-language-server" "--stdio"))
               t)
  (add-to-list 'eaalm-dape-adapters '((js-mode js-ts-mode) js-debug-node) t)
  (add-to-list 'eaalm-dape-fetchers
               '(js-debug
                 :configs (js-debug-node js-debug-ts-node js-debug-tsx
                           js-debug-node-attach js-debug-chrome)
                 :needs ("node" "curl" "tar")
                 :prompt "Fetch js-debug for dape (its GitHub release)"
                 :script "tag=$(curl -fsSLI -o /dev/null -w '%%{url_effective}' \
https://github.com/microsoft/vscode-js-debug/releases/latest) && \
tag=${tag##*/} && rm -rf %1$s && mkdir -p %1$s && \
curl -fsSL https://github.com/microsoft/vscode-js-debug/releases/download/\
$tag/js-debug-dap-$tag.tar.gz | tar -xz -C %1$s --strip-components=1")
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((js-mode js-ts-mode) eaalm-node-inspect "node inspect")
               t)
  :preface
  (defun eaalm-js-brace-level-offset (_node _parent bol)
    "Return the column for the line at BOL: its bracket depth.
An OFFSET for `treesit-simple-indent-rules'."
    (eaalm-brace-level-column bol js-indent-level))
  (defun eaalm-js-ts-style ()
    "Indent JavaScript as Prettier does, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'javascript
     '(((parent-is "member_expression") parent-bol js-indent-level)
       ((and (parent-is "statement_block") (node-is "}")) parent-bol 0)
       ((parent-is "statement_block") parent-bol js-indent-level)))
    (eaalm-treesit-append-indent-rules
     'javascript '((catch-all column-0 eaalm-js-brace-level-offset))))
  :custom
  (js-indent-level 2)
  :hook (js-ts-mode . eaalm-js-ts-style))

;; TypeScript: a callback's body one level in from the line its { is on
;; (.filter((x) => {), not from the statement the chain began; bracket
;; depth for a line in an opener not yet closed, as in JavaScript.
(use-package typescript-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its debuggers (init-dap), known from the start, before the mode
  ;; loads.  Its language server and js-debug are JavaScript's (above).
  (add-to-list 'eaalm-dape-adapters
               '((typescript-mode typescript-ts-mode tsx-ts-mode)
                 js-debug-tsx js-debug-ts-node js-debug-node)
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((typescript-mode typescript-ts-mode tsx-ts-mode)
                 eaalm-node-inspect "node inspect")
               t)
  :preface
  (defun eaalm-typescript-brace-level-offset (_node _parent bol)
    "Return the column for the line at BOL: its bracket depth.
An OFFSET for `treesit-simple-indent-rules'."
    (eaalm-brace-level-column bol typescript-ts-mode-indent-offset))
  (defun eaalm-typescript-ts-style ()
    "Indent TypeScript as Prettier does, in this buffer."
    (let ((language (if (derived-mode-p 'tsx-ts-mode) 'tsx 'typescript)))
      (eaalm-treesit-prepend-indent-rules
       language
       '(((and (parent-is "statement_block") (node-is "}")) parent-bol 0)
         ((parent-is "statement_block") parent-bol
          typescript-ts-mode-indent-offset)))
      (eaalm-treesit-append-indent-rules
       language '((catch-all column-0 eaalm-typescript-brace-level-offset)))))
  :hook ((typescript-ts-mode tsx-ts-mode) . eaalm-typescript-ts-style))

;; JSON: indentation is the bracket depth, nothing else, so it is
;; counted from the brackets.  json-ts-mode's rules find no line in an
;; object still being typed: until its } exists the parse is an error.
(use-package json-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server (init-lsp), known from the start,
  ;; before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((json-ts-mode js-json-mode)
                 ("vscode-json-language-server" "--stdio"))
               t)
  :preface
  (defun eaalm-json-brace-level-offset (_node _parent bol)
    "Return the column for the line at BOL: its bracket depth.
An OFFSET for `treesit-simple-indent-rules'."
    (eaalm-brace-level-column bol json-ts-mode-indent-offset))
  (defun eaalm-json-ts-style ()
    "Indent JSON by bracket depth, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'json '((catch-all column-0 eaalm-json-brace-level-offset))))
  :hook (json-ts-mode . eaalm-json-ts-style))

;; CSS: 2 spaces, not css-mode's 4, counted from the brackets as in JSON
;; (an @media block being typed is a parse error too), and one level more
;; for a value continued from a prop: line, as Prettier breaks them:
;;   box-shadow:
;;     0 1px 2px black,
;;     0 4px 8px gray;
(use-package css-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server (init-lsp), known from the start,
  ;; before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((css-ts-mode css-mode)
                 ("vscode-css-language-server" "--stdio"))
               t)
  :preface
  (defun eaalm-css-continuation-p (bol base)
    "Return t if the line at BOL continues a value; BASE is its depth.
So it does after a line ending in a colon, or after a continued line
ending in a comma."
    (save-excursion
      (goto-char bol)
      (and (not (looking-at-p "[ \t]*}"))
           (re-search-backward "^[ \t]*[^ \t\n]" nil t)
           (let ((indentation (current-indentation)))
             (end-of-line)
             (skip-chars-backward " \t")
             (or (eq (char-before) ?:)
                 (and (eq (char-before) ?,) (> indentation base)))))))
  (defun eaalm-css-brace-level-offset (_node _parent bol)
    "Return the column for the line at BOL: bracket depth, or a level more.
An OFFSET for `treesit-simple-indent-rules'."
    (let ((base (eaalm-brace-level-column bol css-indent-offset)))
      (if (eaalm-css-continuation-p bol base)
          (+ base css-indent-offset)
        base)))
  (defun eaalm-css-ts-style ()
    "Indent CSS by bracket depth, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'css '((catch-all column-0 eaalm-css-brace-level-offset))))
  :custom
  (css-indent-offset 2)
  :hook (css-ts-mode . eaalm-css-ts-style))

;; HTML (.html opens in mhtml-ts-mode, html-ts-mode with CSS and JS in
;; it): while <html> or <body> is still open, the whole page is a parse
;; error and no rule finds a line.  Until it parses, a line follows the
;; one above it: a level in after a line that opens a tag it does not
;; close, a level out at a closing tag, as Prettier lays them out.
(use-package html-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server (init-lsp), known from the start,
  ;; before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((html-ts-mode mhtml-ts-mode mhtml-mode html-mode)
                 ("vscode-html-language-server" "--stdio"))
               t)
  :preface
  (defvar eaalm-html-void-elements
    '("area" "base" "br" "col" "embed" "hr" "img" "input" "link" "meta"
      "source" "track" "wbr")
    "HTML elements that have no closing tag.")
  (defun eaalm-html-line-opens-p ()
    "Return t if this line opens more tags than it closes."
    (let ((depth 0)
          (end (line-end-position)))
      (save-excursion
        (beginning-of-line)
        (while (re-search-forward
                "<\\(/\\)?\\([a-zA-Z][a-zA-Z0-9-]*\\)[^>]*?\\(/\\)?>" end t)
          (cond ((match-beginning 1) (setq depth (1- depth)))
                ((or (match-beginning 3)
                     (member (downcase (match-string 2)) eaalm-html-void-elements)))
                (t (setq depth (1+ depth))))))
      (> depth 0)))
  (defun eaalm-html-error-offset (_node _parent bol)
    "Return the column for the line at BOL from the line above it.
An OFFSET for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (let ((closes (looking-at-p "[ \t]*</"))
            (column 0))
        (when (re-search-backward "^[ \t]*[^ \t\n]" nil t)
          (setq column (+ (current-indentation)
                          (if (eaalm-html-line-opens-p) html-ts-mode-indent-offset 0))))
        (max 0 (if closes (- column html-ts-mode-indent-offset) column)))))
  (defun eaalm-html-ts-style ()
    "Indent HTML being typed as Prettier lays it out, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'html '((eaalm-treesit-in-error-p column-0 eaalm-html-error-offset))))
  :hook ((html-ts-mode mhtml-ts-mode) . eaalm-html-ts-style))

;; YAML: Emacs's yaml-ts-mode has no indentation at all.  Indentation is
;; YAML's syntax, as in Python, so a line keeps the one it has: RET
;; starts the next line where it most likely goes (one level in after a
;; key that opens a block or a "- key:" item), and DEL in the indentation
;; goes back a level.
(use-package yaml-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server (init-lsp), known from the start,
  ;; before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((yaml-ts-mode yaml-mode) ("yaml-language-server" "--stdio"))
               t)
  :preface
  (defvar eaalm-yaml-indent-offset 2
    "Columns of one YAML indentation level.")
  (defun eaalm-yaml-new-line-column ()
    "Return the column a new line here most likely starts at.
The previous line's indentation, one level deeper after a key that
opens a block (key:, key: |, key: >, key: &anchor) or an item with a
key (- key: v)."
    (save-excursion
      (beginning-of-line)
      (if (not (re-search-backward "^[ \t]*[^ \t\n#]" nil t))
          0
        (back-to-indentation)
        (let ((column (current-column))
              (opens (looking-at-p "- [^ \n]+:\\( \\|$\\)")))
          (end-of-line)
          (skip-chars-backward " \t")
          (+ column
             (if (or opens
                     (looking-back ":\\(?: &[^ \t\n]+\\)?\\(?: [|>][-+0-9]*\\)?"
                                   (line-beginning-position)))
                 eaalm-yaml-indent-offset
               0))))))
  (defun eaalm-yaml-indent-line ()
    "Indent a blank line to where it most likely goes; keep the others.
Only a line deeper than any could be is brought back.  For
`indent-line-function'."
    (let ((column (eaalm-yaml-new-line-column)))
      (when (or (> (current-indentation) column)
                (save-excursion (beginning-of-line) (looking-at-p "[ \t]*$")))
        (indent-line-to column))))
  (defun eaalm-yaml-dedent-backspace (n)
    "Delete N characters backward; in the indentation, a level instead."
    (interactive "p")
    (if (and (= n 1) (not (use-region-p)) (> (current-column) 0)
             (save-excursion (skip-chars-backward " ") (bolp)))
        (delete-region (save-excursion
                         (move-to-column (* eaalm-yaml-indent-offset
                                            (/ (1- (current-column))
                                               eaalm-yaml-indent-offset)))
                         (point))
                       (point))
      (backward-delete-char-untabify n)))
  (defun eaalm-yaml-ts-style ()
    "Indent YAML as typed, a level at a time, in this buffer."
    (setq-local indent-tabs-mode nil
                indent-line-function #'eaalm-yaml-indent-line
                indent-region-function #'indent-region-line-by-line))
  :hook (yaml-ts-mode . eaalm-yaml-ts-style)
  :bind (:map yaml-ts-mode-map
         ("DEL" . eaalm-yaml-dedent-backspace)))

(provide 'init-web)
;;; init-web.el ends here
