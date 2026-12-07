;;; init-passwords.el --- pass, and passphrases asked in Emacs -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Passwords from pass, the standard Unix password manager: a directory of
;; files encrypted with GnuPG.
;;
;;   C-c x  copy a password; it is cleared after 45 seconds
;;   M-x password-store-generate, -edit, -insert, -copy-field, -url ...
;;
;; Whatever asks auth-source for a password (mail, IRC, TRAMP) looks in the
;; store when ~/.authinfo and friends do not have it.  An entry is found by
;; its name: mail/imap.example.org, or imap.example.org/you@example.org when
;; there are several users.  Its first line is the password; the others are
;; fields, as in "user: you@example.org".
;;
;; Needs gpg, with a key of yours, to read the store, and pass to change it
;; (M-x password-store-init makes one).  Nothing is personal, unless the
;; store is not ~/.password-store: then set `auth-source-pass-filename',
;; and PASSWORD_STORE_DIR in `eaalm-env' for pass.

;;; Code:

;; gpg's questions are asked in the minibuffer, also in a terminal and over
;; SSH, when it is Emacs that runs gpg: to open a .gpg file, to read the
;; store.  It needs nothing in gpg-agent.conf, and the agent remembers the
;; passphrase as usual.
(use-package epg
  :ensure nil
  :defer t
  :custom
  (epg-pinentry-mode 'loopback))

;; The store comes after the files (`auth-source-pass-enable' puts it
;; first): a password that ~/.authinfo has is found without a passphrase.
(use-package auth-source-pass
  :ensure nil
  :after auth-source
  :demand t
  :config
  (add-to-list 'auth-sources 'password-store t))

;; The copy is cleared from the kill ring and the clipboard
;; (`password-store-time-before-clipboard-restore').
(use-package password-store
  :ensure t
  :bind ("C-c x" . password-store-copy)
  :init
  ;; By name: without it the error says that pass is missing, and not that
  ;; nil is no string.
  (setq password-store-executable "pass"))

;; `password-store-insert' takes the password as an argument, and so leaves
;; it in `command-history'.  C-x M-: would have savehist write that down.
(use-package savehist
  :ensure nil
  :defer t
  :config
  (add-to-list 'savehist-ignored-variables 'command-history))

(provide 'init-passwords)
;;; init-passwords.el ends here
