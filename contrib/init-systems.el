;;; init-systems.el --- Zig, Nim, assembly, CMake -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.\(?:zig\|nim\|nasm\)\'

;;; Commentary:
;;
;; Languages close to the machine, and what builds them.
;;
;;   Zig       zig-ts-mode, indented as zig fmt
;;   Nim       nim-mode, indented as nimpretty
;;   Assembly  nasm-mode for .asm; Emacs's asm-mode for .s and .S, GNU
;;             as on x86, ARM and the rest
;;   CMake     Emacs's cmake-ts-mode, 2 spaces
;;
;; The code keys (C-c l, M-., F5, F7) are the core's.  The modes' own:
;;
;;   Zig  C-c C-r runs the file, C-c C-t its tests, C-c C-b C-b builds
;;   Nim  C-c C-c compiles and runs; C-c < and C-c > move a block
;;
;; Nothing has to be installed to edit: Zig's and CMake's grammars build
;; themselves (git and a C compiler).  Used when on PATH: zig, nim, nasm
;; and cmake, the language servers zls, nimlangserver, asm-lsp (for GNU
;; as, not for NASM) and neocmakelsp (or cmake-language-server), and gdb
;; 14+ or lldb-dap, which F7 debugs Zig, Nim and GNU as with.  In Zig and
;; Nim set a breakpoint (F9) first: the program does not stop by itself.
;; Nothing here is personal.

;;; Code:

;; Zig: 4 spaces, as zig fmt; bracket depth for a line in a block still
;; being typed.  The mode asks before it installs its grammar, so the
;; grammar is there before the mode starts.
(use-package zig-ts-mode
  :ensure t
  :defer t
  :preface
  (defun eaalm-zig-ts-style ()
    "Indent Zig as zig fmt does, in this buffer."
    (eaalm-treesit-brace-level-fallback 'zig 'zig-ts-indent-offset))
  :hook (zig-ts-mode . eaalm-zig-ts-style)
  :config
  (add-to-list 'treesit-language-source-alist
               '(zig "https://github.com/tree-sitter-grammars/tree-sitter-zig"
                     "v1.1.2"))
  (treesit-ensure-installed 'zig))

;; Nim: 2 spaces, as nimpretty; DEL ends a block.  The Nim project's own
;; mode: no tree-sitter one is maintained.  Its indentation is part of
;; what Nim code means and cannot be computed for code already written,
;; so indenting a region (C-c l f without a server) leaves it alone.
(use-package nim-mode
  :ensure t
  :defer t
  :preface
  (defun eaalm-nim-keep-indentation ()
    "Make indenting a region of Nim change nothing, in this buffer."
    (setq-local indent-region-function #'ignore))
  :hook ((nim-mode nimscript-mode) . eaalm-nim-keep-indentation))

;; NASM, which is what .asm mostly is; Emacs's own asm-mode knows none of
;; its instructions and macros.
(use-package nasm-mode
  :ensure t
  :defer t
  :mode "\\.n?asm\\'")

;; GNU as, for .s and .S.  asm-mode is written for a ; that starts a
;; comment: the character here is the one of the machine the code is for,
;; and lines with a # at the start are not all comments.
(use-package asm-mode
  :ensure nil
  :defer t
  :preface
  (defvar asm-comment-char)
  (declare-function asm-indent-line "asm-mode" ())
  (defun eaalm-asm-comment-char ()
    "Return the comment character of the GNU assembly in this buffer.
It is # on x86 and most others.  On ARM # starts a number: the character
is @ there, and on 64-bit ARM none but a Mac's ;, with // for everyone.
With nothing to go by, this machine's."
    (save-excursion
      (goto-char (point-min))
      (cond ((re-search-forward "\\_<[wx][0-9]+," nil t) ?\;)
            ;; An immediate after an operand, a register list, ARM's
            ;; directives; not a comment such as #1st.
            ((re-search-forward
              (concat "[[,][ \t]*#-?[0-9]\\|\\_<bx[ \t]+lr\\_>"
                      "\\|^[ \t]*\\.\\(?:syntax\\|arm\\|thumb\\)\\_>"
                      "\\|{[^}\n]*\\_<\\(?:r[0-9]+\\|lr\\|pc\\)\\_>")
              nil t)
             ?@)
            ((or (re-search-forward "%[a-z]" nil t)
                 (string-prefix-p "x86" system-configuration))
             ?#)
            (t asm-comment-char))))
  (defun eaalm-asm-indent-line ()
    "Indent the line as asm-mode does, with GNU as in mind.
A local label (.Lnext:) and a preprocessor line go to the margin, and a
# comment stays where it is.  For `indent-line-function'."
    (let ((line (save-excursion (back-to-indentation)
                                (buffer-substring (point) (pos-eol)))))
      (cond ((string-match-p
              (concat "\\`\\(?:\\.[^ \t]+:\\|#[ \t]*\\(?:include\\|define"
                      "\\|undef\\|if\\|el\\|endif\\)\\)")
              line)
             (indent-line-to 0))
            ((string-prefix-p "#" line) 'noindent)
            (t (asm-indent-line)))))
  (defun eaalm-asm-style ()
    "Indent and comment GNU assembly as its machine does, in this buffer.
A file that sets `asm-comment-char' itself keeps its own."
    (setq-local indent-line-function #'eaalm-asm-indent-line)
    (unless (local-variable-p 'asm-comment-char)
      (setq-local asm-comment-char (eaalm-asm-comment-char))))
  :hook (asm-mode . eaalm-asm-style)
  :config
  ;; A # is typed as it is, not as the electric comment key: it starts
  ;; #include and #define as well.
  (keymap-set asm-mode-map "#" #'self-insert-command))

;; CMake: 2 spaces.  Until its endif() is typed a block is a parse error,
;; which tree-sitter's rules put in the margin; the lines above say where
;; it goes.
(use-package cmake-ts-mode
  :ensure nil
  :defer t
  :preface
  (defvar cmake-ts-indent-offset)
  (defun eaalm-cmake-column (_node _parent bol)
    "Return the column of the CMake line at BOL.
In a command's parentheses, a level in from the command.  Otherwise as
the command above, a level in if that one opens a block, and a level
out if this one ends it.  An OFFSET for `treesit-simple-indent-rules',
from `column-0'."
    (if (nth 1 (save-excursion (syntax-ppss bol)))
        (eaalm-brace-level-column bol cmake-ts-indent-offset)
      (save-excursion
        (goto-char bol)
        (let* ((case-fold-search t)
               (ends (looking-at-p "\\(?:end\\|else\\)[a-z]*[ \t]*(")))
          (forward-comment (- (point)))
          (while-let (((not (bobp)))
                      (node (treesit-node-at (1- (point))))
                      ((equal (treesit-node-type node) "bracket_comment")))
            (goto-char (treesit-node-start node))
            (forward-comment (- (point))))
          (when-let* (((eq (char-before) ?\)))
                      (open (nth 1 (syntax-ppss (1- (point))))))
            (goto-char open))
          (back-to-indentation)
          (max 0 (+ (current-indentation)
                    (if (looking-at-p
                         (concat "\\(?:if\\|else\\|elseif\\|foreach\\|while"
                                 "\\|function\\|macro\\|block\\)[ \t]*("))
                        cmake-ts-indent-offset
                      0)
                    (if ends (- cmake-ts-indent-offset) 0)))))))
  (defun eaalm-cmake-ts-style ()
    "Indent CMake by its commands and blocks, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'cmake '(((parent-is "bracket_\\|quoted") no-indent 0)
              ;; Only while a block is unfinished: what parses is the mode's.
              (eaalm-treesit-in-error-p column-0 eaalm-cmake-column))))
  :hook (cmake-ts-mode . eaalm-cmake-ts-style))

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers '((zig-ts-mode) ("zls")))
  (add-to-list 'eglot-autostart-servers '((nim-mode) ("nimlangserver")))
  (add-to-list 'eglot-autostart-servers '((asm-mode) ("asm-lsp")))
  (add-to-list 'eglot-autostart-servers
               '((cmake-ts-mode) ("neocmakelsp" "stdio")
                 ("cmake-language-server"))))

;; F7: gdb or lldb-dap for a Zig or a Nim program, built with what a
;; debugger needs.  A .s file is built as C is, by make or cc.
(use-package dape
  :ensure nil
  :defer t
  :preface
  (defvar eaalm-dape-adapters)
  (defvar eaalm-debug-plain-debuggers)
  (defun eaalm-dape-zig-project-p ()
    "Return t if the project has a build.zig, for zig build."
    (file-exists-p (expand-file-name "build.zig" (dape-command-cwd))))
  (defun eaalm-dape-zig-program ()
    "Return the Zig program to debug: what `eaalm-dape-zig-build' makes.
A project's is called as its directory, the name zig init gives it."
    (if (eaalm-dape-zig-project-p)
        (concat "zig-out/bin/" (file-name-nondirectory
                                (directory-file-name (dape-command-cwd))))
      (eaalm-dape-source-program)))
  (defun eaalm-dape-zig-build ()
    "Return the command that builds the Zig project, or this file."
    (if (eaalm-dape-zig-project-p)
        "zig build"
      (format "zig build-exe -femit-bin=%s %s"
              (shell-quote-argument (eaalm-dape-source-program))
              (shell-quote-argument (dape-buffer-default)))))
  (defun eaalm-dape-source-program ()
    "Return this buffer's file without its extension, as a program."
    (file-name-sans-extension (dape-buffer-default)))
  (defun eaalm-dape-nim-build ()
    "Return the command that builds this Nim file for a debugger."
    (concat "nim c --debugger:native "
            (shell-quote-argument (dape-buffer-default))))
  :config
  (pcase-dolist (`(,language ,mode ,program ,build)
                 '((zig zig-ts-mode eaalm-dape-zig-program eaalm-dape-zig-build)
                   (nim nim-mode eaalm-dape-source-program eaalm-dape-nim-build)))
    (let ((names nil))
      (dolist (debugger '(lldb-dap gdb))
        (let ((name (intern (format "%s-%s" debugger language)))
              (config (copy-sequence (alist-get debugger dape-configs))))
          (setf (alist-get name dape-configs)
                (thread-first config
                              (plist-put 'modes (list mode))
                              (plist-put 'compile build)
                              (plist-put :program program)))
          (push name names)))
      (add-to-list 'eaalm-dape-adapters (cons (list mode) names))))
  (add-to-list 'eaalm-dape-adapters '((asm-mode) gdb lldb-dap))
  (add-to-list 'eaalm-debug-plain-debuggers
               '((zig-ts-mode nim-mode asm-mode nasm-mode) gdb "gdb")))

(provide 'init-systems)
;;; init-systems.el ends here
