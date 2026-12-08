;;; init-mobile.el --- Kotlin, Swift, Dart and Flutter -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.\(?:kts?\|swift\|dart\)\'

;;; Commentary:
;;
;; The languages of phone apps, which do well elsewhere too.
;;
;;   Kotlin  kotlin-ts-mode, indented as ktlint; .kts (Gradle) too
;;   Swift   swift-mode, 4 spaces, as Xcode
;;   Dart    dart-ts-mode, indented as dart format; Flutter runs in Emacs
;;
;; The code keys (C-c l, M-., F5, F7) are the core's.  The modes' own:
;;
;;   C-M-x      Dart: run the Flutter app; when it runs, hot reload what
;;              is saved
;;   C-c C-t t  Flutter, Kotlin: run the test at point
;;   C-c C-t n  Flutter: this file's tests; Kotlin: this class's
;;   C-c C-t a  Flutter: all tests
;;   C-c C-z    Swift: the REPL; C-c C-r sends the region, C-c C-f the buffer
;;
;; Nothing has to be installed to edit: the grammars of Kotlin and Dart
;; build themselves (git and a C compiler).  Used when on PATH: flutter,
;; dart, swift and gradle, and the language servers kotlin-lsp (or the
;; older kotlin-language-server), sourcekit-lsp (part of Swift) and
;; dart's own.  F7 debugs Dart and Flutter with their own adapters, and a
;; Swift package in lldb.  Nothing here is personal.

;;; Code:

;; Kotlin: 4 spaces, as ktlint; a value under its =, a getter under its
;; property.  Bracket depth for a line in a block still being typed.
(use-package kotlin-ts-mode
  :ensure t
  :defer t
  :mode "\\.kts?\\'"
  :preface
  (defun eaalm-kotlin-after-equals-p (_node _parent bol)
    "Return t if the line before BOL ends with =, its value to come.
A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (skip-chars-backward " \t\n")
      (eq (char-before) ?=)))
  (defun eaalm-kotlin-ts-style ()
    "Indent Kotlin as ktlint does, in this buffer."
    (eaalm-treesit-brace-level-fallback 'kotlin 'kotlin-ts-mode-indent-offset)
    (eaalm-treesit-prepend-indent-rules
     'kotlin
     '(((parent-is "source_file\\|import") column-0 0)
       (eaalm-kotlin-after-equals-p prev-line kotlin-ts-mode-indent-offset)
       ((node-is "getter\\|setter") prev-sibling kotlin-ts-mode-indent-offset)
       ((node-is "navigation_suffix")
        parent-bol kotlin-ts-mode-indent-offset))))
  :hook (kotlin-ts-mode . eaalm-kotlin-ts-style)
  :bind (:map kotlin-ts-mode-map
         ("C-c C-t t" . kotlin-ts-mode-run-current-test-function)
         ("C-c C-t n" . kotlin-ts-mode-run-current-test-class))
  :config
  (add-to-list 'treesit-language-source-alist
               '(kotlin "https://github.com/fwcd/tree-sitter-kotlin"
                        :commit "d6af96d2e23ef0a8ff5ab512864378cf08fba311"))
  (treesit-ensure-installed 'kotlin))

;; Swift: not swift-ts-mode, which stands still while its grammar moves
;; on.  swift-mode is kept up, and has a REPL, builds and a debugger.
(use-package swift-mode
  :ensure t
  :defer t)

;; Dart: 2 spaces, as dart format; the calls of a chain 4 in.  Bracket
;; depth for a line in a block still being typed.  The package warns when
;; it loads without its grammar, so the grammar comes first.
(use-package dart-ts-mode
  :ensure (:host github :repo "50ways2sayhard/dart-ts-mode")
  :defer t
  :mode ("\\.dart\\'" . eaalm-dart-mode)
  :preface
  (defvar dart-ts-mode-indent-offset)
  (defun eaalm-dart-mode ()
    "Turn on `dart-ts-mode', its grammar installed first if need be."
    (interactive)
    (treesit-ensure-installed 'dart)
    (dart-ts-mode))
  (defun eaalm-dart-chain-line-p (_node _parent bol)
    "Return t if BOL starts a call that continues a chain, as .map(...).
Not a dot shorthand (.center), which follows a bracket, a comma, a colon
or a =.  A MATCHER for `treesit-simple-indent-rules'."
    (save-excursion
      (goto-char bol)
      (and (looking-at-p "\\??\\.[[:alpha:]_]")
           (progn (skip-chars-backward " \t\n")
                  (not (memq (char-before) '(?\( ?\[ ?{ ?, ?: ?=)))))))
  (defun eaalm-dart-chain-column (_node _parent bol)
    "Return the column of the chain's line at BOL.
It is two levels in from the line the chain starts on.  An OFFSET for
`treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (let ((depth (car (syntax-ppss bol))))
        (goto-char bol)
        (while (and (zerop (forward-line -1))
                    (progn (back-to-indentation)
                           (or (looking-at-p "\\??\\.\\|\\s)\\|$")
                               (> (car (syntax-ppss)) depth)))))
        (+ (current-indentation) (* 2 dart-ts-mode-indent-offset)))))
  (defun eaalm-dart-ts-style ()
    "Indent Dart as dart format does, in this buffer."
    (eaalm-treesit-brace-level-fallback 'dart 'dart-ts-mode-indent-offset)
    (eaalm-treesit-prepend-indent-rules
     'dart
     '((eaalm-dart-chain-line-p column-0 eaalm-dart-chain-column)
       ((parent-is "conditional_expression") parent-bol 4)
       ((parent-is "switch_statement_\\(?:case\\|default\\)")
        parent-bol dart-ts-mode-indent-offset))))
  (defun eaalm-dart-complete-after-dot-only ()
    "Let only a . bring up completion by itself, in a Dart buffer.
Dart's server also asks for it after {, ( and =, where RET would take a
word from the list instead of starting a line."
    (when-let* (((derived-mode-p 'dart-ts-mode))
                (completion (eglot-server-capable :completionProvider)))
      (plist-put completion :triggerCharacters ["."])))
  :hook ((dart-ts-mode . eaalm-dart-ts-style)
         (eglot-managed-mode . eaalm-dart-complete-after-dot-only))
  :init
  (add-to-list 'treesit-language-source-alist
               '(dart "https://github.com/UserNobody14/tree-sitter-dart"
                      :commit "0038280b774b65c1b89ba7fec50624d8baed9fe1")))

(use-package flutter
  :ensure t
  :defer t
  :hook (dart-ts-mode . flutter-test-mode)
  :bind (:map dart-ts-mode-map
         :package dart-ts-mode
         ("C-M-x" . flutter-run-or-hot-reload)))

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers
               '((kotlin-ts-mode) ("kotlin-lsp" "--stdio")
                 ("kotlin-language-server")))
  (add-to-list 'eglot-autostart-servers '((swift-mode) ("sourcekit-lsp")))
  (add-to-list 'eglot-autostart-servers '((dart-ts-mode) "dart")))

;; F7: Flutter's adapter for a Flutter app, Dart's own for any other
;; program.  No adapter of Kotlin's is maintained.
(use-package dape
  :ensure nil
  :defer t
  :preface
  (defvar eaalm-dape-adapters)
  (defvar eaalm-debug-plain-debuggers)
  (defun eaalm-dape-flutter-ensure (config)
    "Signal an error unless CONFIG's flutter can run this project.
It must be a Flutter app: one whose pubspec.yaml asks for Flutter's SDK."
    (dape-ensure-command config)
    (let ((pubspec (expand-file-name "pubspec.yaml" (dape-command-cwd))))
      (unless (and (file-readable-p pubspec)
                   (with-temp-buffer
                     (insert-file-contents pubspec)
                     (re-search-forward "^ +sdk: *flutter" nil t)))
        (user-error "Not a Flutter app"))))
  :config
  (let ((config (copy-sequence (alist-get 'flutter dape-configs))))
    (setq config (plist-put config 'modes '(dart-mode dart-ts-mode))
          config (plist-put config 'ensure #'eaalm-dape-flutter-ensure))
    (setf (alist-get 'flutter dape-configs) config))
  (setf (alist-get 'dart dape-configs)
        '( modes (dart-mode dart-ts-mode)
           ensure dape-ensure-command
           command "dart"
           command-args ("debug_adapter")
           command-cwd dape-command-cwd
           :type "dart"
           :request "launch"
           :cwd dape-command-cwd
           :program dape-buffer-default))
  (add-to-list 'eaalm-dape-adapters '((dart-ts-mode) flutter dart))
  (add-to-list 'eaalm-debug-plain-debuggers
               '((swift-mode) swift-mode:debug-swift-module
                 "swift-mode's debugger")))

(provide 'init-mobile)
;;; init-mobile.el ends here
