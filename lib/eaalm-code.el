;;; eaalm-code.el --- What every language's setup shares  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: convenience
;; URL: https://github.com/emacs-os/EaaLM

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; The helpers the language setups of the modules and contrib modules
;; share: tree-sitter indentation rules by bracket depth, the definition
;; a closing bracket indents anew, whitespace that a save deletes
;; outside strings, and a buffer for a program's documentation; and the
;; tables a language adds its language server and debuggers to.  A
;; library, so that a module using them depends on it rather than on
;; init-code.  Loading it changes nothing.

;;; Code:

(require 'treesit)
;; Its table of servers, which each language adds to.  Loading it changes
;; nothing either.
(require 'eglot-autostart)

(defun eaalm-treesit-string-at-p (position)
  "Return t if tree-sitter has POSITION inside a string or a heredoc.
Return nil in a buffer without a parser."
  (and (treesit-available-p)
       (treesit-parser-list)
       (treesit-parent-until
        (treesit-node-on position position)
        (lambda (node)
          (and (string-match-p "string\\|heredoc\\|sigil\\|quoted"
                               (treesit-node-type node))
               (< (treesit-node-start node)
                  position
                  (treesit-node-end node))))
        t)
       t))

(defun eaalm-in-string-p (position)
  "Return t if POSITION is inside a string literal, a heredoc included.
Emacs's syntax scan and the tree-sitter parse are both asked, and
either saying so is enough: each misses strings the other knows."
  (or (and (nth 3 (save-excursion (syntax-ppss position))) t)
      (eaalm-treesit-string-at-p position)))

(defun eaalm-delete-trailing-whitespace ()
  "Delete trailing whitespace in this buffer, except inside strings.
As `delete-trailing-whitespace' does, the blank lines at the end of the
buffer too (`delete-trailing-lines'), but leave a string's own lines as
they are.  For `before-save-hook'."
  (save-excursion
    (save-match-data
      (goto-char (point-min))
      (while (re-search-forward "[ \t]+$" nil t)
        (let ((start (match-beginning 0))
              (end (match-end 0)))
          (unless (or (eaalm-in-string-p start) (eaalm-in-string-p end))
            (delete-region start end))))
      (when (and delete-trailing-lines
                 ;; really the end of the buffer, not of a narrowing
                 (= (goto-char (point-max)) (1+ (buffer-size)))
                 (<= (skip-chars-backward "\n") -2)
                 (not (eaalm-in-string-p (point))))
        (delete-region (1+ (point)) (point-max))))))

(defun eaalm-dotted-name-at-point ()
  "Return the dotted name at point, like os.path.join, or nil."
  (save-excursion
    (skip-chars-backward "[:alnum:]_.")
    (let ((start (point)))
      (skip-chars-forward "[:alnum:]_.")
      (let ((name (string-trim (buffer-substring-no-properties start (point))
                               "\\.+" "\\.+")))
        (unless (string-empty-p name) name)))))

(defun eaalm-show-doc-command (title program &rest args)
  "Show the output of PROGRAM with ARGS in another window.
The buffer is called *TITLE* and is read-only."
  (with-current-buffer (get-buffer-create (format "*%s*" title))
    (let ((inhibit-read-only t))
      (erase-buffer)
      (apply #'call-process program nil t nil args)
      (goto-char (point-min)))
    (special-mode)
    (display-buffer (current-buffer))))
;; Tree-sitter loses an unfinished block in an error node, so typing
;; its body indents at column 0 (C, C++, Rust, Go, Lua); once } or
;; end closes it the parse is sound again, and the block is indented
;; anew.

(defun eaalm-top-level-node-at-point ()
  "Return the top-level syntax node around point, or nil."
  (let ((node (treesit-node-at (point))))
    (while (and node (treesit-node-parent (treesit-node-parent node)))
      (setq node (treesit-node-parent node)))
    node))

(defun eaalm-block-closed-position ()
  "Return a position inside the block just closed, or nil.
That is after typing a } or an end, or a newline after a Lua until
line, whose condition completes the repeat."
  (cond ((eq last-command-event ?})
         ;; inside the }: just after it is past the block
         (1- (point)))
        ((and (eq last-command-event ?d)
              (equal (treesit-node-type (treesit-node-at (1- (point))))
                     "end"))
         (1- (point)))
        ((and (memq last-command-event '(?\n ?\r))
              (save-excursion
                (forward-line -1)
                (back-to-indentation)
                (looking-at-p "until\\_>")))
         (save-excursion (forward-line -1) (back-to-indentation) (point)))))

(defun eaalm-indent-defun-on-close ()
  "Indent the whole definition around a block just closed.
Outside a definition, indent the top-level statement around it (a Lua
script's for loop).  For `post-self-insert-hook'."
  (when-let* ((position (eaalm-block-closed-position))
              ;; syntax-ppss moves point to the position it is given
              ((not (nth 8 (save-excursion (syntax-ppss position)))))
              (node (save-excursion (goto-char position)
                                    (or (treesit-defun-at-point)
                                        (eaalm-top-level-node-at-point)))))
    (indent-region (treesit-node-start node) (treesit-node-end node))))

(defun eaalm-brace-level-column (bol offset)
  "Return the column OFFSET in from the line of the bracket around BOL.
At a closing bracket it is that line's column, and outside brackets 0:
the indentation the brackets alone give, for code tree-sitter cannot
parse yet."
  (save-excursion
    (goto-char bol)
    (let ((closes (looking-at-p "\\s)"))
          (open (nth 1 (syntax-ppss bol))))
      (if (not open)
          0
        (goto-char open)
        (+ (current-indentation) (if closes 0 offset))))))

(defun eaalm-treesit-prepend-indent-rules (language rules)
  "Put RULES ahead of LANGUAGE's tree-sitter indent rules, in this buffer."
  (setq-local treesit-simple-indent-rules
              (cons (cons language
                          (append rules (alist-get language
                                                   treesit-simple-indent-rules)))
                    (assq-delete-all language (copy-sequence
                                               treesit-simple-indent-rules)))))

(defun eaalm-treesit-append-indent-rules (language rules)
  "Put RULES after LANGUAGE's tree-sitter indent rules, in this buffer."
  (setq-local treesit-simple-indent-rules
              (cons (cons language
                          (append (alist-get language
                                             treesit-simple-indent-rules)
                                  rules))
                    (assq-delete-all language (copy-sequence
                                               treesit-simple-indent-rules)))))

(defun eaalm-open-bracket-ends-line-p (_node _parent bol)
  "Return t if BOL is inside a bracket that ends the line it opens.
As in a hash or argument list laid out one entry a line.  A MATCHER for
`treesit-simple-indent-rules'."
  (save-excursion
    (let ((open (nth 1 (syntax-ppss bol))))
      (and open
           (progn (goto-char (1+ open))
                  (looking-at-p "[ \t]*\\(?:|[^|\n]*|[ \t]*\\)?$"))))))

(defun eaalm-treesit-in-error-p (node parent _bol)
  "Return t if NODE, or PARENT where there is none, is in a parse error.
A MATCHER for `treesit-simple-indent-rules'."
  (let ((start (or node parent)))
    (and start
         (treesit-parent-until
          start (lambda (n) (equal (treesit-node-type n) "ERROR")) t)
         t)))
;; A block still being typed has no closing bracket yet, so the parse
;; is an error: no rule finds the line, or one finds it in the wrong
;; place (a mode's last catch-all puts it at column 0).

(defun eaalm-treesit-brace-level-fallback (language offset)
  "Indent by bracket depth what LANGUAGE's rules cannot, in this buffer.
A line in a parse error, or that no rule finds.  OFFSET is a variable
holding the columns of a level.  Rules prepended after this come first."
  (let ((rule `(column-0
                ,(lambda (_node _parent bol)
                   (eaalm-brace-level-column bol (symbol-value offset))))))
    (eaalm-treesit-prepend-indent-rules language `((eaalm-treesit-in-error-p ,@rule)))
    (eaalm-treesit-append-indent-rules language `((catch-all ,@rule)))))

(defun eaalm-indent-defuns-on-close ()
  "Make } or end indent anew the definition it closes, in this buffer."
  (add-hook 'post-self-insert-hook #'eaalm-indent-defun-on-close 90 t))

;; Each language adds its entries beside its mode, in the `:init' of its
;; form, so that they are known from the start, before the mode loads:
;; `eglot-autostart-servers' (init-lsp starts them) and these three, which
;; F7 reads (init-dap).

(defvar eaalm-dape-adapters nil
  "Debug adapters per language: (MODES CONFIGS...), the first usable used.
CONFIGS are names in `dape-configs'; one is usable when its adapter is
installed (its `ensure' passes).")

(defvar eaalm-dape-fetchers nil
  "Debug adapters F7 can fetch: (ID . PLIST), into `dape-adapter-dir'/ID.
:configs   the configs in `dape-configs' it serves
:needs     programs that must be on PATH to fetch and run it
:prompt    what F7 asks, without the question mark
:script    a shell command line: %1$s is its directory, %2$s the CPU
           (amd64 or arm64)
:open-vsx  instead, an extension NAMESPACE/NAME on Open VSX
:command   instead, a command to run
:then      what to say once :command ran
:installed a predicate; by default, its directory exists
:done      a function to call once fetched")

(defvar eaalm-debug-plain-debuggers nil
  "Debuggers without an adapter, per language: (MODES COMMAND NAME).")

(provide 'eaalm-code)
;;; eaalm-code.el ends here
