;;; init-evil.el --- Vim keys with Evil, optional -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Modal editing for those who come from Vim, Spacemacs or Doom.  This
;; module is optional: it loads when the setup question about keys is
;; answered Evil (M-x eaalm-setup), or when ~/.personal.el says
;;
;;   (setq eaalm-keys 'evil)
;;
;; and then a restart.  What it brings:
;;
;; - Evil, Vim's keys and states, with undo through Emacs's own
;;   `undo-redo' (u and C-r).  C-u stays Emacs's universal argument,
;;   which this configuration's keys rely on (C-u F5, C-u F7, C-u M-/);
;;   scroll up with C-b.  C-z switches between Vim and Emacs keys.
;; - evil-collection: Vim keys in Magit, Dired, help, the minibuffer, the
;;   shells and most other built-in and popular modes.
;; - evil-commentary (gc), evil-surround (ys, cs, ds; S in visual) and
;;   evil-matchit (% between tags and keywords, not only brackets).
;; - A leader key, SPC in normal, visual and motion states, in every
;;   buffer (Magit and Dired too), with which-key naming each prefix.
;;   SPC SPC is M-x.
;;
;;   SPC f  files     f find  r recent  s save  d Dired here  e ediff two
;;   SPC b  buffers   b switch  k kill  i ibuffer
;;   SPC p  project   p switch  f find file  s search  d Dired  c compile
;;   SPC s  search    s this buffer  p the project
;;   SPC w  windows   w other  v split right  s split below  d delete
;;                    o only this one
;;   SPC g  git       g Magit  b blame
;;   SPC t  terminal  t eat here  s a shell here
;;   SPC c  code      c compile (F5)  d debug (F7)  b breakpoint (F9)
;;   SPC a  apps      a the commander  m mail  i IRC  w eww  b embr  s songs
;;   SPC h  help      h this manual (F1)  f function  v variable  k key
;;   SPC e  Emacs     u your user file  d diff it with the template
;;                    p your personal file  r reload a module
;;   SPC q  quit      q quit Emacs
;;
;; Everything else keeps its Emacs key: F1 to F12, C-` for the commander,
;; C-c l for the code keys, M-/ for AI completion.  K is C-c C-d d, the
;; documentation for the symbol at point.  Buffers with keys of their own
;; (the embr browser, the Jellyfin galleries, mpv, Wanderlust, rcirc)
;; start in Emacs keys; C-z switches.  paredit stays on in Lisp buffers and works
;; in insert state.
;;
;; Your own leader keys go in lisp.d/, in the table the menu is made of
;; once init is done (the same as M-m's with init-leader), for example:
;;
;;   (with-eval-after-load 'leader-keys
;;     (add-to-list 'leader-keys '("o" "org") t)
;;     (add-to-list 'leader-keys '("oa" org-agenda) t))

;;; Code:

(use-package evil
  :ensure t
  :demand t
  :init
  ;; evil-collection sets the keys of other modes; Evil must leave them.
  (setq evil-want-keybinding nil
        evil-want-integration t
        evil-want-C-u-scroll nil
        evil-want-C-i-jump nil          ; TAB keeps indenting in a terminal
        evil-undo-system 'undo-redo
        evil-respect-visual-line-mode t
        evil-split-window-below t
        evil-vsplit-window-right t)
  :preface
  (defun eaalm-evil-lookup ()
    "Show the documentation for the symbol at point, as \\`C-c C-d d' does.
That is the language server's or the language's manual in a programming
buffer (`eaalm-doc-at-point'), and Emacs's own help in Lisp.  Where no
mode has that key, a man page, as in Evil."
    (let ((command (key-binding (kbd "C-c C-d d"))))
      (call-interactively (if (commandp command) command #'woman))))
  :config
  ;; Buffers whose keys are their own.
  (dolist (regexp '("\\`\\*embr" "\\`\\*Jellyfin" "\\`\\*mpv"))
    (add-to-list 'evil-buffer-regexps (cons regexp 'emacs)))
  ;; K is the documentation key of every language, C-c C-d d.
  (setq evil-lookup-func #'eaalm-evil-lookup)
  (evil-mode 1))

(use-package evil-collection
  :ensure t
  :demand t
  :after evil
  :config
  ;; K stays `evil-lookup' in Eglot's buffers and the others where
  ;; evil-collection gives it to the mode: C-c C-d d knows better.
  (add-to-list 'evil-collection-binding-overrides '(lookup-doc :enabled nil))
  (evil-collection-init))

(use-package evil-commentary
  :ensure t
  :demand t
  :after evil
  :config
  (evil-commentary-mode 1))

(use-package evil-surround
  :ensure t
  :demand t
  :after evil
  :config
  (global-evil-surround-mode 1))

(use-package evil-matchit
  :ensure t
  :demand t
  :after evil
  :config
  (global-evil-matchit-mode 1))

;; Wanderlust has no keys in evil-collection and many of its own: the
;; folders, the summary and the message start in Emacs state, as the embr
;; browser does.  Its modes are not made the usual way, so each needs its
;; own way in.  A draft is text, in Vim's keys.
;; Doom: email/wanderlust/config.el@e48c738:106-113
(use-package wl
  :ensure nil
  :defer t
  :config
  (add-hook 'wl-folder-mode-hook #'evil-emacs-state)
  (add-to-list 'evil-emacs-state-modes 'wl-summary-mode))

(use-package mime-view
  :ensure nil
  :defer t
  :config
  (add-hook 'mime-view-mode-hook #'evil-emacs-state))

;; What the leader key offers; the leader module has the same on M-m.
(use-package leader-keys
  :ensure nil
  :load-path "lib"
  :demand t)

;; The leader key, with which-key (built in) naming its prefixes.  SPC
;; lives in a keymap of its own that Evil puts before all the others (an
;; intercept map), so it is the leader in Magit, Dired, help, Info and
;; every other mode where evil-collection gives SPC a key of the mode's.
;; Doom does the same with general.el's override map.
;; Doom: doom/compat/+keybinds.el@8f3d0d4:122-171
(use-package which-key
  :ensure nil
  :demand t
  :after evil
  :preface
  (define-minor-mode eaalm-evil-leader-mode
    "Make SPC the leader key in every buffer, before the mode's own keys.
That is in normal, visual and motion states; the menu is `leader-keys'."
    :global t
    :keymap (make-sparse-keymap))
  (defun eaalm-evil-leader-setup ()
    "Bind `leader-keys' under SPC in every buffer, and name the prefixes."
    (evil-define-key* '(normal visual motion) eaalm-evil-leader-mode-map
                      (kbd "SPC") (cons "leader" (leader-keys-map)))
    (evil-make-intercept-map eaalm-evil-leader-mode-map)
    (eaalm-evil-leader-mode 1)
    (pcase-dolist (`(,keys ,target) (leader-keys-available))
      (when (stringp target)
        (which-key-add-key-based-replacements
          (concat "SPC " (leader-keys-names keys)) target))))
  ;; After init, so that what contrib modules and lisp.d add is in it.
  :hook (elpaca-after-init . eaalm-evil-leader-setup)
  :config
  (setq which-key-idle-delay 0.3)
  (which-key-mode 1))

(provide 'init-evil)
;;; init-evil.el ends here
