;;; eaalm-test-init-nix.el --- Nix while it is being typed  -*- lexical-binding: t; -*-

;;; Commentary:

;; nix-ts-mode's rules need a whole expression, and a let without its in
;; is none yet: the parse is an error, and the rules would put the next
;; line anywhere.  There the line above decides.

;;; Code:

(require 'eaalm-helper)

(defvar nix-ts-mode-indent-offset 2)
(eaalm-test-define 'init-nix 'nix-ts-mode)

(declare-function eaalm-nix-unfinished-column "init-nix" (node parent bol))

(ert-deftest init-nix-the-line-above-decides-while-unfinished ()
  "In after what opens an expression, out for in and else, and a
closing bracket back at its opener's line."
  (pcase-dolist (`(,text ,column)
                 '(("let\n" 2)
                   ("let\n  a = 1;\n" 2)
                   ("let\n  a = {\n" 4)
                   ("let\n  a = 1;\nin" 0)
                   ("if x then\n  1\nelse" 0)
                   ("{\n  b = [\n    1\n]" 2)))
    (with-temp-buffer
      (insert text)
      (ert-info ((format "%S" text))
        (should (= column (eaalm-nix-unfinished-column
                           nil nil (line-beginning-position))))))))

;;; eaalm-test-init-nix.el ends here
