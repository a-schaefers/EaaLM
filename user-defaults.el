;;; user.el --- your Lisp, loaded last -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Your user file.  Emacs copied it from ~/.emacs.d/user-defaults.el into
;; ~/.emacs.d/lisp.d/user.el on the first start, and it is yours now:
;; keep, change or delete anything in it.  It is outside the repository,
;; and delete it to get a fresh copy at the next start.
;;
;; Every .el file in lisp.d/ loads after all the modules, in alphabetical
;; order, so what you write here has the last word: rebind a key, change a
;; module's setting, add a package with `use-package'.  Add more files to
;; lisp.d/ as you like (one per concern reads best); they need no
;; `provide'.
;;
;; After updating the configuration (git pull), compare this file with
;; the template and take what is new: M-x boot-user-file-diff.
;; M-x boot-user-file-edit visits it, and M-x boot-reload lisp.d/user
;; applies it again without a restart.
;;
;; What loads at all is decided earlier, in ~/.personal.el, before the
;; modules: `boot-disabled-modules', `boot-disabled-packages' and
;; `boot-enabled-modules' (the optional modules).  See personal-example.el.

;;; Code:

;;;; Holy mode muscle memory (crux)

;; Smarter versions of everyday keys.  Delete this form for Emacs's own
;; behavior of each key; it stays out of the way of the Evil module.
;;
;;   C-g                  quit: close the minibuffer, deactivate the region
;;   C-a                  first non-blank character, then the line's start
;;   C-o                  open a new line below, indented, and go there
;;   C-<tab>, C-x C-o     the other window, or the last buffer when alone
;;   C-c d / C-c D        duplicate the line or region / and comment it
;;   C-c k, C-c C-k       kill the whole line
(use-package crux
  :ensure t
  :defer t
  :unless (boot-loaded-p 'init-evil)
  :bind (("C-g"     . crux-keyboard-quit-dwim)
         ("C-a"     . crux-move-beginning-of-line)
         ("C-o"     . crux-smart-open-line)
         ("C-<tab>" . crux-other-window-or-switch-buffer)
         ("C-x C-o" . crux-other-window-or-switch-buffer)
         ("C-c C-o" . crux-other-window-or-switch-buffer)
         ("C-c d"   . crux-duplicate-current-line-or-region)
         ("C-c D"   . crux-duplicate-and-comment-current-line-or-region)
         ("C-c k"   . crux-kill-whole-line)
         ("C-c C-k" . crux-kill-whole-line)))

;;;; Look

;; The knobs, each with the value EaaLM gives it.  Uncomment a line and
;; change it, then restart, or M-x boot-reload lisp.d/user to see it at once.

;; (setq themeit/font "Aporetic Sans Mono")  ; code, and everything else
;; (setq themeit/font-size 120)              ; in 1/10 pt: 120 is 12 pt
;; (setq themeit/prose-font "Aporetic Sans") ; Org, Markdown, mail, text
;; (setq themeit/line-numbers nil)           ; in code: t, 'relative or 'visual
;; (setq themeit/hl-line t)                  ; highlight the current line
;; (setq themeit/blink-cursor t)
;; (setq themeit/alpha-background nil)       ; see-through: 0 to 100 (opaque)
;; (setq themeit/minimal-ui t)               ; no menu, tool or scroll bar
;; (setq themeit/context-menu nil)           ; a menu on the right mouse button
;; (setq themeit/frame-size t)               ; start at the size below
;; (setq themeit/frame-width 150)            ; columns
;; (setq themeit/frame-height 40)            ; lines
;; (setq themeit/silent-bell t)
;; (setq themeit/scroll-step 1)              ; lines to scroll at the edge
;; (setq themeit/kill-scratch t)             ; no *scratch* after startup
;; (setq themeit/scratch-mode 'fundamental-mode)

;; Puts the knobs you changed in place; keep it below them.
(when (fboundp 'themeit/apply)
  (themeit/apply))

;; The themes, dark and light, that F8 switches between.  Any theme will
;; do: an Ef theme (M-x ef-themes-select tries them), one that comes with
;; Emacs, or one from a package you add below.
;; (setq eaalm-theme-dark 'modus-vivendi
;;       eaalm-theme-light 'modus-operandi)
;; (eaalm-theme-load eaalm-theme-dark)

;; The cursor (box, bar, hbar) and the space between lines:
;; (setq-default cursor-type 'box
;;               line-spacing nil)

;;;; Keys

;; Your own bindings win over the modules'.  For example:
;; (keymap-global-set "C-c w" #'whitespace-mode)
;; (keymap-global-set "<f9>" #'recompile)

;;;; Packages

;; A package of your own, installed by Elpaca:
;; (use-package vterm         ; needs libvterm on the system
;;   :ensure t
;;   :defer t)

;; Change a module's package after the fact: a form with `:ensure nil'
;; adds to what the module set up.
;; (use-package magit
;;   :ensure nil
;;   :defer t
;;   :custom
;;   (magit-display-buffer-function #'magit-display-buffer-same-window-except-diff-v1))

;;; user.el ends here
