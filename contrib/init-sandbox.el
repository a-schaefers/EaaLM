;;; init-sandbox.el --- Sandboxed Emacsen for agents, and what leaves them -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; A profile is an Emacs in a sandbox, for an agent that must not have
;; your account.  emacs-os-mcp starts one (M-x emacs-os-mcp-profile-start)
;; and says what is in it; its init is here, in profiles/NAME/.
;;
;;   browse   the web, and nothing of yours.  Set up below: it needs
;;            nothing personal.
;;   mail     your mail, read-only, and no network; it writes drafts to
;;            the outbox.  Set up below once ~/.personal.el says where
;;            the mail is (`eaalm-sandbox-mail-store') and where the
;;            outbox is (`outbox-review-directory').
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
;; The sandbox's mail is fetched here, outside it, where the network is:
;;
;;   M-x mail-fetch        fetch now (mbsync, then notmuch new)
;;   M-x mail-fetch-mode   fetch every five minutes; on at start when
;;                         ~/.personal.el sets `eaalm-sandbox-fetch-flag'
;;
;; `mail-fetch-commands' names other programs (mpop, for POP).  Your
;; own From and Reply-To for what the review sends: `outbox-review-headers',
;; and `message-server-alist' sends it through that account's server.
;; The drafts waiting for you and what was sent go to your mail's folders
;; with `outbox-review-drafts-directory' and `outbox-review-sent-directory'.
;;
;; On the system, for a profile: bubblewrap (bwrap) and tmux, and passt
;; for one with a network.  The review needs nothing.

;;; Code:

;; Part of emacs-os-mcp (init-ai).  The profiles of the personal file come
;; first and win; browse and mail are added when they are not among them,
;; mail only when the personal file says where its two directories are.
(use-package emacs-os-mcp-profile
  :ensure nil
  :defer t
  :preface
  (defvar eaalm-sandbox-mail-store nil
    "Directory of the mail that the mail profile reads, or nil for none.
A Maildir with notmuch's index, filled by a fetcher outside the sandbox;
the sandbox sees it read-only.  Set it in ~/.personal.el.")
  (defvar outbox-review-directory)
  (defun eaalm-sandbox-profiles ()
    "Return the profiles EaaLM sets up, as `emacs-os-mcp-profiles' wants them."
    (append
     `(("browse"
        :init-directory ,(locate-user-emacs-file "profiles/browse/")
        :network open))
     (when (and eaalm-sandbox-mail-store
                (bound-and-true-p outbox-review-directory))
       `(("mail"
          :init-directory ,(locate-user-emacs-file "profiles/mail/")
          :network none
          :read-only ((,eaalm-sandbox-mail-store . "~/Mail/"))
          :writable ((,outbox-review-directory . "~/outbox/")))))))
  :init
  (defvar emacs-os-mcp-profiles)
  (setq emacs-os-mcp-profiles
        (append (bound-and-true-p emacs-os-mcp-profiles)
                (seq-remove (lambda (profile)
                              (assoc (car profile)
                                     (bound-and-true-p emacs-os-mcp-profiles)))
                            (eaalm-sandbox-profiles)))))

(use-package outbox-review
  :load-path "lib"
  :ensure nil
  :commands (outbox-review outbox-review-notmuch-lookup))

(use-package mail-fetch
  :load-path "lib"
  :ensure nil
  :commands (mail-fetch mail-fetch-mode)
  :preface
  (defvar eaalm-sandbox-fetch-flag nil
    "Non-nil means fetch mail from the start, with `mail-fetch-mode'.
Set it in ~/.personal.el, once the fetch works by hand (\\[mail-fetch]).")
  :init
  (when eaalm-sandbox-fetch-flag
    (mail-fetch-mode 1)))

(provide 'init-sandbox)
;;; init-sandbox.el ends here
