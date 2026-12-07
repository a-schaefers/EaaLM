;;; init-mail-notmuch.el --- Mail with notmuch -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Your mail as files on your own disk, found by searching: mbsync fetches
;; it, notmuch indexes and tags it, and Emacs reads it.
;;
;;   C-c m  notmuch's start page; there, j and a letter opens a saved
;;          search, s searches, G fetches mail, ? lists the keys
;;   C-x m  write a mail
;;
;; Needs notmuch, mbsync (the package is often called isync) and, to send
;; with it, msmtp; Emacs can send by itself.  The accounts are in the files
;; of those programs (~/.mbsyncrc, ~/.notmuch-config, ~/.msmtprc).  In
;; ~/.personal.el go your address, where sent mail and drafts are kept
;; (`notmuch-fcc-dirs', `notmuch-draft-folder') and how mail is sent
;; (`send-mail-function').
;;
;; Remote images stay off, so a sender does not learn that you read it
;; (`notmuch-show-text/html-blocked-images', as notmuch has it).

;;; Code:

;; notmuch's Lisp has to match the program, which is why its author warns
;; against MELPA's copy, built from the newest commit.  The system's package
;; often brings the Lisp as well: that one fits, so it is used when Emacs
;; finds it.  Otherwise it comes from the branch of the last release.
(use-package notmuch
  :ensure `,(unless (locate-library "notmuch")
              '(:host github :repo "notmuch/notmuch" :branch "release"
                :files ("emacs/*.el" "emacs/*.svg"
                        (:exclude "emacs/rstdoc.el" "emacs/make-deps.el"))))
  :bind ("C-c m" . notmuch)
  :custom
  (notmuch-search-oldest-first nil)     ; the newest mail on top
  :init
  ;; The system's copy is not a package, so nothing has loaded these yet.
  (require 'notmuch-autoloads nil t)
  ;; C-x m, mailto: links and friends, unless you chose another program
  ;; or notmuch is not installed.
  (when (and (eq mail-user-agent 'message-user-agent)
             (get 'notmuch-user-agent 'composefunc)
             (executable-find "notmuch"))
    (setq mail-user-agent 'notmuch-user-agent)))

(use-package message
  :ensure nil
  :defer t
  :custom
  (message-kill-buffer-on-exit t))      ; a sent mail's buffer is done

(provide 'init-mail-notmuch)
;;; init-mail-notmuch.el ends here
