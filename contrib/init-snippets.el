;;; init-snippets.el --- Templates for text you type often -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Tempel: type a short name, press a key, and it becomes a piece of text
;; with fields to fill in.
;;
;;   M-+         complete the name before point, and expand it
;;   M-*         pick a template from a list
;;   M-} / M-{   the next / previous field; past the last one it is done
;;
;; They are on keys of their own on purpose: TAB keeps indenting (and
;; completing with a language server), and M-/ stays hippie-expand.
;;
;; Four templates are here, for every mode: today, now, todo and fixme.
;; Yours go in ~/.emacs.d/templates (`tempel-path'), by major mode, and
;; work as soon as the file is saved:
;;
;;   python-base-mode
;;   (main "if __name__ == \"__main__\":" n> q)
;;
;;   rust-ts-mode
;;   (test "#[test]" n "fn " (p "name") "() {" n> r> n "}" >)
;;
;; p is a field, r the region or a field, q the last field, n a new line,
;; and > indents.  A list is Lisp that runs when the template does, so take
;; templates from others as you would take code.
;;
;; Nothing to install.

;;; Code:

(use-package tempel
  :ensure t
  :defer t
  :preface
  (defvar eaalm-templates
    '((today (format-time-string "%Y-%m-%d") :ann "The date")
      (now (format-time-string "%Y-%m-%d %H:%M") :ann "The date and time")
      (todo "TODO: " p
            :pre (when comment-start (comment-dwim nil)) :ann "In a comment")
      (fixme "FIXME: " p
             :pre (when comment-start (comment-dwim nil)) :ann "In a comment"))
    "Templates for every mode, as `tempel-insert' takes them.")
  :bind (("M-+" . tempel-complete)
         ("M-*" . tempel-insert))
  :config
  ;; Last, so that yours win.
  (add-to-list 'tempel-template-sources 'eaalm-templates t))

(provide 'init-snippets)
;;; init-snippets.el ends here
