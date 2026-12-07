;;; init-feeds.el --- RSS and Atom feeds: Elfeed -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Follow blogs, news and podcasts with Elfeed.
;;
;;   C-c r    the list of what is new
;;   In it:   G fetch, RET read, s filter, r / u mark read / unread,
;;            b open in the browser, q quit
;;   Reading: n p next and previous, TAB the next link, M-I pictures on
;;            or off (I: the one at point), f the whole article from its
;;            site, R only its text
;;
;; Pictures stay off until you ask: most come from the author's server
;; or a tracker, and fetching one says who read what, and when.
;;
;; The feeds are personal: set `elfeed-feeds' in ~/.personal.el.  Nothing
;; is fetched until you press G.  M-x elfeed-load-opml brings the feeds of
;; another reader, but saves them in custom.el, which then wins: copy them
;; to ~/.personal.el and delete them there.
;;
;; Needed on the system: curl (without it Emacs fetches, more slowly).

;;; Code:

(use-package elfeed
  :ensure t
  :bind ("C-c r" . elfeed))

(use-package elfeed-show
  :ensure nil
  :defer t
  :preface
  (defun eaalm-elfeed-block-images ()
    "Fetch no pictures in this entry, and only web ones when asked to."
    (setq-local shr-allowed-images "\\`https?:")
    (setq-local shr-blocked-images "."))
  (defun eaalm-elfeed-toggle-images ()
    "Fetch and show this entry's pictures, or hide them again."
    (interactive nil elfeed-show-mode)
    (setq-local shr-blocked-images (if shr-blocked-images nil "."))
    (revert-buffer))
  :hook (elfeed-show-mode . eaalm-elfeed-block-images)
  :bind (:map elfeed-show-mode-map
         ("M-I" . eaalm-elfeed-toggle-images))) ; as in eww

(provide 'init-feeds)
;;; init-feeds.el ends here
