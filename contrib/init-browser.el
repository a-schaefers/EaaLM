;;; init-browser.el --- The web in Emacs: eww for links, embr for the rest -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Links open in eww: plain, fast, and good for documentation (rustdoc,
;; Python's, the Emacs manuals online).  That is a named default,
;; `browse-in-eww': switch it off in `eaalm-disabled-defaults' and links
;; go to your desktop's browser again.  A page that needs JavaScript goes
;; to embr, a real browser (Chromium) inside Emacs: M-x embr-browse.
;;
;; Personal: the GPG key for embr's password vault in ~/.personal.el
;; (`embr-passwd-encrypt-to').
;;
;; Needed on the system: embr's own setup (its README).

;;; Code:

(use-package browse-url
  :ensure nil
  :defer t
  :init
  (add-to-list 'eaalm-defaults
               '(browse-in-eww "Links open in eww, not your desktop's browser (init-browser)"))
  (when (eaalm-default-p 'browse-in-eww)
    (setq browse-url-browser-function #'eww-browse-url)))

;; embr: a real browser (Chromium) rendered inside Emacs, for pages that
;; need one.  The GPG key for its password vault goes in ~/.personal.el
;; (`embr-passwd-encrypt-to').
(use-package embr
  :ensure (:host github :repo "emacs-os/embr.el" :files ("*.el" "*.py" "*.sh"))
  :defer t
  ;; :hook (embr-mode . embr-vimium-mode)
  :config
  (setq embr-browser-engine 'cloakbrowser
        embr-hover-rate 60
        embr-viewport-sizing 'dynamic
        embr-screen-width (display-pixel-width)
        embr-screen-height (display-pixel-height)
        embr-color-scheme 'dark
        embr-search-engine 'google
        embr-scroll-method 'instant
        embr-scroll-step 100
        embr-jpeg-quality 80
        embr-frame-source 'screencast
        embr-render-backend 'auto
        embr-display-method 'headed-offscreen
        embr-perf-log nil
        embr-session-restore t
        embr-tab-bar t
        embr-home-url "about:blank"
        ;; .onion through Tor, .i2p through I2P; everything else direct
        embr-proxy-rules '((".onion" socks5 "127.0.0.1:9050")
                           (".i2p"   http   "127.0.0.1:4444")
                           ;; ("*" socks5 "127.0.0.1:9050") ; everything through Tor
                           )))

;; In the menu of keys (SPC in Evil, M-m with init-leader): a b embr.
(use-package leader-keys
  :ensure nil
  :load-path "lib"
  :defer t
  :config
  (add-to-list 'leader-keys '("ab" embr-browse) t))

(provide 'init-browser)
;;; init-browser.el ends here
