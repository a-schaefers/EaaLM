;;; init-org.el --- Org: agenda, capture, todo states, code blocks -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Your tasks and your day in plain Org files, and code blocks that run.
;; It is all built into Emacs; how Org looks is init-look's business.
;;
;;   C-c c     capture a task or a note, from anywhere, into inbox.org
;;   C-c a     the agenda: a this week, t every task, q back to your windows
;;   C-c L     store a link to where you are; C-c C-l in Org inserts it
;;
;; In an Org file, Org's own keys:
;;
;;   C-c C-t   the state of a task, by its letter
;;   C-c C-s   schedule it; C-c C-d gives it a deadline
;;   C-c C-w   move it (refile) under a heading of any agenda file
;;   C-c C-c   on a code block: run it; C-c ' edits it in its own mode
;;
;; A block asks before it runs, unless its file is in `trusted-content'.
;; One in another language needs that language's program on PATH.
;;
;; Personal, in ~/.personal.el: `org-directory' (~/org by default) and, if
;; you want other ones, `org-agenda-files', `org-capture-templates',
;; `org-babel-load-languages' and `org-confirm-babel-evaluate'.

;;; Code:

(use-package org
  :ensure nil
  :defer t
  :bind ("C-c L" . org-store-link)
  :preface
  (defun eaalm-org-babel-ask-p (_language _body)
    "Return t if Org has to ask before it runs a code block.
That is everywhere but in `trusted-content'."
    (not (trusted-content-p)))
  :init
  ;; `defvar' leaves alone what ~/.personal.el set, a t (always ask) too.
  (defvar org-confirm-babel-evaluate #'eaalm-org-babel-ask-p)
  :custom
  ;; The letters make C-c C-t a menu; after the | a task is over.
  (org-todo-keywords '((sequence "TODO(t)" "NEXT(n)" "WAIT(w)" "|"
                                 "DONE(d)" "CANCELLED(c)")))
  (org-log-done 'time)
  (org-log-into-drawer t)
  ;; No question about a directory that has no files yet.
  (org-agenda-skip-unavailable-files t)
  ;; Refile anywhere in the agenda files, picked as file/heading/heading.
  (org-refile-targets '((org-agenda-files :maxlevel . 3)))
  (org-refile-use-outline-path 'file)
  (org-outline-path-complete-in-steps nil)
  :config
  (unless org-agenda-files
    (setq org-agenda-files (list org-directory)))
  ;; Loaded with the first Org file, not at startup.
  (org-babel-do-load-languages
   'org-babel-load-languages
   ;; Yours last, so a language you turned off, (python . nil), stays off.
   (append '((shell . t) (python . t) (js . t) (C . t) (lua . t)
             (ruby . t) (perl . t) (awk . t) (sqlite . t) (lisp . t))
           org-babel-load-languages)))

(use-package org-agenda
  :ensure nil
  :bind ("C-c a" . org-agenda)
  :custom
  (org-agenda-restore-windows-after-quit t))

(use-package org-capture
  :ensure nil
  :bind ("C-c c" . org-capture)
  :config
  ;; In `org-directory'.  %U is now, %a a link to where you were.
  (unless org-capture-templates
    (setq org-capture-templates
          '(("t" "Task" entry (file "inbox.org") "* TODO %?\n%U\n%a")
            ("n" "Note" entry (file "inbox.org") "* %?\n%U\n%a")))))

(provide 'init-org)
;;; init-org.el ends here
