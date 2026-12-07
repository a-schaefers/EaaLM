;;; init-spelling.el --- Spell checking as you type -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Jinx underlines the misspelled words you can see: in text, and in the
;; comments and strings of code.
;;
;;   M-$           correct the nearest one: a digit picks a suggestion, and
;;                 the lines with @ add the word to your dictionary
;;   C-u M-$       correct all of them, one after the other
;;   C-M-$         other languages for this buffer (a terminal may not send
;;                 this key: M-x jinx-languages)
;;   M-n / M-p     on a misspelled word, the next / previous one
;;
;; Needs Enchant with its development files, which asks Hunspell or another
;; checker; a dictionary for that; pkg-config and a C compiler.  It is all
;; found when "pkg-config --exists enchant-2" succeeds, and C-M-$ lists the
;; dictionaries.  Jinx compiles a module against Enchant, once, when it
;; first checks a buffer.
;;
;; Without Enchant this module does nothing: no checking, no question, and
;; M-$ is Emacs's own `ispell-word'.
;;
;; Personal, in ~/.personal.el: `jinx-languages', for another language than
;; your locale's, or several at once ("en_US de_DE").

;;; Code:

(use-package jinx
  :ensure t
  :defer t
  :preface
  (defun eaalm-jinx-possible-p ()
    "Return t if Jinx's module is compiled, or can be."
    (or (stringp (locate-library (concat "jinx-mod" module-file-suffix) t))
        (and (executable-find "pkg-config")
             (seq-some #'executable-find '("gcc" "clang" "cc"))
             (eql 0 (call-process "pkg-config" nil nil nil
                                  "--exists" "enchant-2")))))
  ;; Left to itself Jinx tries to compile in every buffer, and shows each
  ;; failure in a window.
  (defun eaalm-spelling-start ()
    "Turn on Jinx everywhere, with its keys, if it can work here."
    (when (eaalm-jinx-possible-p)
      (keymap-global-set "M-$" #'jinx-correct)
      (keymap-global-set "C-M-$" #'jinx-languages)
      (global-jinx-mode 1)))
  :hook (elpaca-after-init . eaalm-spelling-start))

(provide 'init-spelling)
;;; init-spelling.el ends here
