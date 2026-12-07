;;; init-actions.el --- What can be done with the thing at point -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Embark: a menu of commands for whatever point is on, or for the
;; candidate you are looking at in the minibuffer: a file, a buffer, a
;; link, a symbol, the region...
;;
;;   C-.         act on it: the next key is the command, and C-h instead
;;               shows them all, to pick one by name
;;   C-;         do the usual thing with it at once: visit the file, open
;;               the link, go to the definition
;;   C-h B       the keys that work here, searchable
;;
;; In the minibuffer, C-. E turns the candidates into a buffer that stays:
;; files into Dired, lines into Occur, a search into Grep.
;;
;; That is also how to edit search results in place, all of it built in:
;; search the project (C-c p s g) or this buffer (C-s), C-. E, then e to
;; edit the list and C-c C-c when done.  The files change as you type, and
;; C-x s saves them.  It is e in the list that M-? gives, too.
;;
;; A terminal sends C-. and C-; only if it has xterm's modifyOtherKeys or is
;; set up to; if yours does not, bind `embark-act' to another key.
;;
;; Needs ripgrep for the project search.  Nothing personal.

;;; Code:

(use-package embark
  :ensure t
  :defer t
  :bind (("C-."   . embark-act)
         ("C-;"   . embark-dwim)
         ("C-h B" . embark-bindings)))

;; Embark loads it by itself when consult is there: the actions on, and
;; the export of, what consult finds.
(use-package embark-consult
  :ensure t
  :defer t)

;; Evil's normal state has `evil-repeat-pop' on C-. (after a ., repeat the
;; change before that one instead).
(use-package evil
  :ensure nil
  :when (boot-loaded-p 'init-evil)
  :defer t
  :config
  (keymap-unset evil-normal-state-map "C-." t))

(provide 'init-actions)
;;; init-actions.el ends here
