;;; init-mail-gnus.el --- Mail and news with Gnus -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Gnus, which comes with Emacs: mail and newsgroups, read in the same
;; way.  With your mail on disk (`eaalm-mail-store', init-comms), Gnus
;; reads it there; otherwise over IMAP, left on the server.
;;
;;   C-c g  Gnus; there, RET opens a group, g looks for new mail, L lists
;;          the groups with nothing new as well, q quits
;;   C-x m  write a mail (it starts Gnus, which files what you send)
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
  ;; C-x m, mailto: links and friends, unless you chose another program.
  (when (eq mail-user-agent 'message-user-agent)
    (setq mail-user-agent 'gnus-user-agent))
  :custom
  ;; ~/.newsrc is for other newsreaders, and slow with many groups.
  (gnus-read-newsrc-file nil)
  (gnus-save-newsrc-file nil)
  ;; After a crash, take the marks that were not saved, without asking.
  (gnus-always-read-dribble-file t))

;; No remote image anywhere: they tell the sender that you read it.  Gnus
;; blocks them in mail, and shows them in newsgroups.
(use-package gnus-art
  :ensure nil
  :defer t
  :custom
  (gnus-blocked-images "."))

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
  :custom
  (gnus-summary-line-format "%U%R %-10,10&user-date;  %(%-22,22f%)  %B%s\n")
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

(provide 'init-mail-gnus)
;;; init-mail-gnus.el ends here
