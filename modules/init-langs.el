;;; init-langs.el --- GDScript, C#, Java, Clojure, shell, Docker, Ruby, Elixir -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; More languages, each indented as its community writes it, as Claude
;; writes it by default.  Proven like the others: a demo file typed key
;; by key in Emacs, block by block, until identical to the original.
;; Tree-sitter and grammar installation come from init-code; two modes are
;; packages (GDScript, Clojure), the rest are built in.

;;; Code:

;; The tables each language adds its server and debuggers to, and the
;; helpers every language's setup shares (init-code loads it too).
(use-package eaalm-code
  :ensure nil
  :load-path "lib"
  :demand t)

;; GDScript: Godot's own style, tabs, as the Godot editor writes it.
;; Its indentation is python.el's, kept by gdscript-ts-mode: RET goes a
;; level in after a colon and out after return, DEL deletes a tab, a
;; level.  A closing bracket alone on its line goes back to the column
;; of the line that opened it, as after a multi-line lambda:
;;   tween.finished.connect(func():
;;       queue_free()
;;   )
(use-package gdscript-mode
  :ensure t
  :defer t
  :mode ("\\.gd\\'" . gdscript-ts-mode)
  :preface
  (defun eaalm-gdscript-block-after-bracket-column ()
    "Return the column of a block opened by a line like \"]:\", or nil.
That is, when the line above starts with a closing bracket and ends
with a colon (for item in [ ... ]:), one level in from the line that
opened the bracket."
    (save-excursion
      (beginning-of-line)
      (when (re-search-backward "^[ \t]*[^ \t\n]" nil t)
        (back-to-indentation)
        (when (and (looking-at-p "\\s)")
                   (save-excursion (end-of-line) (skip-chars-backward " \t")
                                   (eq (char-before) ?:)))
          (let ((open (nth 1 (save-excursion (syntax-ppss (point))))))
            (when open
              (goto-char open)
              (+ (current-indentation) gdscript-indent-offset)))))))
  (defun eaalm-gdscript-indent-line ()
    "Indent the line as gdscript-mode does, a closing bracket as opened.
For `indent-line-function'."
    (let ((open (save-excursion
                  (back-to-indentation)
                  (and (looking-at-p "\\s)")
                       (nth 1 (syntax-ppss)))))
          (block (eaalm-gdscript-block-after-bracket-column)))
      (cond
       (open
        (let ((column (save-excursion (goto-char open) (current-indentation))))
          (if (<= (current-column) (current-indentation))
              (indent-line-to column)
            (save-excursion (indent-line-to column)))))
       (block
        (if (<= (current-column) (current-indentation))
            (indent-line-to block)
          (save-excursion (indent-line-to block))))
       (t (gdscript-indent-line-function)))))
  (defun eaalm-gdscript-indent-closing-bracket ()
    "Indent the line a closing bracket starts, back to its opener's line.
For `post-self-insert-hook'."
    (when (and (memq last-command-event '(?\) ?\] ?\}))
               (save-excursion (backward-char) (skip-chars-backward " \t") (bolp)))
      (eaalm-gdscript-indent-line)))
  (defun eaalm-gdscript-style ()
    "Indent GDScript as the Godot editor writes it, in this buffer."
    (setq-local indent-line-function #'eaalm-gdscript-indent-line)
    (add-hook 'post-self-insert-hook #'eaalm-gdscript-indent-closing-bracket nil t))
  :hook (gdscript-ts-mode . eaalm-gdscript-style)
  :init
  ;; Its debuggers (init-dap), known from the start,
  ;; before the mode loads.
  (add-to-list 'eaalm-dape-adapters
               '((gdscript-mode gdscript-ts-mode) godot)
               t)
  (add-to-list 'eaalm-dape-fetchers
               '(godot
                 :configs (godot) :needs ("godot")
                 :prompt "Open the Godot editor, for dape to attach to"
                 :command gdscript-godot-open-project-in-editor
                 :then "F7 again once the editor is up"
                 :installed eaalm-dape-godot-running-p)
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((gdscript-mode gdscript-ts-mode)
                 gdscript-godot-run-project-debug "gdscript-mode's debugger")
               t)
  (add-to-list 'treesit-language-source-alist
               '(gdscript "https://github.com/PrestonKnopp/tree-sitter-gdscript"
                          "v6.1.0"))
  :config
  ;; The function keys mean here what they mean everywhere: F6 switches
  ;; the indentation style, F7 debugs and F9 sets a breakpoint (init-dap,
  ;; which uses gdscript-mode's own debugger when it is the one running).
  ;; F5 stays gdscript-mode's: for Godot, compiling is running the project.
  (dolist (key '("<f6>" "<f7>" "<f9>"))
    (keymap-unset gdscript-mode-map key t)))

;; C#: 4 spaces, as dotnet format: a constructor's : base(...) one level
;; in from the constructor.
(use-package csharp-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server and debuggers (init-lsp, init-dap), known from the
  ;; start, before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((csharp-ts-mode csharp-mode)
                 ("csharp-ls") ("OmniSharp" "-lsp") ("omnisharp" "-lsp"))
               t)
  (add-to-list 'eaalm-dape-adapters
               '((csharp-mode csharp-ts-mode) netcoredbg)
               t)
  (add-to-list 'eaalm-dape-fetchers
               '(netcoredbg
                 :configs (netcoredbg) :needs ("dotnet" "curl" "tar")
                 :prompt "Fetch netcoredbg for dape (its GitHub release)"
                 :script "rm -rf %1$s && mkdir -p %1$s && \
url=https://github.com/Samsung/netcoredbg/releases/latest/download && \
if [ \"$(uname)\" = Darwin ]; then curl -fsSL -o %1$s.zip \
$url/netcoredbg-osx-arm64.zip && tar -xf %1$s.zip -C %1$s \
--strip-components=1 netcoredbg && rm %1$s.zip; else curl -fsSL \
$url/netcoredbg-linux-%2$s.tar.gz | tar -xz -C %1$s --strip-components=1; fi")
               t)
  :preface
  (defun eaalm-previous-line-ends-p (bol regexp)
    "Return t if the code before BOL, past blank lines, ends with REGEXP."
    (save-excursion
      (goto-char bol)
      (skip-chars-backward " \t\n")
      (looking-back regexp (line-beginning-position))))
  (defun eaalm-after-arrow-p (_node _parent bol)
    "Return t if the line before BOL ends with =>, its body to come.
A MATCHER for `treesit-simple-indent-rules'."
    (eaalm-previous-line-ends-p bol "=>"))
  (defun eaalm-ternary-then-p (_node _parent bol)
    "Return t if BOL starts the ? branch of a conditional.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion (goto-char bol) (looking-at-p "\\?[ \t]")))
  (defun eaalm-ternary-else-p (_node _parent bol)
    "Return t if BOL starts the : branch after a ? line.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (and (looking-at-p ":[ \t]")
           (progn (forward-line -1) (back-to-indentation)
                  (looking-at-p "\\?[ \t]")))))
  (defun eaalm-linq-clause-p (_node _parent bol)
    "Return t if BOL starts a query clause under another one.
A MATCHER for `treesit-simple-indent-rules'."
    (let ((clause "\\(?:from\\|where\\|orderby\\|group\\|select\\|join\\|let\\)\\_>"))
      (save-excursion
        (goto-char bol)
        (and (looking-at-p clause)
             (progn (forward-line -1) (back-to-indentation)
                    (looking-at-p clause))))))
  (defun eaalm-collection-argument-p (_node _parent bol)
    "Return t if BOL starts a [ collection, the argument of the ( above.
A MATCHER for `treesit-simple-indent-rules'."
    (and (eq (char-after bol) ?\[)
         (eaalm-previous-line-ends-p bol "(")))
  (defun eaalm-switch-brace-p (_node _parent bol)
    "Return t if BOL starts the { of a switch expression's arms.
A MATCHER for `treesit-simple-indent-rules'."
    (and (eq (char-after bol) ?{)
         (eaalm-previous-line-ends-p bol "\\_<switch")))
  (defun eaalm-previous-line-bol (_node _parent bol)
    "Return the indentation's start on the nonblank line before BOL.
An ANCHOR for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (re-search-backward "[^ \t\n]" nil t)
      (back-to-indentation)
      (point)))
  (defun eaalm-csharp-ts-style ()
    "Indent C# as dotnet format does, in this buffer."
    (eaalm-treesit-brace-level-fallback 'c-sharp 'csharp-ts-indent-offset)
    (eaalm-treesit-prepend-indent-rules
     'c-sharp
     '((eaalm-after-arrow-p eaalm-previous-line-bol csharp-ts-indent-offset)
       (eaalm-switch-brace-p eaalm-previous-line-bol 0)
       (eaalm-ternary-then-p eaalm-previous-line-bol csharp-ts-indent-offset)
       (eaalm-ternary-else-p eaalm-previous-line-bol 0)
       (eaalm-linq-clause-p eaalm-previous-line-bol 0)
       (eaalm-collection-argument-p eaalm-previous-line-bol 0)
       ((node-is "constructor_initializer") parent-bol
        csharp-ts-indent-offset)
       ((parent-is "arrow_expression_clause") parent-bol
        csharp-ts-indent-offset))))
  :hook (csharp-ts-mode . eaalm-csharp-ts-style))

;; Java: 4 spaces, and arguments continued on new lines 8 in, as method
;; chains already are (IntelliJ's continuation indent).
(use-package java-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server and debuggers (init-lsp, init-dap), known from the
  ;; start, before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((java-ts-mode java-mode) ("jdtls"))
               t)
  (add-to-list 'eaalm-dape-adapters '((java-mode java-ts-mode) jdtls) t)
  (add-to-list 'eaalm-dape-fetchers
               '(java-debug
                 :configs (jdtls) :needs ("jdtls" "curl")
                 :prompt "Fetch java-debug for dape and jdtls (Maven Central)"
                 :script "mkdir -p %1$s && v=$(curl -fsSL \
https://repo1.maven.org/maven2/com/microsoft/java/\
com.microsoft.java.debug.plugin/maven-metadata.xml | \
sed -n 's:.*<release>\\(.*\\)</release>.*:\\1:p') && \
curl -fsSL -o %1$s/java-debug.jar https://repo1.maven.org/maven2/com/\
microsoft/java/com.microsoft.java.debug.plugin/$v/\
com.microsoft.java.debug.plugin-$v.jar"
                 :done eaalm-dape-java-debug-register)
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((java-mode java-ts-mode) jdb "jdb")
               t)
  :preface
  (defun eaalm-java-continuation-offset (&rest _)
    "Return the continuation indent: two levels.
An OFFSET for `treesit-simple-indent-rules'."
    (* 2 java-ts-mode-indent-offset))
  (defun eaalm-after-thin-arrow-p (_node _parent bol)
    "Return t if the line before BOL ends with ->, its body to come.
A MATCHER for `treesit-simple-indent-rules'."
    (eaalm-previous-line-ends-p bol "->"))
  (defun eaalm-chain-line-p (_node _parent bol)
    "Return t if BOL starts a method call continuing a chain (.map(...)).
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion (goto-char bol) (looking-at-p "\\.[a-zA-Z_]")))
  (defun eaalm-java-chain-column (_node _parent bol)
    "Return the column of the chain line at BOL.
Lines deeper in brackets (a lambda's body) are passed over: under a
chain line at the same depth it lines up, under any other line it
continues it, two levels in.  An OFFSET for
`treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (let ((depth (car (syntax-ppss bol)))
            column)
        (goto-char bol)
        (while (and (not column) (= 0 (forward-line -1)))
          (back-to-indentation)
          (let ((here (car (syntax-ppss))))
            (unless (or (> here depth) (looking-at-p "$"))
              (setq column (+ (current-indentation)
                              (if (and (= here depth) (looking-at-p "\\."))
                                  0
                                (* 2 java-ts-mode-indent-offset)))))))
        (or column 0))))
  (defun eaalm-in-parens-p (_node _parent bol)
    "Return t if the innermost bracket open at BOL is a (.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion
      (let ((open (nth 1 (syntax-ppss bol))))
        (and open (eq (char-after open) ?\()))))
  (defun eaalm-java-parens-column (_node _parent bol)
    "Return the column of the line at BOL in parens: continuation indent.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (goto-char (nth 1 (syntax-ppss bol)))
      (+ (current-indentation) (* 2 java-ts-mode-indent-offset))))
  (defun eaalm-java-ts-style ()
    "Indent Java as IntelliJ does, in this buffer."
    (eaalm-treesit-brace-level-fallback 'java 'java-ts-mode-indent-offset)
    (eaalm-treesit-prepend-indent-rules
     'java
     '((eaalm-after-thin-arrow-p eaalm-previous-line-bol eaalm-java-continuation-offset)
       (eaalm-chain-line-p column-0 eaalm-java-chain-column)
       (eaalm-in-parens-p column-0 eaalm-java-parens-column)
       ((parent-is "argument_list") parent-bol eaalm-java-continuation-offset)
       ;; A row of a 2-D array, not a brace on its own line.
       ((and (node-is "array_initializer") (parent-is "array_initializer"))
        parent-bol java-ts-mode-indent-offset))))
  :hook (java-ts-mode . eaalm-java-ts-style))

;; Clojure: cljfmt's style, which clojure-ts-mode follows already.
;; Its own file types are registered only once it loads, so the common
;; ones load it.
(use-package clojure-ts-mode
  :ensure t
  :defer t
  :init
  ;; Its language server (init-lsp), known from the start,
  ;; before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((clojure-ts-mode clojure-mode) ("clojure-lsp"))
               t)
  :mode (("\\.\\(clj\\|edn\\)\\'" . clojure-ts-mode)
         ("\\.cljs\\'" . clojure-ts-clojurescript-mode)
         ("\\.cljc\\'" . clojure-ts-clojurec-mode)))

;; Shell (bash-ts-mode for bash and sh): 4 spaces, case patterns one
;; level in, their bodies two.  bash-ts-mode indents with sh-mode's SMIE
;; rules, which miss a body under the :) of getopts.
(use-package sh-script
  :ensure nil
  :defer t
  :init
  ;; Its language server and debuggers (init-lsp, init-dap), known from the
  ;; start, before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((bash-ts-mode sh-mode) ("bash-language-server" "start"))
               t)
  (add-to-list 'eaalm-dape-adapters '((sh-mode bash-ts-mode) bash-debug) t)
  (add-to-list 'eaalm-dape-fetchers
               '(bash-debug
                 :configs (bash-debug) :needs ("node" "curl" "unzip")
                 :prompt "Fetch bash-debug for dape (Open VSX)"
                 :open-vsx "rogalmic/bash-debug")
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((sh-mode bash-ts-mode) eaalm-bash-trace "bash -x")
               t)
  :preface
  (defun eaalm-sh-indent-after-case-pattern ()
    "Return the column under a case pattern alone on its line, or nil.
For `smie-indent-functions'."
    (save-excursion
      (beginning-of-line)
      (when (and (re-search-backward "^[ \t]*[^ \t\n]" nil t)
                 (looking-at "[ \t]*[^ \t\n()#;]+)[ \t]*$"))
        (+ (current-indentation) sh-basic-offset))))
  (defun eaalm-sh-previous-statement ()
    "Move to the start of the statement on the nonblank line above.
Back past lines continued with a backslash.  Return nil at the top."
    (beginning-of-line)
    (when (re-search-backward "^[ \t]*[^ \t\n]" nil t)
      (while (save-excursion
               (and (= 0 (forward-line -1))
                    (progn (end-of-line) (eq (char-before) ?\\))))
        (forward-line -1))
      (back-to-indentation)
      t))
  (defun eaalm-sh-previous-line-opens-p ()
    "Return t if the nonblank line above opens a body: do, then, {, ..."
    (save-excursion
      (beginning-of-line)
      (and (re-search-backward "[^ \t\n]" nil t)
           (progn (forward-char)
                  (looking-back "\\(?:{\\|\\_<\\(?:do\\|then\\|else\\|in\\)\\)"
                                (line-beginning-position))))))
  (defun eaalm-sh-previous-line-continues-p ()
    "Return t if the nonblank line above goes on: \\, |, && or (."
    (save-excursion
      (beginning-of-line)
      (and (re-search-backward "[^ \t\n]" nil t)
           (memq (char-after) '(?\\ ?| ?& ?\()))))
  ;; Mid-typing, an unclosed while, if or { } group leaves SMIE lost:
  ;; a body after a pipe went a level out, the second line of a group
  ;; back to the group's column, its } a level too deep.  Each of these
  ;; follows from the lines above alone.
  (defun eaalm-sh-indent-by-lines-above ()
    "Return the column the lines above give this line, or nil.
A } goes to its { line's column; a line after a body's opener (do,
then, else, in, {) a level past that statement; a line in a { } group
under a finished statement lines up with it.  For
`smie-indent-functions'."
    (save-excursion
      (back-to-indentation)
      (let ((open (nth 1 (save-excursion (syntax-ppss (line-beginning-position))))))
        (cond
         ((and open (eq (char-after open) ?{) (looking-at-p "}"))
          (goto-char open)
          (current-indentation))
         ((looking-at-p "\\(?:fi\\|done\\|esac\\|else\\|elif\\|;;\\)\\_>") nil)
         ((eaalm-sh-previous-line-opens-p)
          (and (eaalm-sh-previous-statement)
               (+ (current-indentation) sh-basic-offset)))
         ((and open (eq (char-after open) ?{)
               (save-excursion (goto-char open)
                               (skip-chars-backward " \t")
                               (bolp))
               (not (eaalm-sh-previous-line-continues-p)))
          (and (eaalm-sh-previous-statement)
               (> (point) open)
               (current-indentation)))))))
  (defun eaalm-sh-style ()
    "Indent shell as it is written by hand, in this buffer."
    (add-hook 'smie-indent-functions #'eaalm-sh-indent-by-lines-above nil t)
    (add-hook 'smie-indent-functions #'eaalm-sh-indent-after-case-pattern nil t))
  :hook ((sh-base-mode . eaalm-sh-style)))

;; Dockerfile: instructions at column 0, lines continued with \ one level
;; in, the arguments of a continued && command (a package list) two.  It
;; follows from the lines alone, which also places lines of an
;; instruction still being typed, where the parse is an error.
(use-package dockerfile-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server (init-lsp), known from the start,
  ;; before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((dockerfile-ts-mode dockerfile-mode)
                 ("docker-langserver" "--stdio"))
               t)
  :preface
  (defvar eaalm-dockerfile-indent-offset 4
    "Columns a continued Dockerfile line is indented.")
  (defun eaalm-dockerfile-continued-line-p ()
    "Return t if the line before this one ends with a backslash."
    (save-excursion
      (and (= 0 (forward-line -1))
           (progn (end-of-line) (eq (char-before) ?\\)))))
  (defun eaalm-dockerfile-column (_node _parent bol)
    "Return the column of the Dockerfile line at BOL.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (goto-char bol)
      (if (not (eaalm-dockerfile-continued-line-p))
          0
        (let ((operator (looking-at-p "\\(?:&&\\|||\\||\\)")))
          (forward-line -1)
          (back-to-indentation)
          (let ((previous (current-indentation))
                (first (not (eaalm-dockerfile-continued-line-p)))
                (previous-operator (looking-at-p "\\(?:&&\\|||\\)")))
            (while (eaalm-dockerfile-continued-line-p) (forward-line -1))
            (let ((base (current-indentation)))
              (cond ((or operator first) (+ base eaalm-dockerfile-indent-offset))
                    (previous-operator (+ previous eaalm-dockerfile-indent-offset))
                    (t previous))))))))
  (defun eaalm-dockerfile-ts-style ()
    "Indent a Dockerfile as it is written by hand, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'dockerfile '((catch-all column-0 eaalm-dockerfile-column))))
  :hook (dockerfile-ts-mode . eaalm-dockerfile-ts-style))

;; Ruby: 2 spaces, as RuboCop: the elements of an array passed as an
;; argument one level in from the call's line, not lined up past its (.
(use-package ruby-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server and debuggers (init-lsp, init-dap), known from the
  ;; start, before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((ruby-ts-mode ruby-mode) ("ruby-lsp") ("solargraph" "stdio"))
               t)
  (add-to-list 'eaalm-dape-adapters '((ruby-mode ruby-ts-mode) rdbg) t)
  (add-to-list 'eaalm-dape-fetchers
               '(rdbg
                 :configs (rdbg) :needs ("gem")
                 :prompt "Fetch rdbg for dape (gem install --user-install debug)"
                 :script "gem install --user-install debug"
                 :installed eaalm-dape-rdbg-installed-p)
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((ruby-mode ruby-ts-mode)
                 eaalm-rdbg-console "the rdbg console")
               t)
  :preface
  (defun eaalm-ruby-brace-level-offset (_node _parent bol)
    "Return the column for the line at BOL: its bracket depth.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (eaalm-brace-level-column bol ruby-indent-level))
  ;; While a body's end is not typed yet the parse is an error, and
  ;; ruby-ts-mode's rules put its lines anywhere; these follow the lines.
  (defvar eaalm-ruby-closer-regexp
    "\\(?:end\\|else\\|elsif\\|when\\|in\\|rescue\\|ensure\\)\\_>"
    "Keywords that close a body or start the next branch of one.")
  (defun eaalm-ruby-opener-line-p ()
    "Return t if the line at point opens a body, as do, def or when do.
Not a one-liner (class E < StandardError; end) or an endless def."
    (save-excursion
      (back-to-indentation)
      (or (looking-at-p
           (concat "\\(?:def\\|class\\|module\\|if\\|unless\\|case"
                   "\\|while\\|until\\|for\\|begin\\|else\\|elsif"
                   "\\|when\\|in\\|rescue\\|ensure\\)\\_>"
                   "\\(?:[^;=\n]\\|==\\|=>\\)*$"))
          (progn (end-of-line)
                 (looking-back "\\_<do\\(?: |[^|\n]*|\\)?"
                               (line-beginning-position))))))
  (defun eaalm-ruby-after-opener-p (node parent bol)
    "Return t if BOL, in a parse error, follows a line opening a body.
A MATCHER for `treesit-simple-indent-rules'."
    (and (eaalm-treesit-in-error-p node parent bol)
         (save-excursion
           (goto-char bol)
           (and (re-search-backward "^[ \t]*[^ \t\n#]" nil t)
                (eaalm-ruby-opener-line-p)))))
  (defun eaalm-ruby-closer-p (node parent bol)
    "Return t if BOL, in a parse error, starts with end, else, when, ...
A MATCHER for `treesit-simple-indent-rules'."
    (and (eaalm-treesit-in-error-p node parent bol)
         (save-excursion (goto-char bol) (looking-at-p eaalm-ruby-closer-regexp))))
  (defun eaalm-ruby-closer-column (_node _parent bol)
    "Return the column of the opener the closing keyword at BOL belongs to.
Right after an opener (case, then when) its column; else the nearest
opener above, less indented than the line above.  An OFFSET for
`treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (goto-char bol)
      (if (not (re-search-backward "^[ \t]*[^ \t\n#]" nil t))
          0
        (let ((limit (current-indentation))
              column)
          (if (eaalm-ruby-opener-line-p)
              limit
            (while (and (not column) (= 0 (forward-line -1)))
              (when (and (not (looking-at-p "[ \t]*\\(?:#\\|$\\)"))
                         (< (current-indentation) limit)
                         (eaalm-ruby-opener-line-p))
                (setq column (current-indentation))))
            (or column 0))))))
  (defun eaalm-ruby-after-statement-p (node parent bol)
    "Return t if BOL, in a parse error, follows a finished statement.
Not a closing keyword (end, else, when, ...), nor a line continuing
the one above.  A MATCHER for `treesit-simple-indent-rules'."
    (and (eaalm-treesit-in-error-p node parent bol)
         (save-excursion
           (goto-char bol)
           (and (not (looking-at-p
                      (concat "\\(?:end\\|else\\|elsif\\|when\\|in\\|rescue"
                              "\\|ensure\\)\\_>\\|[.)}]\\|\\]")))
                (re-search-backward "[^ \t\n]" nil t)
                (not (memq (char-after) '(?, ?\\ ?\( ?\[ ?{ ?| ?+ ?- ?* ?/ ?= ?& ?.)))))))
  ;; A <<~ heredoc's body one level in from the line that opens it, its
  ;; terminator back at that line's column; a body line typed deeper
  ;; (nested JSON) keeps its indentation, which is the text's own.
  ;; Only <<~, where Ruby takes the indentation off again: in a plain
  ;; << or a <<- heredoc every column is the string's own, and a plain
  ;; one's terminator must stay in column 0, so those are left as typed.
  (defun eaalm-ruby-heredoc-body (bol)
    "Return the heredoc body node the line at BOL is in, or nil."
    (let ((node (treesit-node-at bol)))
      (and node
           (treesit-parent-until
            node (lambda (n) (equal (treesit-node-type n) "heredoc_body")) t))))
  (defun eaalm-ruby-heredoc-opener (body)
    "Return the text that opens the heredoc BODY, like <<~SQL, or nil.
It is the nearest opener before BODY with the name BODY's terminator
has, or just the nearest when BODY has no terminator yet."
    (let* ((end (seq-find (lambda (child)
                            (equal (treesit-node-type child) "heredoc_end"))
                          (treesit-node-children body)))
           (name (and end (string-trim (treesit-node-text end t))))
           ;; not typed yet: the parser puts an empty one at the end
           (name (and name (not (string-empty-p name)) name))
           (node body)
           opener)
      (while (and (not opener)
                  (setq node (treesit-search-forward
                              node "\\`heredoc_beginning\\'" t)))
        (when (or (not name)
                  (string-match-p (concat "\\`<<[-~]?[\"'`]?"
                                          (regexp-quote name) "[\"'`]?\\'")
                                  (treesit-node-text node t)))
          (setq opener (treesit-node-text node t))))
      opener))
  (defun eaalm-ruby-in-heredoc-p (_node _parent bol)
    "Return t if the line at BOL is in a <<~ heredoc, the indented kind.
A MATCHER for `treesit-simple-indent-rules'."
    (when-let* ((body (eaalm-ruby-heredoc-body bol))
                (opener (eaalm-ruby-heredoc-opener body)))
      (string-prefix-p "<<~" opener)))
  (defun eaalm-ruby-heredoc-opener-column (bol)
    "Return the indentation of the line opening the heredoc at BOL."
    (save-excursion
      (goto-char (treesit-node-start (eaalm-ruby-heredoc-body bol)))
      (when (bolp) (forward-line -1))
      (current-indentation)))
  (defun eaalm-ruby-heredoc-column (_node _parent bol)
    "Return the column of the heredoc line at BOL.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (let ((base (eaalm-ruby-heredoc-opener-column bol)))
      (save-excursion
        (goto-char bol)
        ;; The terminator by its node, not its looks: a body line that
        ;; is one word (deeper) is not one.
        (cond ((equal (treesit-node-type (treesit-node-at bol)) "heredoc_end")
               base)
              ((looking-at-p "[ \t]*$") (+ base ruby-indent-level))
              (t (max (current-indentation) (+ base ruby-indent-level)))))))
  (defun eaalm-ruby-ts-style ()
    "Indent Ruby as RuboCop does, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'ruby
     '((eaalm-ruby-in-heredoc-p column-0 eaalm-ruby-heredoc-column)
       (eaalm-open-bracket-ends-line-p column-0 eaalm-ruby-brace-level-offset)
       (eaalm-ruby-closer-p column-0 eaalm-ruby-closer-column)
       (eaalm-ruby-after-opener-p eaalm-previous-line-bol ruby-indent-level)
       (eaalm-ruby-after-statement-p eaalm-previous-line-bol 0))))
  :custom
  (ruby-bracketed-args-indent nil)
  :hook (ruby-ts-mode . eaalm-ruby-ts-style))

;; Elixir: 2 spaces, as mix format: a map's entries one level in from
;; the line the map opens on, its } back at that line's column; the
;; clauses of with and for lined up after the keyword; a @type's fields
;; under its name.
(use-package elixir-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server and debuggers (init-lsp, init-dap), known from the
  ;; start, before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((elixir-ts-mode heex-ts-mode elixir-mode)
                 ("expert" "--stdio") ("elixir-ls")
                 ("language_server.sh") ("lexical"))
               t)
  (add-to-list 'eaalm-dape-adapters
               '((elixir-mode elixir-ts-mode) elixir-ls)
               t)
  (add-to-list 'eaalm-dape-fetchers
               '(elixir-ls
                 :configs (elixir-ls) :needs ("elixir" "curl" "unzip")
                 :prompt "Fetch ElixirLS for dape (its GitHub release)"
                 :script "tag=$(curl -fsSLI -o /dev/null -w '%%{url_effective}' \
https://github.com/elixir-lsp/elixir-ls/releases/latest) && \
tag=${tag##*/} && curl -fsSL -o %1$s.zip https://github.com/elixir-lsp/\
elixir-ls/releases/download/$tag/elixir-ls-$tag.zip && rm -rf %1$s && \
unzip -q %1$s.zip -d %1$s && rm %1$s.zip && chmod +x %1$s/*.sh")
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((elixir-mode elixir-ts-mode) eaalm-iex-mix "iex -S mix")
               t)
  :preface
  (defun eaalm-elixir-map-entry-p (_node parent _bol)
    "Return t if PARENT holds a map's entries.
A MATCHER for `treesit-simple-indent-rules'."
    (member (treesit-node-type parent) '("keywords" "map_content")))
  (defun eaalm-elixir-map-bol (_node parent _bol)
    "Return the start of the line the map around PARENT opens on.
An ANCHOR for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char (treesit-node-start
                  (treesit-parent-until
                   parent (lambda (n) (equal (treesit-node-type n) "map")))))
      (back-to-indentation)
      (point)))
  ;; While a do's end is not typed yet the parse is an error and
  ;; elixir-ts-mode's rules go astray; these follow the lines instead.
  (defun eaalm-elixir-line-ends-p (regexp)
    "Return t if the code on the line at point ends with REGEXP."
    (save-excursion
      (end-of-line)
      (skip-chars-backward " \t")
      (looking-back regexp (line-beginning-position))))
  (defun eaalm-elixir-opener-line-p ()
    "Return t if the line at point opens a body: do, ->, else, rescue..."
    (or (eaalm-elixir-line-ends-p "\\(?:\\_<do\\|->\\)")
        (save-excursion
          (back-to-indentation)
          (looking-at-p "\\(?:else\\|rescue\\|after\\|catch\\)[ \t]*$"))))
  (defun eaalm-elixir-previous-line ()
    "Move to the indentation of the nonblank line above; nil at the top."
    (when (re-search-backward "^[ \t]*[^ \t\n#]" nil t)
      (back-to-indentation)
      t))
  (defun eaalm-elixir-in-error-p (node parent bol)
    "Return t if BOL is in a parse error, not in a string."
    (and (eaalm-treesit-in-error-p node parent bol)
         (not (nth 3 (save-excursion (syntax-ppss bol))))))
  (defun eaalm-elixir-closer-p (node parent bol)
    "Return t if BOL, in a parse error, starts with end, else, rescue...
A MATCHER for `treesit-simple-indent-rules'."
    (and (eaalm-elixir-in-error-p node parent bol)
         (save-excursion
           (goto-char bol)
           (looking-at-p "\\(?:end\\|else\\|rescue\\|after\\|catch\\)\\_>"))))
  (defun eaalm-elixir-closer-column (_node _parent bol)
    "Return the column of the do the closing keyword at BOL belongs to.
The nearest line above less indented than the one before BOL, passing
over clause heads (pattern ->).  An OFFSET for
`treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (goto-char bol)
      (if (not (eaalm-elixir-previous-line))
          0
        (let ((limit (if (eaalm-elixir-opener-line-p)
                         (1+ (current-indentation))
                       (current-indentation)))
              column)
          (while (and (not column) (eaalm-elixir-previous-line))
            (when (and (< (current-indentation) limit)
                       (not (eaalm-elixir-line-ends-p "->")))
              (setq column (current-indentation))))
          (or column 0)))))
  (defun eaalm-elixir-clause-head-p (node parent bol)
    "Return t if BOL, in a parse error, starts a clause: pattern ->.
After the first clause of a body.  A MATCHER for
`treesit-simple-indent-rules'."
    (and (eaalm-elixir-in-error-p node parent bol)
         (save-excursion
           (goto-char bol)
           (and (eaalm-elixir-line-ends-p "->")
                (eaalm-elixir-previous-line)
                (not (eaalm-elixir-opener-line-p))))))
  (defun eaalm-elixir-clause-column (_node _parent bol)
    "Return the column of the clause head before the one at BOL.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (goto-char bol)
      (let ((limit (progn (eaalm-elixir-previous-line) (current-indentation)))
            column)
        (while (and (not column) (eaalm-elixir-previous-line))
          (when (and (< (current-indentation) limit)
                     (eaalm-elixir-line-ends-p "->"))
            (setq column (current-indentation))))
        (or column 0))))
  (defun eaalm-elixir-statement-start (&optional clauses-only)
    "Move to where the statement on the line at point starts.
Back from an end to its do's line, over |> pipes, over a right-hand
side after =, and over clauses continued with a comma, as a with's.
With CLAUSES-ONLY, only over the clauses."
    (back-to-indentation)
    (let ((moved t))
      (while moved
        (setq moved
              (cond
               ((and (not clauses-only) (looking-at-p "end\\_>"))
                (let ((column (current-indentation)) found)
                  (while (and (not found) (eaalm-elixir-previous-line))
                    (when (and (= (current-indentation) column)
                               (not (looking-at-p
                                     "\\(?:end\\|else\\|rescue\\|after\\|catch\\)\\_>")))
                      (setq found t)))
                  found))
               ((and (not clauses-only) (looking-at-p "|>"))
                (eaalm-elixir-previous-line))
               ((save-excursion
                  (and (eaalm-elixir-previous-line)
                       (eaalm-elixir-line-ends-p (if clauses-only "," "[=,]"))))
                (eaalm-elixir-previous-line)))))
      (point)))
  (defun eaalm-elixir-statement-bol (_node _parent bol)
    "Return where the statement on the line above BOL starts.
An ANCHOR for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (eaalm-elixir-previous-line)
      (eaalm-elixir-statement-start)))
  (defun eaalm-elixir-clauses-bol (_node _parent bol)
    "Return where the clauses ending on the line above BOL start.
An ANCHOR for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (eaalm-elixir-previous-line)
      (eaalm-elixir-statement-start t)))
  (defun eaalm-elixir-after-opener-p (node parent bol)
    "Return t if BOL, in a parse error, follows a line opening a body.
A MATCHER for `treesit-simple-indent-rules'."
    (and (eaalm-elixir-in-error-p node parent bol)
         (save-excursion
           (goto-char bol)
           (and (eaalm-elixir-previous-line) (eaalm-elixir-opener-line-p)))))
  (defun eaalm-elixir-after-statement-p (node parent bol)
    "Return t if BOL, in a parse error, follows a finished statement.
A MATCHER for `treesit-simple-indent-rules'."
    (and (eaalm-elixir-in-error-p node parent bol)
         (save-excursion
           (goto-char bol)
           (and (eaalm-elixir-previous-line)
                (not (eaalm-elixir-line-ends-p "[,=(\\[{|>+*/-]\\|\\_<\\(?:when\\|and\\|or\\|in\\)"))))))
  ;; mix format lines up the clauses of with and for after the keyword.
  (defun eaalm-elixir-clause-continuation-p (_node _parent bol)
    "Return t if BOL continues the clauses of a with or for line.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (and (eaalm-elixir-previous-line)
           (eaalm-elixir-line-ends-p ",")
           (progn
             (while (and (not (looking-at-p "\\(?:with\\|for\\) "))
                         (save-excursion
                           (and (eaalm-elixir-previous-line)
                                (eaalm-elixir-line-ends-p ","))))
               (eaalm-elixir-previous-line))
             (looking-at-p "\\(?:with\\|for\\) ")))))
  (defun eaalm-elixir-clause-continuation-column (_node _parent bol)
    "Return the column after the with or for that BOL continues.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (goto-char bol)
      (eaalm-elixir-previous-line)
      (while (not (looking-at-p "\\(?:with\\|for\\) "))
        (eaalm-elixir-previous-line))
      (+ (current-column) (if (looking-at-p "with") 5 4))))
  ;; mix format nests a @type's struct fields under the type's name.
  (defun eaalm-elixir-in-type-p (_node _parent bol)
    "Return t if BOL is in brackets opened on a @type line.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion
      (let ((open (nth 1 (syntax-ppss bol))))
        (and open
             (progn (goto-char open)
                    (back-to-indentation)
                    (looking-at-p "@\\(?:type\\|typep\\|opaque\\) "))))))
  (defun eaalm-elixir-type-column (_node _parent bol)
    "Return the column of the @type line at BOL: 8 in, the closer 6.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (let ((closes (progn (goto-char bol) (looking-at-p "\\s)"))))
        (goto-char (nth 1 (syntax-ppss bol)))
        (+ (current-indentation) (if closes 6 8)))))
  ;; A pipeline's |> lines line up, also where the parse has none.
  (defun eaalm-elixir-pipe-line-p (_node _parent bol)
    "Return t if BOL starts with |>.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion (goto-char bol) (looking-at-p "|>")))
  (defun eaalm-elixir-brace-level-offset (_node _parent bol)
    "Return the column for the line at BOL: its bracket depth.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (eaalm-brace-level-column bol elixir-ts-indent-offset))
  (defun eaalm-elixir-ts-style ()
    "Indent Elixir as mix format does, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'elixir
     '((eaalm-elixir-in-type-p column-0 eaalm-elixir-type-column)
       ((and (parent-is "map") (node-is "}")) parent-bol 0)
       (eaalm-elixir-map-entry-p eaalm-elixir-map-bol elixir-ts-indent-offset)
       (eaalm-elixir-clause-continuation-p column-0
                                           eaalm-elixir-clause-continuation-column)
       (eaalm-elixir-pipe-line-p eaalm-previous-line-bol 0)
       (eaalm-open-bracket-ends-line-p column-0 eaalm-elixir-brace-level-offset)
       (eaalm-elixir-closer-p column-0 eaalm-elixir-closer-column)
       (eaalm-elixir-clause-head-p column-0 eaalm-elixir-clause-column)
       (eaalm-elixir-after-opener-p eaalm-elixir-clauses-bol elixir-ts-indent-offset)
       (eaalm-elixir-after-statement-p eaalm-elixir-statement-bol 0))))
  :hook (elixir-ts-mode . eaalm-elixir-ts-style))

(provide 'init-langs)
;;; init-langs.el ends here
