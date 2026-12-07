;;; eaalm-test-init-mail-notmuch.el --- notmuch on the mail store  -*- lexical-binding: t; -*-

;;; Commentary:

;; The contrib module init-mail-notmuch: d moves mail to the store's
;; Trash folder, as in the other mail programs.

;;; Code:

(require 'eaalm-helper)

(defvar eaalm-mail-store)
(defvar notmuch-command)

(ert-deftest init-mail-notmuch-delete-reaches-the-files ()
  "notmuch's tags stay in its own database: only a file moved to Trash
tells Wanderlust, Gnus and the server.  It keeps its flags and its
subdirectory, and loses the number mbsync gave it in its old folder,
which would clash with one in Trash.  One in Trash already is deleted
for good, as d does in the other mail programs."
  (eaalm-test-define 'init-mail-notmuch 'notmuch)
  (eaalm-test-with-directory store
    (dolist (folder '("INBOX/cur" "INBOX/new" "Trash/cur" "Trash/new"))
      (make-directory (expand-file-name folder store) t))
    (let* ((eaalm-mail-store store)
           (notmuch-command "notmuch")
           (read (expand-file-name "INBOX/cur/1.host,U=7:2,S" store))
           (new (expand-file-name "INBOX/new/2.host,U=8" store))
           (trashed (expand-file-name "Trash/cur/3.host:2,ST" store))
           (ran nil))
      (dolist (file (list read new trashed))
        (write-region "" nil file))
      (cl-letf (((symbol-function 'process-lines)
                 (lambda (&rest _) (list read new trashed)))
                ((symbol-function 'call-process)
                 (lambda (_program &rest args) (push (nthcdr 3 args) ran) 0)))
        (eaalm-notmuch-trash "id:x"))
      (should (equal (directory-files (expand-file-name "Trash/cur" store)
                                      nil "host")
                     '("1.host:2,S")))
      (should (equal (directory-files (expand-file-name "Trash/new" store)
                                      nil "host")
                     '("2.host")))
      (should-not (directory-files (expand-file-name "INBOX/cur" store)
                                   nil "host"))
      ;; notmuch learns where they went.
      (should (equal ran '(("new" "--quiet")))))))

;;; eaalm-test-init-mail-notmuch.el ends here
