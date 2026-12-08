;;; eaalm-test-init-mail-wanderlust.el --- Wanderlust as the other mail programs  -*- lexical-binding: t; -*-

;;; Commentary:

;; Wanderlust has ways of its own: its folders, its dates, its sent copy
;; filed as new mail, its saved lists.  These make it read and write mail
;; as notmuch and Gnus do here, on the same store.

;;; Code:

(require 'eaalm-helper)

(defvar eaalm-mail-store)
(defvar wl-draft-folder)

(ert-deftest init-mail-wanderlust-finds-your-store ()
  "With your mail on disk, Wanderlust takes its folders from the store.
A folder that the personal file names stays as it is."
  (let ((eaalm-mail-store "~/Mail/")
        (wl-draft-folder "%Drafts"))
    (unwind-protect
        (progn
          (eaalm-test-configure 'init-mail-wanderlust 'wl)
          (should (equal ".~/Mail/INBOX" (symbol-value 'wl-default-folder)))
          (should (equal ".~/Mail/Sent" (symbol-value 'wl-fcc)))
          (should (equal "%Drafts" wl-draft-folder)))
      (mapc #'makunbound '(wl-default-folder wl-fcc wl-trash-folder)))))

(defvar wl-datevec)
(defvar wl-fcc)

(ert-deftest init-mail-wanderlust-dates-say-only-what-differs ()
  "Today's mail shows the time, this year's the day, older mail month and
year: the column stays eight wide, and the year is never lost."
  (eaalm-test-define 'init-mail-wanderlust 'wl)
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

(ert-deftest init-mail-wanderlust-what-you-sent-is-read-everywhere ()
  "Wanderlust files a sent copy as new mail; without the fix, notmuch and
the server count your own mail as unread."
  (eaalm-test-define 'init-mail-wanderlust 'wl)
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

(ert-deftest init-mail-wanderlust-a-new-look-redraws-every-folder ()
  "Wanderlust shows a folder's list as it saved it: when the look changes,
the saved lists go, once, and never while it stays the same."
  (eaalm-test-define 'init-mail-wanderlust 'wl)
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

(ert-deftest init-mail-wanderlust-signs-like-message-mode ()
  "~/.signature goes at the end, after its \"-- \" line, as message-mode
puts it; not in a mail with parts, where the end is inside the last one."
  (eaalm-test-define 'init-mail-wanderlust 'wl)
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

;;; eaalm-test-init-mail-wanderlust.el ends here
