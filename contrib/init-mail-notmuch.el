;;; init-mail-notmuch.el --- Mail with notmuch -*- lexical-binding: t; no-byte-compile: t; -*-
;; Requires: init-comms

;;; Commentary:
;;
;; Your mail as files on your own disk, found by searching: mbsync fetches
;; it, notmuch indexes and tags it, and Emacs reads it.
;;
;;   C-c m  notmuch's start page; there, j and a letter opens a saved
;;          search, s searches, G fetches mail, ? lists the keys
;;   C-x m  write a mail
;;   d      in a list or a message: to the Trash folder, as in the other
;;          mail programs (in Trash: deleted for good); a archives it,
;;          which marks it read as well
;;
;; A thread opens on its unread messages when it has read ones too, and
;; HTML mail is shown in your theme's colors.  In Dired, C-c RET C-a
;; attaches the marked files to a mail.
;;
;; Needs notmuch.  The mail is your store (`eaalm-mail-store', init-comms),
;; fetched with M-x mail-fetch; drafts and sent mail go to its Drafts and
;; Sent folders, unless ~/.personal.el says otherwise (`notmuch-fcc-dirs',
;; `notmuch-draft-folder').  How mail is sent: `send-mail-function', or
;; `message-server-alist' for one server per address.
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
  :bind (:map notmuch-search-mode-map
              ("d" . eaalm-notmuch-search-delete)
              :map notmuch-show-mode-map
              ("d" . eaalm-notmuch-show-delete)
              :map notmuch-tree-mode-map
              ("d" . eaalm-notmuch-tree-delete))
  :custom
  (notmuch-search-oldest-first nil)     ; the newest mail on top
  (notmuch-archive-tags '("-inbox" "-unread")) ; archived is read
  :init
  ;; The system's copy is not a package, so nothing has loaded these yet.
  (require 'notmuch-autoloads nil t)
  ;; With your mail on disk (init-comms), notmuch's database is the store,
  ;; and drafts and sent mail go to its folders, unless you said otherwise.
  (when (bound-and-true-p eaalm-mail-store)
    (unless (boundp 'notmuch-fcc-dirs)
      (setq notmuch-fcc-dirs "Sent +sent -inbox -unread"))
    (unless (boundp 'notmuch-draft-folder)
      (setq notmuch-draft-folder "Drafts")))
  ;; C-c m, C-x m, mailto: links and friends, unless you chose another
  ;; program or notmuch is not installed.
  (when (executable-find "notmuch")
    (when (eq read-mail-command 'rmail)
      (setq read-mail-command 'notmuch))
    (when (and (eq mail-user-agent 'message-user-agent)
               (get 'notmuch-user-agent 'composefunc))
      (setq mail-user-agent 'notmuch-user-agent)))
  ;; New mail shows on the start page and in the lists once it is in.
  (add-hook 'mail-fetch-done-hook #'eaalm-notmuch-refresh-lists)
  :config
  ;; Its default holds notmuch's own, so it is added to once loaded.
  (add-hook 'notmuch-show-hook #'eaalm-notmuch-show-open-unread)
  (add-hook 'notmuch-show-mode-hook #'eaalm-mail-theme-colors)
  :preface
  (defconst eaalm-notmuch-delete-tags '("+deleted" "-inbox")
    "The tags a deleted message gets: notmuch's searches leave it out.")
  (defun eaalm-notmuch-trash-file-name (file trash)
    "Return where FILE goes in TRASH, a Maildir folder.
The same subdirectory (new or cur) and flags, without the number
mbsync gave it in its folder (,U=), which would clash with Trash's."
    (expand-file-name
     (replace-regexp-in-string ",U=[0-9]+" "" (file-name-nondirectory file))
     (expand-file-name (file-name-nondirectory
                        (directory-file-name (file-name-directory file)))
                       trash)))
  (defvar notmuch-command)
  (defun eaalm-notmuch-trash (query)
    "Move the files of the messages of QUERY to the store's Trash folder.
Those in Trash already are deleted for good, as in the other mail
programs.  Tags alone would not reach the files: the other mail
programs and the server would never know.  Without a store, the tags
are all there is."
    (when-let* ((store (bound-and-true-p eaalm-mail-store)))
      (let ((trash (expand-file-name "Trash" store)))
        (dolist (file (process-lines notmuch-command "search" "--output=files"
                                     "--exclude=false" query))
          (if (file-in-directory-p file trash)
              (delete-file file)
            (rename-file file (eaalm-notmuch-trash-file-name file trash))))
        (call-process notmuch-command nil nil nil "new" "--quiet"))))
  (declare-function notmuch-interactive-region "notmuch-lib" ())
  (declare-function notmuch-search-find-stable-query-region "notmuch"
                    (beg end &optional only-matched))
  (declare-function notmuch-search-tag "notmuch"
                    (tag-changes &optional beg end only-matched))
  (declare-function notmuch-search-next-thread "notmuch" ())
  (defun eaalm-notmuch-search-delete (beg end)
    "Move the thread at point, or the region's threads, to the trash.
Only their messages that the search found: not your answers in Sent.
BEG and END are the region, or point twice."
    (interactive (notmuch-interactive-region))
    (let ((query (notmuch-search-find-stable-query-region beg end t)))
      (notmuch-search-tag eaalm-notmuch-delete-tags beg end t)
      (eaalm-notmuch-trash query)
      (when (eq beg end)
        (notmuch-search-next-thread))))
  (declare-function notmuch-show-get-message-id "notmuch-show" (&optional bare))
  (declare-function notmuch-show-tag "notmuch-show" (tag-changes))
  (declare-function notmuch-show-next-open-message "notmuch-show"
                    (&optional pop-at-end))
  (declare-function notmuch-show-next-thread "notmuch-show"
                    (&optional show previous))
  (defun eaalm-notmuch-show-delete ()
    "Move this message to the trash, then show the next one."
    (interactive)
    (let ((query (notmuch-show-get-message-id)))
      (notmuch-show-tag eaalm-notmuch-delete-tags)
      (eaalm-notmuch-trash query)
      (unless (notmuch-show-next-open-message)
        (notmuch-show-next-thread t))))
  (declare-function notmuch-tree-get-message-id "notmuch-tree" (&optional bare))
  (declare-function notmuch-tree-tag "notmuch-tree" (tag-changes))
  (declare-function notmuch-tree-next-matching-message "notmuch-tree"
                    (&optional pop-at-end))
  (defun eaalm-notmuch-tree-delete ()
    "Move this message to the trash, then go to the next one."
    (interactive)
    (let ((query (notmuch-tree-get-message-id)))
      (notmuch-tree-tag eaalm-notmuch-delete-tags)
      (eaalm-notmuch-trash query)
      (notmuch-tree-next-matching-message)))
  (defvar notmuch-show-query-context)
  (declare-function notmuch-show-mapc "notmuch-show" (function))
  (declare-function notmuch-show-get-tags "notmuch-show" ())
  (declare-function notmuch-show-filter-thread "notmuch-show" (query))
  (defun eaalm-notmuch-show-open-unread ()
    "Open only the unread messages of a thread that has read ones too."
    (unless notmuch-show-query-context
      (let (read unread)
        (notmuch-show-mapc (lambda ()
                             (if (member "unread" (notmuch-show-get-tags))
                                 (setq unread t)
                               (setq read t))))
        (when (and read unread)
          (notmuch-show-filter-thread "tag:unread")))))
  (declare-function notmuch-refresh-this-buffer "notmuch-lib" ())
  (defun eaalm-notmuch-refresh-lists ()
    "Refresh notmuch's start page and lists of messages."
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (derived-mode-p 'notmuch-hello-mode 'notmuch-search-mode)
          (notmuch-refresh-this-buffer))))))

(use-package message
  :ensure nil
  :defer t
  :custom
  (message-kill-buffer-on-exit t))      ; a sent mail's buffer is done

;; Marked files in Dired, attached to the mail being written: C-c RET C-a.
(use-package gnus-dired
  :ensure nil
  :hook (dired-mode . turn-on-gnus-dired-mode)
  :custom
  (gnus-dired-mail-mode 'notmuch-user-agent))

(provide 'init-mail-notmuch)
;;; init-mail-notmuch.el ends here
