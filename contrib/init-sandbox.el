;;; init-sandbox.el --- Sandboxed Emacsen for agents, and what leaves them -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; A profile is an Emacs in a sandbox, for an agent that must not have
;; your account.  emacs-os-mcp starts one (M-x emacs-os-mcp-profile-start)
;; and says what is in it; its init is here, in profiles/NAME/.
;;
;;   browse   the web, and nothing of yours.  Set up below: it needs
;;            nothing personal.
;;
;; A profile's init starts no server, loads nothing personal and works in
;; a terminal frame.  Yours go in `emacs-os-mcp-profiles', in
;; ~/.personal.el, and win over the ones here.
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
;; On the system, for a profile: bubblewrap (bwrap) and tmux, and passt
;; for one with a network.  The review needs nothing.

;;; Code:

;; Part of emacs-os-mcp (init-ai).  The profiles of the personal file come
;; first and win; browse is added when it is not among them.
(use-package emacs-os-mcp-profile
  :ensure nil
  :defer t
  :init
  (defvar emacs-os-mcp-profiles)
  (setq emacs-os-mcp-profiles
        (append (bound-and-true-p emacs-os-mcp-profiles)
                (unless (assoc "browse" (bound-and-true-p emacs-os-mcp-profiles))
                  `(("browse"
                     :init-directory ,(locate-user-emacs-file "profiles/browse/")
                     :network open))))))

(use-package outbox-review
  :load-path "lib"
  :ensure nil
  :commands (outbox-review outbox-review-notmuch-lookup))

(provide 'init-sandbox)
;;; init-sandbox.el ends here
