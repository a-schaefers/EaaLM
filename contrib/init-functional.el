;;; init-functional.el --- Haskell, OCaml, Scala, Elm, Gleam -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.\(?:hs\|lhs\|hsc\|cabal\|mli?\|ml[ly]\|scala\|sbt\|elm\|gleam\)\'

;;; Commentary:
;;
;; The typed functional languages: highlighting, indentation as each
;; one's formatter writes it, a REPL where there is one, and the code keys
;; of init-lsp and init-dap.
;;
;;   Haskell  haskell-mode   .hs .lhs .hsc .cabal; GHCi on C-c C-z
;;   OCaml    neocaml        .ml .mli, dune, opam, .mll .mly .mld;
;;                           the toplevel on C-c C-z, dune on C-c C-o
;;   Scala    scala-ts-mode  .scala .sc .sbt, Scala 3 and 2
;;   Elm      elm-mode       .elm; its REPL on C-c C-z
;;   Gleam    gleam-ts-mode  .gleam
;;
;; Where indentation is syntax (Haskell, Elm, Scala 3) RET can only
;; propose a column: TAB and S-TAB move the line in Haskell and Elm, DEL
;; takes it out in Scala.
;;
;; On the system, each optional: the compiler (ghc, ocaml, elm, gleam),
;; and the language server, which starts by itself in `trusted-content':
;; haskell-language-server-wrapper, ocamllsp, metals, elm-language-server,
;; or gleam itself.  C-c l f formats through the server.  F7 debugs with
;; hdb (Haskell) and ocamlearlybird (OCaml) where they are installed.
;; git and a C compiler for the grammars of OCaml, Scala and Gleam, which
;; the first file of each installs.
;;
;; Nothing here is personal.

;;; Code:

;; Haskell: the classic mode, 2 spaces, as ormolu.  haskell-ts-mode puts
;; the line after a do at column 0, and its TAB does not go through the
;; columns the layout allows.
;; GHCi: C-c C-z starts it, C-c C-l loads the file, C-c C-t says the type.
(use-package haskell-mode
  :ensure t
  :defer t)

;; M-. is the server's or the tags', as everywhere; haskell-mode's own
;; never asks the server, and wants a TAGS file in the project.
(use-package haskell
  :ensure nil
  :defer t
  :config
  (keymap-unset interactive-haskell-mode-map "M-." t))

;; OCaml: the indentation follows the project's .ocamlformat.  neocaml
;; pins its own grammars; installed as it loads, so it has no reason to
;; ask.  `end' indents anew the module it closes.
(use-package neocaml
  :ensure t
  :defer t
  :preface
  (defun eaalm-neocaml-leave-t-files ()
    "Open a .t file as before: it is Perl's and Raku's test file too.
neocaml's autoloads make every one a cram test; M-x neocaml-cram-mode
opens one.  After init, once Elpaca has loaded the autoloads."
    (setq auto-mode-alist
          (delete '("\\.t\\'" . neocaml-cram-mode) auto-mode-alist)))
  :hook ((elpaca-after-init . eaalm-neocaml-leave-t-files)
         (neocaml-base-mode . eaalm-indent-defuns-on-close)
         (neocaml-base-mode . neocaml-repl-minor-mode)
         (neocaml-base-mode . neocaml-dune-interaction-mode))
  :config
  (setq treesit-language-source-alist
        (append neocaml-grammar-recipes treesit-language-source-alist))
  (neocaml-install-grammars))

(use-package neocaml-dune
  :ensure nil
  :defer t
  :config (neocaml-dune-install-grammar))

(use-package neocaml-opam
  :ensure nil
  :defer t
  :config (neocaml-opam-install-grammar))

(use-package neocaml-ocamllex
  :ensure nil
  :defer t
  :config (neocaml-ocamllex-install-grammar))

(use-package neocaml-menhir
  :ensure nil
  :defer t
  :config (neocaml-menhir-install-grammar))

(use-package neocaml-odoc
  :ensure nil
  :defer t
  :config (neocaml-odoc-install-grammar))

;; Scala: 2 spaces, as scalafmt, with braces or without.
(use-package scala-ts-mode
  :ensure t
  :defer t
  :preface
  (defun eaalm-scala-new-line-p (_node _parent bol)
    "Return t if the line at BOL is empty, as the one RET just made.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion (goto-char bol) (eolp)))
  (defun eaalm-scala-ts-style ()
    "Indent Scala as scalafmt does, in this buffer."
    ;; The parser fills a block still open with an error or a missing
    ;; brace, so a new line in it got column 0; the mode's own rule for
    ;; an empty line knows better.
    (eaalm-treesit-prepend-indent-rules
     'scala '((eaalm-scala-new-line-p scala-ts--indent-no-node-anchor
                                      scala-ts--indent-no-node-offset)))
    (eaalm-indent-defuns-on-close)
    ;; The mode advises C-M-a for every tree-sitter buffer, where it
    ;; fails: in Python, TypeScript, Elixir.
    (advice-remove 'treesit-beginning-of-defun
                   #'scala-ts--move-out-of-indented-block))
  :hook (scala-ts-mode . eaalm-scala-ts-style)
  :config
  (add-to-list 'treesit-language-source-alist
               '(scala "https://github.com/tree-sitter/tree-sitter-scala"
                       :revision "v0.26.14"))
  (treesit-ensure-installed 'scala))

;; Elm: 4 spaces, as elm-format; there is no tree-sitter mode for it.  Of
;; the mode's two ways to indent, the simple one: it is at most a level
;; off, where the other lines up with what is above.  TAB and S-TAB move
;; the line a level (the package binds TAB in a graphical frame only).
;; Its own C-c C-d, documentation from the package site, no longer finds
;; any; unbound, C-c C-d d asks the server.
(use-package elm-mode
  :ensure t
  :defer t
  :hook (elm-mode . elm-indent-simple-mode)
  :init
  (remove-hook 'elm-mode-hook #'elm-indent-mode)
  :config
  (keymap-set elm-indent-simple-mode-map "TAB" #'elm-indent-simple-indent-forward)
  (keymap-unset elm-mode-map "C-c C-d" t))

;; Universal Ctags knows Elm, so M-. does without a server.
(use-package etags-regen
  :ensure nil
  :defer t
  :config
  (when (string-prefix-p "ctags" etags-regen-program)
    (add-to-list 'etags-regen-file-extensions "elm")))

;; Gleam: 2 spaces, as gleam format; bracket depth for a line in a block
;; still being typed.  The package's grammar is whatever is newest: this
;; one is pinned.
(use-package gleam-ts-mode
  :ensure t
  :defer t
  :preface
  (defun eaalm-gleam-ts-style ()
    "Indent Gleam as gleam format does, in this buffer."
    (eaalm-treesit-brace-level-fallback 'gleam 'gleam-ts-indent-offset)
    (eaalm-indent-defuns-on-close))
  :hook (gleam-ts-mode . eaalm-gleam-ts-style)
  :config
  (add-to-list 'treesit-language-source-alist
               '(gleam "https://github.com/gleam-lang/tree-sitter-gleam"
                       :commit "cefbd6863983b4df3214b7934bde5e9ca63d5b7f")))

;; A string is a server Eglot, or the mode, knows how to run.
(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (dolist (entry '((haskell-mode "haskell-language-server-wrapper" "static-ls")
                   (neocaml-base-mode "ocamllsp")
                   (scala-ts-mode ("metals"))
                   (elm-mode "elm-language-server")
                   (gleam-ts-mode ("gleam" "lsp"))))
    (add-to-list 'eglot-autostart-servers entry)))

(use-package dape
  :ensure nil
  :defer t
  :config
  (add-to-list 'eaalm-dape-adapters '((haskell-mode) hdb))
  (add-to-list 'eaalm-dape-adapters '((neocaml-mode) ocamlearlybird)))

(provide 'init-functional)
;;; init-functional.el ends here
