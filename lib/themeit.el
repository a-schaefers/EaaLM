;;; themeit.el --- Declarative Emacs UI configuration -*- lexical-binding: t; no-byte-compile: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Permission is hereby granted, free of charge, to any person obtaining a copy
;; of this software and associated documentation files (the "Software"), to deal
;; in the Software without restriction, including without limitation the rights
;; to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
;; copies of the Software, and to permit persons to whom the Software is
;; furnished to do so, subject to the following conditions:

;; The above copyright notice and this permission notice shall be included in all
;; copies or substantial portions of the Software.

;; THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
;; IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
;; FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
;; AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
;; LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
;; OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
;; SOFTWARE.

;;; Commentary:
;;
;; Example
;; (use-package themeit
;;   :load-path "lib"
;;   :ensure nil
;;   :demand t
;;   :init
;;   (setq themeit/font "Aporetic Sans Mono"
;;         themeit/font-size 130
;;         themeit/prose-font "Aporetic Sans"
;;         themeit/theme-builtin nil
;;         ;; themeit/theme 'modus-operandi
;;         themeit/alpha-background 95
;;         themeit/startup-screen nil
;;         themeit/kill-scratch t
;;         themeit/line-numbers nil
;;         themeit/hl-line t
;;         themeit/blink-cursor t
;;         themeit/context-menu nil
;;         themeit/minimal-ui t
;;         themeit/frame-size t
;;         themeit/frame-width 150
;;         themeit/frame-height 40
;;         themeit/scratch-mode 'fundamental-mode
;;         themeit/silent-bell t
;;         themeit/scroll-step 1))
;;
;; Loading this applies the variables.  To change one later, set it and call
;; `themeit/apply', which acts only on what changed since the last time:
;;
;; (setq themeit/font-size 140)
;; (themeit/apply)

;;; Code:

;; Defaults
(defvar themeit/font "Source Code Pro"
  "Font family name. Falls back to Monospace if unavailable.")
(defvar themeit/font-size 150
  "Font height (e.g. 150 = 15pt).")
(defvar themeit/prose-font nil
  "Proportional font family, for prose.  Nil leaves Emacs's own.")
(defvar themeit/context-menu nil
  "When non-nil, enable right-click context menu.")
(defvar themeit/startup-screen t
  "When non-nil, show the startup screen.")
(defvar themeit/kill-scratch t
  "When non-nil, kill the *scratch* buffer on startup.")
(defvar themeit/alpha-background 95
  "Frame background opacity (0-100). Nil to disable.")
(defvar themeit/line-numbers t
  "Enable line numbers in prog-mode. t for absolute, 'relative or 'visual.")
(defvar themeit/theme-builtin t
  "When non-nil, load the builtin theme specified by `themeit/theme'.")
(defvar themeit/theme 'modus-operandi
  "Builtin theme to load on startup.")
(defvar themeit/hl-line t
  "When non-nil, highlight the current line.")
(defvar themeit/blink-cursor t
  "When non-nil, enable cursor blinking.")
(defvar themeit/minimal-ui nil
  "When non-nil, disable scroll-bar, fringe, menu-bar, tool-bar, and tooltips.")
(defvar themeit/frame-size nil
  "When non-nil, set initial frame dimensions via `themeit/frame-width' and `themeit/frame-height'.")
(defvar themeit/frame-width 150
  "Initial frame width in columns. Only used when `themeit/frame-size' is non-nil.")
(defvar themeit/frame-height 40
  "Initial frame height in lines. Only used when `themeit/frame-size' is non-nil.")
(defvar themeit/scratch-mode 'lisp-interaction-mode
  "Major mode for the *scratch* buffer.")
(defvar themeit/silent-bell t
  "When non-nil, silence the audible bell.")
(defvar themeit/scroll-step 1
  "Lines to scroll when point moves off-screen. Nil to disable.")

;; Applying

(defvar themeit--applied nil
  "Alist of (FUNCTION . VALUES): what `themeit/apply' last applied.
Nil until everything has been applied once.  Until then a knob that is
off leaves Emacs as it is; afterwards it undoes what it did when on.")

(defconst themeit--knobs
  '((themeit--context-menu themeit/context-menu)
    (themeit--startup-screen themeit/startup-screen)
    (themeit--alpha-background themeit/alpha-background)
    (themeit--line-numbers themeit/line-numbers)
    (themeit--theme themeit/theme-builtin themeit/theme)
    (themeit--hl-line themeit/hl-line)
    (themeit--blink-cursor themeit/blink-cursor)
    (themeit--minimal-ui themeit/minimal-ui)
    (themeit--frame-size themeit/frame-size
                         themeit/frame-width themeit/frame-height)
    (themeit--scratch-mode themeit/scratch-mode)
    (themeit--silent-bell themeit/silent-bell)
    (themeit--scroll-step themeit/scroll-step)
    (themeit/set-fonts themeit/font themeit/font-size themeit/prose-font))
  "Alist of (FUNCTION . VARIABLES): FUNCTION applies VARIABLES.
`themeit/kill-scratch' is not here: it is read once, after startup.")

(defun themeit/set-fonts (&rest _)
  "Set the default, fixed-pitch and variable-pitch fonts.
A theme may recompute these faces, so this can go on
`enable-theme-functions'."
  (when (find-font (font-spec :name themeit/font))
    (set-face-attribute 'default nil
                        :family themeit/font :height themeit/font-size))
  (set-face-attribute 'fixed-pitch nil :family themeit/font)
  (when themeit/prose-font
    (set-face-attribute 'variable-pitch nil :family themeit/prose-font)))

(defun themeit--context-menu ()
  "Apply `themeit/context-menu'."
  (context-menu-mode (if themeit/context-menu 1 -1)))

(defun themeit--startup-screen ()
  "Apply `themeit/startup-screen'."
  (setq inhibit-startup-screen (not themeit/startup-screen)))

(defun themeit--alpha-background ()
  "Apply `themeit/alpha-background' to the frames, open and to come."
  (when (or themeit/alpha-background themeit--applied)
    (let ((alpha (or themeit/alpha-background 100)))
      (setf (alist-get 'alpha-background default-frame-alist) alpha)
      (dolist (frame (frame-list))
        (set-frame-parameter frame 'alpha-background alpha)))))

(defun themeit--line-numbers ()
  "Apply `themeit/line-numbers' to code buffers, open and to come."
  (when themeit/line-numbers
    (setq display-line-numbers-type themeit/line-numbers))
  (if themeit/line-numbers
      (add-hook 'prog-mode-hook #'display-line-numbers-mode)
    (remove-hook 'prog-mode-hook #'display-line-numbers-mode))
  (when themeit--applied
    (dolist (buffer (buffer-list))
      (with-current-buffer buffer
        (when (derived-mode-p 'prog-mode)
          (display-line-numbers-mode (if themeit/line-numbers 1 -1)))))))

(defun themeit--theme ()
  "Load `themeit/theme' if `themeit/theme-builtin' is non-nil."
  (when (and themeit/theme-builtin themeit/theme)
    (load-theme themeit/theme t)))

(defun themeit--hl-line ()
  "Apply `themeit/hl-line'."
  (global-hl-line-mode (if themeit/hl-line 1 -1)))

(defun themeit--blink-cursor ()
  "Apply `themeit/blink-cursor'."
  (blink-cursor-mode (if themeit/blink-cursor 1 -1)))

(defun themeit--minimal-ui ()
  "Apply `themeit/minimal-ui'."
  (when (or themeit/minimal-ui themeit--applied)
    ;; An Emacs built for the terminal only lacks some of these.
    (dolist (mode '(scroll-bar-mode menu-bar-mode tool-bar-mode tooltip-mode))
      (when (fboundp mode)
        (funcall mode (if themeit/minimal-ui -1 1))))
    (when (fboundp 'fringe-mode)
      (fringe-mode (if themeit/minimal-ui -1 nil)))))

(defun themeit--frame-size ()
  "Apply `themeit/frame-size' to the selected frame."
  ;; A terminal's frame has the terminal's size, and Emacs 32 signals an
  ;; error when asked to change it.
  (when (and themeit/frame-size (display-graphic-p))
    (set-frame-size nil themeit/frame-width themeit/frame-height)))

(defun themeit--scratch-mode ()
  "Apply `themeit/scratch-mode'."
  (setq initial-major-mode themeit/scratch-mode))

(defun themeit--silent-bell ()
  "Apply `themeit/silent-bell'."
  (when (or themeit/silent-bell themeit--applied)
    (setq ring-bell-function (and themeit/silent-bell #'ignore))))

(defun themeit--scroll-step ()
  "Apply `themeit/scroll-step'."
  (when (or themeit/scroll-step themeit--applied)
    (setq scroll-step (or themeit/scroll-step 0))))

(defun themeit--after-startup ()
  "Do what has to wait for the first window: the font and *scratch*."
  (unless (find-font (font-spec :name themeit/font))
    (set-face-attribute 'default nil
                        :family "Monospace" :height themeit/font-size)
    (message "%s unavailable, falling back to Monospace" themeit/font))
  (themeit/set-fonts)
  (when (and themeit/kill-scratch (get-buffer "*scratch*"))
    (kill-buffer "*scratch*")))

(defun themeit/apply ()
  "Put the themeit variables that changed since the last call in place.
What did not change is left alone, with whatever else has been done to
it since: a package may have brought the fringes back."
  (interactive)
  (let ((applied nil))
    (pcase-dolist (`(,function . ,variables) themeit--knobs)
      (let ((values (mapcar #'symbol-value variables))
            (before (assq function themeit--applied)))
        (unless (and before (equal values (cdr before)))
          (funcall function))
        (push (cons function values) applied)))
    (setq themeit--applied applied)))

(add-hook 'window-setup-hook #'themeit--after-startup)
(themeit/apply)

(provide 'themeit)
