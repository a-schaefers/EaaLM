;;; init-leader.el --- A menu of keys on M-m, optional -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; A leader key for Emacs keys.  M-m opens a menu at the bottom of the
;; frame, and each key in it is named: M-m f for files, M-m g g for Magit.
;; It is the menu Evil has on SPC (`leader-keys', in lib/leader-keys.el).
;;
;; This module is optional: it loads when ~/.personal.el says
;;
;;   (setq boot-enabled-modules '(init-leader))
;;
;; which-key draws the menu, and only this one.  Left to itself it pops up
;; after any prefix, so C-x, C-c and friends flash a window at whoever
;; pauses in the middle of a key they know.  Here they stay quiet.
;;
;; M-m was `back-to-indentation', which is now M-m M-m.
;;
;; With Evil on, this does nothing: SPC is the leader there.
;;
;; Your own keys go in lisp.d/, for example:
;;
;;   (keymap-set eaalm-leader-map "o a" #'org-agenda)

;;; Code:

(use-package leader-keys
  :ensure nil
  :load-path "lib"
  :unless (boot-loaded-p 'init-evil)
  :demand t
  :preface
  (defvar eaalm-leader-map nil
    "Keymap of the menu on M-m.")
  :config
  (setq eaalm-leader-map (leader-keys-map))
  (keymap-set eaalm-leader-map "M-m" #'back-to-indentation)
  (keymap-global-set "M-m" eaalm-leader-map))

(use-package which-key
  :ensure nil
  :unless (boot-loaded-p 'init-evil)
  :demand t
  :config
  (setq which-key-allow-regexps '("\\`M-m\\(?: \\|\\'\\)") ; M-m and what follows
        which-key-idle-delay 0.05       ; at once (its docstring warns of 0)
        which-key-idle-secondary-delay 0.05)
  (which-key-mode 1))

(provide 'init-leader)
;;; init-leader.el ends here
