;;; eaalm-test-init-comms.el --- What goes to NickServ  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'auth-source)
(require 'rcirc)

(ert-deftest init-comms-no-password-means-no-identification ()
  "An account without one in ~/.authinfo would be identified with the
password \"nil\", sent to the server in the user's name."
  (eaalm-test-with-directory directory
    (let* ((file (expand-file-name "authinfo" directory))
           (auth-sources (list file))
           (auth-source-do-cache nil)
           (rcirc-authinfo nil))
      (with-temp-file file
        (insert "machine irc.libera.chat login me port 6697\n"))
      (eaalm-test-configure 'init-comms 'rcirc)
      (should-not rcirc-authinfo)
      (with-temp-file file
        (insert "machine irc.libera.chat login me port 6697 password p\n"))
      (eaalm-test-configure 'init-comms 'rcirc)
      (should (equal '(("libera\\.chat" nickserv "me" "p")) rcirc-authinfo)))))

(defvar eaalm-mail-store)
(defvar wl-draft-folder)

(ert-deftest init-comms-the-mail-program-finds-your-store ()
  "With your mail on disk, Wanderlust takes its folders from the store.
A folder that the personal file names stays as it is."
  (let ((eaalm-mail-store "~/Mail/")
        (wl-draft-folder "%Drafts"))
    (unwind-protect
        (progn
          (eaalm-test-configure 'init-comms 'wl)
          (should (equal ".~/Mail/INBOX" (symbol-value 'wl-default-folder)))
          (should (equal ".~/Mail/Sent" (symbol-value 'wl-fcc)))
          (should (equal "%Drafts" wl-draft-folder)))
      (mapc #'makunbound '(wl-default-folder wl-fcc wl-trash-folder)))))

(require 'eaalm-setup)
(defvar eaalm-mail-program)
(defvar boot-enabled-modules)

(ert-deftest init-comms-who-decides-the-mail-program ()
  "The personal file first, then the saved answer; with neither,
Wanderlust, and the question is asked.  notmuch and Gnus turn on their
contrib modules.  A personal file from before there was a question,
which turns on a module itself, has answered it."
  (pcase-dolist
      (`(,personal ,modules ,saved ,loaded ,asked)
       '((nil        ()               nil     ()                 t)
         (nil        ()               notmuch (init-mail-notmuch) nil)
         (nil        ()               gnus    (init-mail-gnus)    nil)
         (wanderlust ()               gnus    ()                 nil)
         (gnus       ()               notmuch (init-mail-gnus)    nil)
         (nil        (init-mail-gnus) nil     (init-mail-gnus)    nil)))
    (ert-info ((format "personal file: %s %s, saved: %s" personal modules saved))
      (eaalm-test-with-directory directory
        (let ((eaalm-setup-file (expand-file-name "setup.eld" directory))
              (eaalm-setup-questions nil)
              (emacs-startup-hook nil)
              (eaalm-mail-program personal)
              (boot-enabled-modules (copy-sequence modules)))
          (when saved
            (with-temp-file eaalm-setup-file
              (prin1 `((eaalm-mail-program . ,saved)) (current-buffer))))
          (eaalm-test-configure 'init-comms 'eaalm-setup)
          (should (equal loaded boot-enabled-modules))
          (should (eq asked (and (eaalm-setup--unanswered) t))))))))

(defvar wl-datevec)
(defvar wl-fcc)

(ert-deftest init-comms-wanderlust-dates-say-only-what-differs ()
  "Today's mail shows the time, this year's the day, older mail month and
year: the column stays eight wide, and the year is never lost."
  (eaalm-test-define 'init-comms 'wl)
  (let ((now (decode-time)))
    (pcase-dolist (`(,date ,shown)
                   `((,(vector (decoded-time-year now) (decoded-time-month now)
                               (decoded-time-day now) 9 5)
                      "09:05   ")
                     (,(vector (decoded-time-year now) 1 31 9 5)
                      ,(if (and (= 1 (decoded-time-month now))
                                (= 31 (decoded-time-day now)))
                           "09:05   "
                         "31 Jan  "))
                     (,(vector 2019 9 4 9 5) "Sep 2019")))
      (let ((wl-datevec date))
        (should (equal shown (eaalm-wl-summary-date)))))))

(ert-deftest init-comms-what-you-sent-is-read-everywhere ()
  "Wanderlust files a sent copy as new mail; without the fix, notmuch and
the server count your own mail as unread."
  (eaalm-test-define 'init-comms 'wl)
  (eaalm-test-with-directory directory
    (let ((wl-fcc (concat "." (expand-file-name "Sent" directory))))
      (dolist (sub '("new" "cur" "tmp"))
        (make-directory (expand-file-name sub (substring wl-fcc 1)) t))
      (write-region "" nil (expand-file-name "Sent/new/1.host" directory))
      (eaalm-wl-sent-read)
      (should (equal '("1.host:2,S")
                     (directory-files (expand-file-name "Sent/cur" directory)
                                      nil "\\`[^.]")))
      (should-not (directory-files (expand-file-name "Sent/new" directory)
                                   nil "\\`[^.]")))))

(defvar elmo-msgdb-directory)
(defvar wl-summary-cache-file)
(defvar wl-summary-line-format)
(defvar wl-summary-flag-alist)
(defvar wl-summary-persistent-mark-priority-list)

(ert-deftest init-comms-a-new-look-redraws-every-folder ()
  "Wanderlust shows a folder's list as it saved it: when the look changes,
the saved lists go, once, and never while it stays the same."
  (eaalm-test-define 'init-comms 'wl)
  (eaalm-test-with-directory directory
    (let* ((elmo-msgdb-directory directory)
           (wl-summary-cache-file ".wl-summary-cache")
           (wl-summary-line-format "%T%P %s")
           (wl-summary-flag-alist nil)
           (wl-summary-persistent-mark-priority-list nil)
           (cache (expand-file-name "maildir/INBOX/.wl-summary-cache" directory))
           (msgdb (expand-file-name "maildir/INBOX/msgdb.el" directory)))
      (make-directory (file-name-directory cache) t)
      (write-region "old lines" nil cache)
      (write-region "kept" nil msgdb)
      (eaalm-wl-forget-stale-lists)
      (should-not (file-exists-p cache))
      (should (file-exists-p msgdb))
      (write-region "new lines" nil cache)
      (eaalm-wl-forget-stale-lists)
      (should (file-exists-p cache))
      (setq wl-summary-line-format "%T%P %E %s")
      (eaalm-wl-forget-stale-lists)
      (should-not (file-exists-p cache)))))

(defvar mail-header-separator)

(ert-deftest init-comms-what-is-asked-before-a-mail-goes-out ()
  "A mail with no subject, or that says it has an attachment and has
none, is asked about; a quote or a signature that says \"attached\" is
not, and neither is a mail whose attachment is there, in either way
of writing one (MML, which notmuch and Gnus write, or SEMI's)."
  (eaalm-test-define 'init-comms 'message)
  (let ((mail-header-separator "--text follows this line--"))
    (pcase-dolist (`(,subject ,body ,asked)
                   '(("Hi" "See you." nil)
                     ("" "See you." t)
                     (nil "See you." t)
                     ("Hi" "The report is attached." t)
                     ("Hi" "Attachments: two." t)
                     ("Hi" "> I attached it.\nThanks." nil)
                     ("Hi" "See you.\n-- \nAttach nothing." nil)
                     ("Hi" "Attached.\n<#part type=\"application/pdf\" \
filename=\"r.pdf\" disposition=attachment>\n<#/part>" nil)
                     ("Hi" "Attached.\n--[[application/pdf\nContent-Disposition: \
attachment; filename=\"r.pdf\"][base64]]" nil)
                     ("Hi" "--[[text/plain; charset=UTF-8][7bit]]\nAttached." t)))
      (with-temp-buffer
        (insert "To: a@example.org\n"
                (if subject (format "Subject: %s\n" subject) "")
                mail-header-separator "\n" body "\n")
        (let (questions)
          (cl-letf (((symbol-function 'y-or-n-p)
                     (lambda (prompt) (push prompt questions) t)))
            (eaalm-mail-check-before-send))
          (should (eq asked (and questions t))))))))

(ert-deftest init-comms-wanderlust-signs-like-message-mode ()
  "~/.signature goes at the end, after its \"-- \" line, as message-mode
puts it; not in a mail with parts, where the end is inside the last one."
  (eaalm-test-define 'init-comms 'wl)
  (eaalm-test-with-directory directory
    (let ((mail-signature-file (expand-file-name "signature" directory)))
      (write-region "Ada" nil mail-signature-file)
      (with-temp-buffer
        (insert "To: a@example.org\n--text follows this line--\nHello.")
        (eaalm-wl-insert-signature)
        (should (string-suffix-p "Hello.\n\n-- \nAda" (buffer-string))))
      (with-temp-buffer
        (insert "--text follows this line--\n--[[message/rfc822]]\nX")
        (eaalm-wl-insert-signature)
        (should-not (string-search "Ada" (buffer-string)))))))

(ert-deftest init-comms-a-mac-gets-its-own-mail-notice ()
  "A Mac has no D-Bus: the notice goes through osascript there, and
through D-Bus elsewhere, never silently nowhere."
  (eaalm-test-define 'init-comms 'mail-fetch)
  (pcase-dolist (`(,system ,via) '((darwin osascript) (gnu/linux dbus)))
    (let ((system-type system) used)
      (cl-letf (((symbol-function 'call-process)
                 (lambda (program &rest args)
                   (push (list program (car (last args))) used) 0))
                ((symbol-function 'require) (lambda (&rest _) t))
                ((symbol-function 'notifications-notify)
                 (lambda (&rest args) (push (list 'dbus (plist-get args :body)) used))))
        (eaalm-mail-notify "3 unread"))
      (should (equal (car (car used)) (if (eq via 'osascript) "osascript" 'dbus)))
      (should (string-search "3 unread" (format "%s" (cadr (car used))))))))

;;; eaalm-test-init-comms.el ends here
