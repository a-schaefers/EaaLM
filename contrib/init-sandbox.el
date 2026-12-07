;;; init-sandbox.el --- Review what a sandboxed agent wants to send -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; A mail agent in a sandbox reads your mail and has no network.  What it
;; wants sent it leaves as drafts in a directory, the outbox, and nothing
;; goes out before you have seen it:
;;
;;   M-x outbox-review   the drafts, one at a time, recipients first
;;   y                   send this one, with its end on the screen
;;   Y                   send every draft you have seen to its end
;;   d  e                delete it unsent; open it as a mail of your own
;;   n  p  g             next, previous; look into the outbox again
;;
;; A draft is treated as hostile: lib/outbox-review.el says how.
;;
;; Personal, in ~/.personal.el: `outbox-review-directory', the outbox, and
;; how you send (`send-mail-function').  For a reply to keep its thread,
;; `outbox-review-lookup-function' finds the mail it answers in your own
;; store; `outbox-review-notmuch-lookup' asks notmuch.
;;
;; Nothing has to be installed on the system.

;;; Code:

(use-package outbox-review
  :load-path "lib"
  :ensure nil
  :commands (outbox-review outbox-review-notmuch-lookup))

(provide 'init-sandbox)
;;; init-sandbox.el ends here
