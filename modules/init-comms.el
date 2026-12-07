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
        ;; A folder opens on its list; a message is read when you open it.
        wl-auto-select-first nil
        wl-folder-desktop-name "Mail"
        ;; The list: newest on top, the whole width, a date you can read.
        wl-summary-order 'descending
        wl-summary-width nil
        wl-summary-line-format "%T%P %E %t%22(%c %f%)  %s"
        ;; Flagged mail is marked F, as in every other mail program, on
        ;; a plain line; unread mail stays bold whether flagged or not.
        wl-summary-flag-alist '((important nil "F"))
        wl-summary-persistent-mark-priority-list
        '(killed new unread flag answered forwarded)
        ;; The message under it, with the list a third of the frame.
        wl-message-window-size '(1 . 2)
        ;; The headers people read, and none of the rest.
        wl-message-ignored-field-list '(".")
        wl-message-visible-field-list '("^From:" "^To:" "^Cc:" "^Date:"
                                        "^Subject:")
        wl-message-sort-field-list wl-message-visible-field-list
        mime-view-buttons-visible nil
        ;; HTML mail as the sender laid it out, in your theme's colors and
        ;; without remote images; the plain part when there is no HTML.
        mime-view-type-subtype-score-alist '(((text . html) . 4)
                                             ((text . plain) . 3))
        mime-view-text/html-previewer 'shr
        mime-view-text/html-previewer-alist
        '((shr eaalm-wl-preview-html mime-shr))
        ;; What you send says nothing of the programs that sent it, and
        ;; an answer never goes to yourself.
        wl-generate-mailer-string-function #'ignore
        wl-draft-always-delete-myself t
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
  ;; The keys every mail program here shares: r and R answer the sender
  ;; and everyone, quoting the message; d moves it to the trash now.
  :bind (:map wl-summary-mode-map
              ("r" . eaalm-wl-reply)
              ("R" . eaalm-wl-reply-all)
              ("d" . eaalm-wl-delete))
  :hook ((wl-mail-setup . eaalm-wl-sent-read-setup)
         (wl-init-hook . eaalm-wl-forget-stale-lists))
  :config
  (add-to-list 'wl-summary-line-format-spec-alist
               '(?E (eaalm-wl-summary-date)))
  :custom-face
  ;; Wanderlust's own colors ignore the theme: these follow it.
  (wl-highlight-folder-unread-face ((t (:inherit bold))))
  (wl-highlight-folder-many-face ((t (:inherit bold))))
  (wl-highlight-folder-few-face ((t (:inherit bold))))
  (wl-highlight-folder-zero-face ((t (:inherit default))))
  (wl-highlight-folder-opened-face ((t (:inherit font-lock-function-name-face))))
  (wl-highlight-folder-closed-face ((t (:inherit font-lock-function-name-face))))
  (wl-highlight-folder-killed-face ((t (:inherit shadow))))
  (wl-highlight-folder-unknown-face ((t (:inherit shadow))))
  ;; Unread is bold, read is plain, flagged stands out, what a mark will
  ;; move or delete is dimmed until x carries it out.
  (wl-highlight-summary-new-face ((t (:inherit bold))))
  (wl-highlight-summary-unread-face ((t (:inherit bold))))
  (wl-highlight-summary-high-unread-face ((t (:inherit bold))))
  (wl-highlight-summary-low-unread-face ((t (:inherit bold))))
  (wl-highlight-summary-normal-face ((t (:inherit default))))
  (wl-highlight-summary-thread-top-face ((t (:inherit default))))
  (wl-highlight-summary-high-read-face ((t (:inherit default))))
  (wl-highlight-summary-low-read-face ((t (:inherit default))))
  (wl-highlight-summary-answered-face ((t (:inherit default))))
  (wl-highlight-summary-forwarded-face ((t (:inherit default))))
  (wl-highlight-summary-resend-face ((t (:inherit default))))
  (wl-highlight-summary-important-flag-face ((t (:inherit default))))
  (wl-highlight-summary-flagged-face ((t (:inherit default))))
  (wl-highlight-summary-target-face ((t (:inherit font-lock-keyword-face))))
  (wl-highlight-summary-temp-face ((t (:inherit font-lock-keyword-face))))
  (wl-highlight-summary-copied-face ((t (:inherit font-lock-keyword-face))))
  (wl-highlight-summary-refiled-face ((t (:inherit shadow))))
  (wl-highlight-summary-prefetch-face ((t (:inherit shadow))))
  (wl-highlight-summary-deleted-face ((t (:inherit shadow :strike-through t))))
  (wl-highlight-summary-disposed-face ((t (:inherit shadow :strike-through t))))
  (wl-highlight-summary-killed-face ((t (:inherit shadow))))
  ;; A message's headers and quotes as in Emacs's other mail buffers.
  (wl-highlight-message-headers ((t (:inherit message-header-name))))
  (wl-highlight-message-header-contents ((t (:inherit message-header-other))))
  (wl-highlight-message-important-header-contents
   ((t (:inherit message-header-subject))))
  (wl-highlight-message-important-header-contents2
   ((t (:inherit message-header-to))))
  (wl-highlight-message-unimportant-header-contents
   ((t (:inherit message-header-other))))
  (wl-highlight-message-citation-header ((t (:inherit message-header-other))))
  (wl-highlight-message-signature ((t (:inherit shadow))))
  (wl-highlight-message-cited-text-1 ((t (:inherit message-cited-text-1))))
  (wl-highlight-message-cited-text-2 ((t (:inherit message-cited-text-2))))
  (wl-highlight-message-cited-text-3 ((t (:inherit message-cited-text-3))))
  (wl-highlight-message-cited-text-4 ((t (:inherit message-cited-text-4))))
  :preface
  (defun eaalm-wl-store-folder (store folder)
    "Return Wanderlust's name for FOLDER, a Maildir folder in STORE."
    (concat "." (file-name-as-directory (abbreviate-file-name
                                         (expand-file-name store)))
            folder))
  (defvar wl-datevec)
  (defun eaalm-wl-summary-date ()
    "Return the date of the summary line, eight columns wide.
The time for today's mail, the day for this year's, else month and year."
    (let ((date wl-datevec)
          (now (decode-time)))
      (string-pad
       (condition-case nil
           (let ((month (aref ["Jan" "Feb" "Mar" "Apr" "May" "Jun" "Jul"
                               "Aug" "Sep" "Oct" "Nov" "Dec"]
                              (1- (aref date 1)))))
             (cond ((not (= (aref date 0) (decoded-time-year now)))
                    (format "%s %d" month (aref date 0)))
                   ((and (= (aref date 1) (decoded-time-month now))
                         (= (aref date 2) (decoded-time-day now)))
                    (format "%02d:%02d" (aref date 3) (aref date 4)))
                   (t (format "%2d %s" (aref date 2) month))))
         (error ""))
       8)))
  (declare-function wl-summary-reply-with-citation "wl-summary" (&optional arg))
  (declare-function wl-summary-dispose "wl-action" (&optional number data))
  (declare-function wl-summary-exec "wl-action" (&optional numbers))
  (defvar wl-draft-reply-without-argument-list)
  (defconst eaalm-wl-reply-sender-rules
    '(("Mail-Reply-To" . (("Mail-Reply-To") nil nil))
      ("Reply-To" . (("Reply-To") nil nil))
      (wl-draft-self-reply-p . (("To") nil nil))
      ("From" . (("From") nil nil)))
    "Who an answer to the sender goes to, in `wl-draft-reply-*' form.
Wanderlust's own lists copy everyone into Cc.")
  (defun eaalm-wl-reply ()
    "Answer the sender of the message at point, quoting it."
    (interactive)
    (let ((wl-draft-reply-without-argument-list eaalm-wl-reply-sender-rules))
      (wl-summary-reply-with-citation nil)))
  (defun eaalm-wl-reply-all ()
    "Answer everyone the message at point went to, quoting it."
    (interactive)
    (wl-summary-reply-with-citation t))
  (defun eaalm-wl-delete ()
    "Move the message at point to the trash now.
Marks left on other messages are carried out with it."
    (interactive)
    (wl-summary-dispose)
    (wl-summary-exec))
  (defvar elmo-msgdb-directory)
  (defvar wl-summary-cache-file)
  (defvar wl-summary-flag-alist)
  (defvar wl-summary-persistent-mark-priority-list)
  (defun eaalm-wl-summary-look ()
    "Return what decides how a line of a folder's list looks."
    (prin1-to-string (list wl-summary-line-format wl-summary-flag-alist
                           wl-summary-persistent-mark-priority-list)))
  (defun eaalm-wl-forget-stale-lists ()
    "Delete the lists Wanderlust saved when they were drawn differently.
Wanderlust keeps each folder's list as it was drawn and shows it again,
so a change to the line format would not show in folders you had opened."
    (let ((stamp (expand-file-name "eaalm-summary-look" elmo-msgdb-directory))
          (look (eaalm-wl-summary-look)))
      (unless (and (file-readable-p stamp)
                   (equal look (with-temp-buffer
                                 (insert-file-contents stamp)
                                 (buffer-string))))
        (when (file-directory-p elmo-msgdb-directory)
          (dolist (file (directory-files-recursively
                         elmo-msgdb-directory
                         (concat "\\`" (regexp-quote wl-summary-cache-file)
                                 "\\'")))
            (delete-file file))
          (write-region look nil stamp nil 'silent)))))
  (defvar wl-fcc)
  (defun eaalm-wl-sent-read ()
    "Mark the mail in the sent folder as read on disk as well.
Wanderlust files a sent copy under new/ with no flags, so notmuch, the
server and other mail programs would show your own mail as unread."
    (when (and (stringp wl-fcc) (string-prefix-p "." wl-fcc))
      (let* ((folder (expand-file-name (substring wl-fcc 1)))
             (new (expand-file-name "new" folder))
             (cur (expand-file-name "cur" folder)))
        (when (file-directory-p new)
          (dolist (file (directory-files new t "\\`[^.]"))
            (rename-file file (expand-file-name
                               (concat (file-name-nondirectory file) ":2,S")
                               cur)))))))
  (defun eaalm-wl-sent-read-setup ()
    "Have this draft mark its sent copy read once it is sent."
    (add-to-list (make-local-variable 'mail-send-actions)
                 (list #'eaalm-wl-sent-read)))
  (declare-function mime-shr-preview-text/html "mime-shr" (entity situation))
  (defun eaalm-wl-preview-html (entity situation)
    "Show ENTITY, an HTML part, in the theme's colors, not the sender's.
SITUATION is SEMI's, passed on to its own previewer."
    (let ((shr-use-colors nil))
      (mime-shr-preview-text/html entity situation))))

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
