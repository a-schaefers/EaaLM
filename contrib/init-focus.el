;;; init-focus.el --- Distraction-free writing -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Only the text: a column in the middle of the window, lines that wrap
;; at words, and no mode line, header line or line numbers.
;;
;;   C-c z          in and out, for this buffer
;;   C-c { C-c }    a narrower or wider column; { and } go on
;;
;; Nothing has to be installed on the system.
;;
;; The column is `fill-column' wide, plus 2; `olivetti-body-width' sets
;; another width, in ~/.personal.el.

;;; Code:

(use-package olivetti
  :ensure t
  :bind (("C-c z" . olivetti-mode)
         :map olivetti-mode-map
         ;; Org's: make a table, and show what matches.
         ("C-c |" . nil)
         ("C-c \\" . nil))
  :preface
  (defvar-local eaalm-focus--state nil
    "What `eaalm-focus' hid in this buffer, for `buffer-local-restore-state'.")
  (defun eaalm-focus ()
    "Hide what is around the text while `olivetti-mode' is on."
    (cond ((not olivetti-mode)
           (buffer-local-restore-state eaalm-focus--state)
           (setq eaalm-focus--state nil))
          ((not eaalm-focus--state)        ; it can be turned on twice
           (setq eaalm-focus--state
                 (buffer-local-set-state mode-line-format nil
                                         header-line-format nil
                                         display-line-numbers nil)))))
  :hook (olivetti-mode . eaalm-focus)
  :config
  ;; themeit turned the fringes off and spacious-padding brought them
  ;; back, so this still says -1, an error when olivetti gives it to a
  ;; window.  nil is the width the frame has.
  (setq fringe-mode nil))

(provide 'init-focus)
;;; init-focus.el ends here
