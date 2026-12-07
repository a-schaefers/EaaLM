;;; init-editing.el --- Many cursors, jumping and the undo tree -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Three ways to spend fewer keys on a change:
;;
;;   C-> / C-<   one more cursor, at the next / previous place with the
;;               same text as the region (multiple-cursors); without a
;;               region, on the next / previous line
;;   C-c C->     a cursor at every place with the region's text
;;   M-j         jump: type a character or more of what you look at, then
;;               the letter shown on it (avy)
;;   C-x u       the history of this buffer as a tree (vundo): walk it with
;;               f and b, n and p between branches, RET to stay there, q to
;;               go back
;;
;; M-x mc/edit-lines puts a cursor on each line of the region.  C-g ends
;; them all.  The first time a command that multiple-cursors does not know
;; runs with several of them, it asks whether to run it at each; the answer
;; is kept in ~/.emacs.d/.mc-lists.el.  With Evil, use them in insert state.
;;
;; M-j was `default-indent-new-line', which C-M-j still is, and C-x u was
;; `undo', which C-/ and C-_ still are.
;;
;; Org keeps C-c C-> for itself, to demote a subtree.
;;
;; A terminal sends C-> and C-< only if it has xterm's modifyOtherKeys or is
;; set up to.  The commands are `mc/mark-next-like-this',
;; `mc/mark-previous-like-this' and `mc/mark-all-like-this'.
;;
;; Nothing to install, nothing personal.

;;; Code:

(use-package multiple-cursors
  :ensure t
  :defer t
  :bind (("C->"     . mc/mark-next-like-this)
         ("C-<"     . mc/mark-previous-like-this)
         ("C-c C->" . mc/mark-all-like-this)))

(use-package avy
  :ensure t
  :defer t
  :bind ("M-j" . avy-goto-char-timer))

;; Its tree is drawn in ASCII, so it works with any font and terminal.
(use-package vundo
  :ensure t
  :defer t
  :bind ("C-x u" . vundo))

(provide 'init-editing)
;;; init-editing.el ends here
