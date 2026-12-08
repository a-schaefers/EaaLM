;;; init-mail-gnus.el --- Mail and news with Gnus -*- lexical-binding: t; no-byte-compile: t; -*-
;; Requires: init-comms

;;; Commentary:
;;
;; Gnus, which comes with Emacs: mail and newsgroups, read in the same
;; way.  With your mail on disk (`eaalm-mail-store', init-comms), Gnus
;; reads it there; otherwise over IMAP, left on the server.
;;
;;   C-c m  Gnus (C-c g too); there, RET opens a group, g looks for new
;;          mail, L lists the groups with nothing new as well, q quits
;;   C-x m  write a mail (it starts Gnus, which files what you send)
;;   d      with your mail on disk: move the message to Trash, as in the
;;          other mail programs (in Trash: delete it for good)
;;
;; A group opens on its list of messages, a message shows who sent it, to
;; whom, when and its subject, and HTML mail is in your theme's colors.
;; With your mail on disk and notmuch, TAB in To or Cc completes an
;; address from all of it.  In Dired, C-c RET C-a attaches the marked
;; files to a mail.
;;
;; Needs nothing but Emacs.  The accounts are personal, and go in
;; ~/.personal.el (`gnus-select-method', `gnus-secondary-select-methods',
;; `gnus-message-archive-group', `send-mail-function') or in ~/.gnus.el,
;; Gnus's own init file.  Passwords come from auth-source.

;;; Code:

(use-package gnus
  :ensure nil
  :bind ("C-c g" . gnus)
  :init
  ;; What Gnus keeps goes in gnus/ here, not in ~/.newsrc.eld and ~/News.
  ;; Whoever used it before has those, and they hold what was read, so they
  ;; stay.  Your own init file is ~/.gnus.el either way.
  (unless (boundp 'gnus-home-directory)
    (setq gnus-home-directory (if (file-exists-p "~/.newsrc.eld")
                                  "~/"
                                (locate-user-emacs-file "gnus/"))))
  (unless (boundp 'gnus-init-file)
    (setq gnus-init-file "~/.gnus"))
  ;; With your mail on disk (init-comms), the store is where Gnus reads
  ;; it, a group for each folder, and what you send goes to Sent.
  (when-let* ((store (bound-and-true-p eaalm-mail-store)))
    (let ((method `(nnmaildir "" (directory ,store))))
      (unless (boundp 'gnus-select-method)
        (setq gnus-select-method method))
      (unless (boundp 'gnus-message-archive-method)
        (setq gnus-message-archive-method method))
      (unless (boundp 'gnus-message-archive-group)
        (setq gnus-message-archive-group "Sent"))))
  ;; Without an account, no server: Gnus would look for one called "news".
  (unless (boundp 'gnus-select-method)
    (setq gnus-select-method '(nnnil "")))
  ;; C-c m, C-x m, mailto: links and friends, unless you chose another
  ;; program.
  (when (eq read-mail-command 'rmail)
    (setq read-mail-command 'gnus))
  (when (eq mail-user-agent 'message-user-agent)
    (setq mail-user-agent 'gnus-user-agent))
  :custom
  ;; ~/.newsrc is for other newsreaders, and slow with many groups.
  (gnus-read-newsrc-file nil)
  (gnus-save-newsrc-file nil)
  ;; After a crash, take the marks that were not saved, without asking.
  (gnus-always-read-dribble-file t))

;; No remote image anywhere: they tell the sender that you read it.  Gnus
;; blocks them in mail, and shows them in newsgroups.  A message shows the
;; headers people read, in the same order as in Wanderlust, and HTML in
;; your theme's colors.
(use-package gnus-art
  :ensure nil
  :defer t
  :hook (gnus-article-mode . eaalm-mail-theme-colors)
  :custom
  (gnus-blocked-images ".")
  (gnus-visible-headers
   "^\\(?:From\\|To\\|Cc\\|Date\\|Subject\\|Newsgroups\\):")
  (gnus-sorted-header-list
   '("^From:" "^To:" "^Cc:" "^Date:" "^Subject:" "^Newsgroups:"))
  (gnus-treat-strip-trailing-blank-lines 'last)
  (gnus-article-browse-delete-temp t))  ; an HTML part opened in a browser

;; The inbox is in the list with nothing new in it, too.
(use-package gnus-group
  :ensure nil
  :defer t
  :custom
  (gnus-permanently-visible-groups "INBOX\\'"))

;; The list of messages: marks, date, sender, subject.  Replies are under
;; what they answer, and the thread with the newest message is on top.
(use-package gnus-sum
  :ensure nil
  :defer t
  ;; The keys every mail program here shares: r and R answer the sender
  ;; and everyone, quoting the message.
  :bind (:map gnus-summary-mode-map
              ("r" . gnus-summary-reply-with-original)
              ("R" . gnus-summary-wide-reply-with-original))
  :preface
  (defvar gnus-newsgroup-name)
  (declare-function gnus-summary-move-article "gnus-sum"
                    (&optional n to-newsgroup select-method action))
  (declare-function gnus-summary-delete-article "gnus-sum" (&optional n))
  (defun eaalm-gnus-delete (&optional n)
    "Move the message at point, or the N next, or the marked, to Trash.
In Trash itself, delete them for good."
    (interactive "P")
    (if (equal gnus-newsgroup-name "Trash")
        (gnus-summary-delete-article n)
      (gnus-summary-move-article n "Trash")))
  :config
  ;; d is to Trash in every mail program here, where there is a Trash:
  ;; your mail on disk.  Otherwise it is Gnus's own, marking read.
  (when (bound-and-true-p eaalm-mail-store)
    (keymap-set gnus-summary-mode-map "d" #'eaalm-gnus-delete))
  :custom
  ;; A group opens on its list; a message is read when you open it.
  (gnus-auto-select-first nil)
  (gnus-summary-display-arrow nil)
  (gnus-summary-line-format "%U%R %-10,10&user-date;  %(%-22,22f%)  %B%s\n")
  ;; Threads drawn with lines, not ASCII arrows.
  (gnus-sum-thread-tree-root "")
  (gnus-sum-thread-tree-false-root "")
  (gnus-sum-thread-tree-single-indent "")
  (gnus-sum-thread-tree-indent "  ")
  (gnus-sum-thread-tree-vertical "│ ")
  (gnus-sum-thread-tree-leaf-with-other "├─ ")
  (gnus-sum-thread-tree-single-leaf "└─ ")
  (gnus-user-date-format-alist '(((gnus-seconds-today) . "%H:%M")
                                 ((gnus-seconds-year) . "%e %b")
                                 (t . "%Y-%m-%d")))
  (gnus-summary-thread-gathering-function #'gnus-gather-threads-by-references)
  (gnus-thread-sort-functions '(gnus-thread-sort-by-number
                                gnus-thread-sort-by-most-recent-date)))

(use-package gnus-msg
  :ensure nil
  :defer t
  :custom
  (gnus-gcc-mark-as-read t))            ; what you sent is not news

;; The plain-text part of a message, when it has one.
(use-package mm-decode
  :ensure nil
  :defer t
  :custom
  (mm-discouraged-alternatives '("text/html" "text/richtext")))

(use-package message
  :ensure nil
  :defer t
  :custom
  (message-kill-buffer-on-exit t))      ; a sent mail's buffer is done

;; With your mail on disk, TAB in To or Cc completes an address from all
;; of it, as notmuch does, when notmuch is installed.
(use-package notmuch-address
  :ensure nil
  :if (and (bound-and-true-p eaalm-mail-store)
           (executable-find "notmuch")
           (locate-library "notmuch-address"))
  :hook (message-setup . notmuch-address-setup))

;; Marked files in Dired, attached to the mail being written: C-c RET C-a.
(use-package gnus-dired
  :ensure nil
  :hook (dired-mode . turn-on-gnus-dired-mode)
  :custom
  (gnus-dired-mail-mode 'gnus-user-agent))

(provide 'init-mail-gnus)
;;; init-mail-gnus.el ends here
