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
;;            the mail is (`eaalm-mail-store', init-comms) and where the
;;            outbox is (`outbox-review-directory').
;;
;; A profile's init starts no server, loads nothing personal and works in
;; a terminal frame or a graphical one.  The ones named in
;; `eaalm-sandbox-graphical-profiles' open as a window of their own
;; (Linux on Wayland only).  Yours go in `emacs-os-mcp-profiles', in
;; ~/.personal.el, and win over the ones here.
;;
;; A mail agent in a sandbox reads your mail and has no network.  What it
;; wants sent it leaves as drafts in a directory, the outbox, and nothing
;; goes out before you have seen it:
;;
;;   M-x outbox-review   the drafts, one at a time, recipients first
;;                       (or a click on "Drafts N" in the tab bar)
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
;; The sandbox's mail is your store, fetched outside it, where the
;; network is (M-x mail-fetch, in init-comms).  Your
;; own From and Reply-To for what the review sends: `outbox-review-headers',
;; and `message-server-alist' sends it through that account's server.
;; The drafts waiting for you and what was sent go to your mail's folders
;; with `outbox-review-drafts-directory' and `outbox-review-sent-directory'.
;;
;; On the system, for a profile: bubblewrap (bwrap) and tmux, and passt
;; for one with a network.  On a Mac, Seatbelt (sandbox-exec, part of
;; macOS) and tmux: the mail profile's home holds links to the store and
;; the outbox, and browse is refused until it can be kept off your home
;; network.  The review needs nothing.

;;; Code:

;; Part of emacs-os-mcp (init-ai).  The profiles of the personal file come
;; first and win; browse and mail are added when they are not among them,
;; mail only when the personal file says where its two directories are.
(use-package emacs-os-mcp-profile
  :ensure nil
  :defer t
  :preface
  (defvar eaalm-mail-store)
  (defvar outbox-review-directory)
  (defvar eaalm-sandbox-graphical-profiles nil
    "Names of EaaLM's sandbox profiles that get a graphical frame.
Each opens as a window of its own, an X server of the profile's alone
that shares no clipboard with yours; the others are a terminal.  For the
personal file, such as (\"browse\").  emacs-os-mcp offers it on Linux
on a Wayland desktop only.")
  (defun eaalm-sandbox--frame (name)
    "Return the frame entry for the profile NAME: graphical or nothing."
    (when (member name eaalm-sandbox-graphical-profiles)
      '(:frame graphical)))
  (defun eaalm-sandbox-profiles ()
    "Return the profiles EaaLM sets up, as `emacs-os-mcp-profiles' wants them."
    (append
     `(("browse"
        :init-directory ,(locate-user-emacs-file "profiles/browse/")
        :network open
        ,@(eaalm-sandbox--frame "browse")))
     (when (and (bound-and-true-p eaalm-mail-store)
                (bound-and-true-p outbox-review-directory))
       `(("mail"
          :init-directory ,(locate-user-emacs-file "profiles/mail/")
          :network none
          :read-only ((,eaalm-mail-store . "~/Mail/"))
          :writable ((,outbox-review-directory . "~/outbox/"))
          ,@(eaalm-sandbox--frame "mail"))))))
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
  :commands (outbox-review outbox-review-notmuch-lookup
             outbox-review-count outbox-review-count-mode)
  :preface
  (defun eaalm-sandbox-drafts-notify (count)
    "Say in a desktop notice that COUNT drafts wait, as mail does."
    (when (and (bound-and-true-p eaalm-mail-notify-flag)
               (fboundp 'eaalm-mail-notify))
      (eaalm-mail-notify (format "%d %s to review" count
                                 (if (= count 1) "draft" "drafts")))))
  :init
  ;; The drafts that wait, in the tab bar beside the unread mail: a
  ;; sandboxed agent's answer is there to see without its screen.
  (add-hook 'outbox-review-count-rise-functions #'eaalm-sandbox-drafts-notify)
  (when (bound-and-true-p outbox-review-directory)
    (outbox-review-count-mode 1))
  ;; Drafts waiting for you, and what was sent, in your store's folders,
  ;; unless ~/.personal.el names others.
  (when-let* ((store (bound-and-true-p eaalm-mail-store)))
    (unless (boundp 'outbox-review-drafts-directory)
      (setq outbox-review-drafts-directory (expand-file-name "Drafts" store)))
    (unless (boundp 'outbox-review-sent-directory)
      (setq outbox-review-sent-directory (expand-file-name "Sent" store)))))

(provide 'init-sandbox)
;;; init-sandbox.el ends here
