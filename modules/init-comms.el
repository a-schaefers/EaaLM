;;; init-comms.el --- mail and IRC: what every mail program shares, rcirc -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; C-c m for mail, M-x irc for IRC.  Accounts and names live outside the
;; repository: the mail program's own file for mail, ~/.personal.el for
;; IRC.
;;
;; Your mail is kept on your disk, in one store: a program fetches it
;; (mbsync for IMAP, mpop for POP), notmuch indexes it, and any mail
;; program here reads it, Wanderlust, notmuch or Gnus.  Each of them is a
;; contrib module, which the setup question below turns on.  The answer
;; None turns on no module, so nothing is installed for mail.  A sandboxed
;; agent reads the store too, but cannot change it (contrib init-sandbox).
;;
;;   C-c m                 your mail, in the mail program you chose
;;   M-x mail-fetch        fetch now
;;   M-x mail-fetch-mode   fetch every five minutes, quietly
;;
;; After each fetch the tab bar shows how many messages in your inbox are
;; unread.  Which mail program is a setup question (M-x eaalm-setup, Mail).
;; Whichever it is, mail is written the same way: lines wrap at 72,
;; ~/.signature goes at the end, and you are asked before a mail goes out
;; with no subject, or saying it has an attachment that it does not have.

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
  (defvar eaalm-mail-notify-flag nil
    "Non-nil means a desktop notice when a fetch brings unread mail.
Set it in ~/.personal.el.")
  (defvar eaalm-mail-unread-string ""
    "What the tab bar says of your unread mail, or the empty string.")
  (put 'eaalm-mail-unread-string 'risky-local-variable t)
  (defun eaalm-mail-unread-count ()
    "Return how many messages in the inbox are unread, or nil.
notmuch counts them, whichever program read the others: the store
keeps what was read in the files' names."
    (when (executable-find "notmuch")
      (with-temp-buffer
        (when (zerop (call-process "notmuch" nil t nil "count"
                                   "folder:INBOX and tag:unread"))
          (string-to-number (buffer-string))))))
  (defun eaalm-mail-unread-update ()
    "Show the unread mail in the tab bar, and say so if more came in."
    (when-let* ((count (eaalm-mail-unread-count)))
      (let ((before (get 'eaalm-mail-unread-string 'count)))
        (put 'eaalm-mail-unread-string 'count count)
        (setq eaalm-mail-unread-string
              (if (zerop count)
                  ""
                (propertize (format " Mail %d " count)
                            'help-echo "Unread mail: mouse-1 opens it"
                            'mouse-face 'mode-line-highlight
                            'local-map (make-mode-line-mouse-map
                                        'mouse-1 #'menu-bar-read-mail))))
        (unless (memq 'eaalm-mail-unread-string global-mode-string)
          (setq global-mode-string
                (append global-mode-string '(eaalm-mail-unread-string))))
        (force-mode-line-update t)
        (when (and eaalm-mail-notify-flag (> count (or before 0)))
          (eaalm-mail-notify (format "%d unread" count))))))
  (defun eaalm-mail-notify (text)
    "Show TEXT in a desktop notice titled Mail: D-Bus, or macOS's own."
    (ignore-errors
      (if (eq system-type 'darwin)
          (call-process "osascript" nil 0 nil "-e"
                        (format "display notification \"%s\" with title \"Mail\""
                                text))
        (require 'notifications)
        (notifications-notify :title "Mail" :body text))))
  (defun eaalm-mail-download-directory ()
    "Return the directory attachments are saved in: Downloads, or nil."
    (let ((directory (or (and (require 'xdg nil t) (xdg-user-dir "DOWNLOAD"))
                         "~/Downloads")))
      (and (file-directory-p directory)
           (file-name-as-directory directory))))
  :init
  (add-hook 'mail-fetch-done-hook #'eaalm-mail-unread-update)
  (when eaalm-mail-fetch-flag
    (mail-fetch-mode 1)))

;; One key for your mail, whichever program reads it: each one sets
;; `read-mail-command' to itself when it is the one you chose.
(keymap-global-set "C-c m" #'menu-bar-read-mail)

;; What every mail program here that writes with message-mode (notmuch,
;; Gnus) does, and Wanderlust as well (init-mail-wanderlust).
(use-package message
  :ensure nil
  :defer t
  :hook (message-send . eaalm-mail-check-before-send)
  :preface
  (defvar eaalm-mail-attachment-regexp
    "\\<attach\\(?:ed\\|ing\\|ments?\\)?\\>"
    "What, in your own lines of a mail, says that something is attached.")
  (defun eaalm-mail-header-end ()
    "Return where the headers of the mail being written end, or nil."
    (save-excursion
      (goto-char (point-min))
      (and (re-search-forward
            (concat "^" (regexp-quote mail-header-separator) "$") nil t)
           (match-beginning 0))))
  (defun eaalm-mail-has-attachment-p (start)
    "Return t if the mail being written has a part after START.
A part MML (<#part) or SEMI (--[[) names, other than plain text."
    (save-excursion
      (goto-char start)
      (let (found)
        (while (and (not found)
                    (re-search-forward
                     "^\\(?:<#\\(?:part\\|external\\)\\|--\\[\\[\\([^]]*\\)\\]\\)"
                     nil t))
          (unless (and (match-beginning 1)
                       (string-prefix-p "text/plain" (match-string 1)))
            (setq found t)))
        found)))
  (defun eaalm-mail-mentions-attachment-p (start)
    "Return t if your own lines after START say something is attached.
Quoted lines and the signature do not count."
    (save-excursion
      (goto-char start)
      (let ((case-fold-search t)
            (end (save-excursion
                   (if (re-search-forward "^-- $" nil t)
                       (match-beginning 0)
                     (point-max))))
            found)
        (while (and (not found)
                    (re-search-forward eaalm-mail-attachment-regexp end t))
          (unless (save-excursion (forward-line 0) (looking-at-p "[ \t]*>"))
            (setq found t)))
        found)))
  (defun eaalm-mail-theme-colors ()
    "Show HTML mail in this buffer in the theme's colors, not the sender's."
    (setq-local shr-use-colors nil))
  (defun eaalm-mail-check-before-send ()
    "Ask before sending a mail with no subject, or a forgotten attachment."
    (when-let* ((header-end (eaalm-mail-header-end)))
      (let ((subject (save-excursion
                       (goto-char (point-min))
                       (and (re-search-forward "^Subject:[ \t]*\\(.*\\)$"
                                               header-end t)
                            (string-trim (match-string 1))))))
        (when (and (member subject '(nil ""))
                   (not (y-or-n-p "Send it without a subject? ")))
          (user-error "Not sent"))
        (when (and (eaalm-mail-mentions-attachment-p header-end)
                   (not (eaalm-mail-has-attachment-p header-end))
                   (not (y-or-n-p "It says there is an attachment, \
but there is none.  Send it anyway? ")))
          (user-error "Not sent")))))
  :custom
  ;; "Fwd:", as most mail programs write it.
  (message-make-forward-subject-function #'message-forward-subject-fwd)
  :config
  ;; What you send says nothing of the programs that sent it.
  (setq message-required-mail-headers
        (remove '(optional . User-Agent) message-required-mail-headers)))

;; Attachments you save go to Downloads (notmuch, Gnus; Wanderlust in its
;; module).
(use-package mm-decode
  :ensure nil
  :defer t
  :config
  (unless mm-default-directory
    (setq mm-default-directory (eaalm-mail-download-directory))))

;; The mail program, a setup question.  Each is a contrib module, which
;; the answer turns on, as the keys question turns on init-evil; no answer
;; yet is Wanderlust.  Contrib modules load after this one.  None turns on
;; no module.  It keeps the rest of this file, which installs nothing and
;; starts nothing by itself: M-x compose-mail, outbox-review and the
;; sandbox's mail profile still need the store, the fetch and the checks
;; before sending.
(use-package eaalm-setup
  :ensure nil
  :load-path "lib"
  :preface
  (defvar eaalm-mail-program nil
    "The mail program: `wanderlust', `notmuch', `gnus' or `none'.
`none' means no mail program: nothing is installed for mail.  nil means
not chosen yet, which is Wanderlust; \\[eaalm-setup] asks.  A value set
in ~/.personal.el is never asked about.")
  (defvar eaalm-mail-program-modules
    '((notmuch . init-mail-notmuch)
      (gnus . init-mail-gnus)
      (wanderlust . init-mail-wanderlust))
    "The contrib module each mail program needs: (PROGRAM . MODULE).
A contrib module of another mail program adds itself here.")
  (defun eaalm-mail-program-module ()
    "Return the contrib module of the mail program, or nil.
No answer yet is Wanderlust's."
    (alist-get (or eaalm-mail-program 'wanderlust) eaalm-mail-program-modules))
  (defun eaalm-mail-program-restart ()
    "Return what a restart will do for the mail program just chosen, or nil."
    (if-let* ((module (eaalm-mail-program-module)))
        (unless (boot-loaded-p module)
          (format "%s comes on when Emacs starts."
                  (pcase eaalm-mail-program
                    ('gnus "Gnus")
                    ('notmuch "notmuch")
                    (_ "Wanderlust"))))
      (when (seq-some (lambda (entry) (boot-loaded-p (cdr entry)))
                      eaalm-mail-program-modules)
        "Emacs starts without a mail program.")))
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
                    "Part of Emacs; reads mail and newsgroups alike.")
              (none "None"
                    "Installs no mail program, if you read your mail elsewhere."))
   :restart #'eaalm-mail-program-restart)
  (when-let* ((module (eaalm-mail-program-module)))
    (add-to-list 'boot-enabled-modules module t)))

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
