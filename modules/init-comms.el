;;; init-comms.el --- mail and IRC: Wanderlust, rcirc -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; M-x wl for mail, M-x irc for IRC.  Accounts and names live outside
;; the repository: ~/.wl for mail, ~/.personal.el for IRC.
;;
;; Your mail is kept on your disk, in one store: a program fetches it
;; (mbsync for IMAP, mpop for POP), notmuch indexes it, and any mail
;; program here reads it, Wanderlust, notmuch or Gnus.  A sandboxed agent
;; reads it too, but cannot change it (contrib init-sandbox).
;;
;;   M-x mail-fetch        fetch now
;;   M-x mail-fetch-mode   fetch every five minutes, quietly
;;
;; Which mail program is a setup question (M-x eaalm-setup, Mail).

;;; Code:

;; The store and its fetch.  Where the store is, and whether to fetch from
;; the start, go in ~/.personal.el; the account, in the fetching program's
;; own file (~/.mbsyncrc, ~/.mpoprc).
(use-package mail-fetch
  :load-path "lib"
  :ensure nil
  :commands (mail-fetch mail-fetch-mode)
  :preface
  (defvar eaalm-mail-store nil
    "Directory of your mail on disk, or nil when it is not kept there.
A Maildir folder in each subdirectory (INBOX, Drafts, Sent, Trash), as
mbsync or mpop fill it, with notmuch's index inside.  Set it in
~/.personal.el; the mail programs take their folders from it.")
  (defvar eaalm-mail-fetch-flag nil
    "Non-nil means fetch mail from the start, with `mail-fetch-mode'.
Set it in ~/.personal.el, once the fetch works by hand (\\[mail-fetch]).")
  :init
  (when eaalm-mail-fetch-flag
    (mail-fetch-mode 1)))

;; The mail program, a setup question.  Wanderlust is here; notmuch and
;; Gnus are contrib modules, which the answer turns on, as the keys
;; question turns on init-evil.  Contrib modules load after this one.
(use-package eaalm-setup
  :ensure nil
  :load-path "lib"
  :preface
  (defvar eaalm-mail-program nil
    "The mail program: `wanderlust', `notmuch' or `gnus'.
nil means not chosen yet, which is Wanderlust; \\[eaalm-setup] asks.  A
value set in ~/.personal.el is never asked about.")
  (defconst eaalm-mail-program-modules
    '((notmuch . init-mail-notmuch)
      (gnus . init-mail-gnus))
    "The contrib module each mail program needs: (PROGRAM . MODULE).")
  (defun eaalm-mail-program-restart ()
    "Return what a restart will do for the mail program just chosen, or nil."
    (when-let* ((module (alist-get eaalm-mail-program
                                   eaalm-mail-program-modules)))
      (unless (boot-loaded-p module)
        (format "%s comes on when Emacs starts."
                (if (eq eaalm-mail-program 'gnus) "Gnus" "notmuch")))))
  :config
  ;; A personal file that turns on one of the modules has answered already.
  (unless eaalm-mail-program
    (when-let* ((chosen (seq-find (lambda (entry)
                                    (memq (cdr entry) boot-enabled-modules))
                                  eaalm-mail-program-modules)))
      (setq eaalm-mail-program (car chosen))))
  (eaalm-setup-define
   'eaalm-mail-program
   :title "mail"
   :question "Which mail program do you want?"
   :options '((wanderlust "Wanderlust"
                          "Folders and threads, as in most mail programs.")
              (notmuch "notmuch"
                       "Search and tags instead of folders; needs notmuch.")
              (gnus "Gnus"
                    "Part of Emacs; reads mail and newsgroups alike."))
   :restart #'eaalm-mail-program-restart)
  (when-let* ((module (alist-get eaalm-mail-program
                                 eaalm-mail-program-modules)))
    (add-to-list 'boot-enabled-modules module t)))

;; Wanderlust.  The account (servers, user, From, folders) goes in ~/.wl,
;; Wanderlust's own init file, which it loads at M-x wl; this sets only
;; how it behaves.  Passwords come from ~/.authinfo:
;;   machine IMAP-HOST login USERNAME port 993 password PASSWORD
;;   machine SMTP-HOST login USERNAME port 587 password PASSWORD
(use-package wl
  :ensure wanderlust
  :defer t
  :init
  (setq elmo-passwd-storage-type 'auth-source
        wl-fcc-force-as-read t
        wl-stay-folder-window nil
        wl-auto-select-first t
        ;; prefer the plain-text part of a message
        mime-view-type-subtype-score-alist '(((text . plain) . 4)
                                             ((text . html) . 0))
        ;; fetch and prefetch whole messages without asking
        elmo-message-fetch-confirm nil
        elmo-message-fetch-threshold nil
        wl-prefetch-confirm nil
        wl-prefetch-threshold nil)
  ;; With your mail on disk, its folders, unless ~/.personal.el or ~/.wl
  ;; name others (~/.wl loads later, at M-x wl, and wins).
  (when-let* ((store (bound-and-true-p eaalm-mail-store)))
    (pcase-dolist (`(,variable . ,folder) '((wl-default-folder . "INBOX")
                                            (wl-draft-folder . "Drafts")
                                            (wl-fcc . "Sent")
                                            (wl-trash-folder . "Trash")))
      (unless (boundp variable)
        (set variable (eaalm-wl-store-folder store folder)))))
  :preface
  (defun eaalm-wl-store-folder (store folder)
    "Return Wanderlust's name for FOLDER, a Maildir folder in STORE."
    (concat "." (file-name-as-directory (abbreviate-file-name
                                         (expand-file-name store)))
            folder)))

;; rcirc.  The servers, nick and names go in ~/.personal.el (rcirc has no
;; init file of its own); without them it joins Libera's #emacs and #rcirc
;; over TLS as your login name.  NickServ identifies you when ~/.authinfo
;; has the account:
;;   machine irc.libera.chat login NICK port 6697 password PASSWORD
(use-package rcirc
  :ensure nil
  :defer t
  :config
  (defun eaalm-rcirc-libera-authinfo ()
    "Return an `rcirc-authinfo' entry for Libera from auth-source, or nil.
Nil when ~/.authinfo has no password: a nil one would be sent to
NickServ as \"nil\"."
    (when-let* ((entry (car (auth-source-search :host "irc.libera.chat"
                                                :require '(:user :secret)
                                                :max 1)))
                (secret (plist-get entry :secret)))
      (list "libera\\.chat" 'nickserv (plist-get entry :user)
            (if (functionp secret) (funcall secret) secret))))

  (when-let* ((libera (eaalm-rcirc-libera-authinfo)))
    (add-to-list 'rcirc-authinfo libera)))

(provide 'init-comms)
;;; init-comms.el ends here
