;;; eaalm-defaults.el --- EaaLM's defaults that you may switch off  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: convenience
;; URL: https://github.com/emacs-os/EaaLM

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; EaaLM makes some choices that not everyone likes: which key searches,
;; what happens to spaces at the end of a line, brackets that close
;; themselves.  Each such choice is a named default here, on unless the
;; personal file switches it off:
;;
;;   (setq eaalm-disabled-defaults '(consult-search electric-pair))
;;
;; A few are off unless the personal file switches them on (an entry
;; marked `off'), such as the house style of indentation:
;;
;;   (setq eaalm-enabled-defaults '(house-style))
;;
;; M-x eaalm-defaults lists them, each with what it does and whether it
;; is on.  Switching one off leaves its package configured and the keys
;; it would take at Emacs's own.
;;
;; A module asks with (eaalm-default-p 'NAME), which signals an error for
;; a name that is not in `eaalm-defaults', so a misspelled one in the code
;; fails loudly.  A misspelled name in the personal file gets a warning
;; once Emacs is up.  A contrib module adds its own with `add-to-list'.

;;; Code:

(require 'seq)

(defvar eaalm-defaults
  '((consult-search
     "C-s and C-r search the buffer with consult-line, not isearch (still on C-M-s, C-M-r)")
    (structural-keys
     "Paredit's keys in tree-sitter code: C-M-n, C-M-p, M-(, M-\", M-s (splice), M-r (raise)")
    (electric-pair
     "A bracket or quote you type gets its closing one (electric-pair-mode)")
    (trailing-whitespace
     "Saving code deletes spaces at line ends and blank lines at the end")
    (tab-bar-clock
     "The date and time at the right of the tab bar")
    (f1-manual
     "F1 opens EaaLM's manual (Emacs's help stays on C-h)")
    (paredit-lisp
     "Paredit in Emacs Lisp, Common Lisp, IELM and M-:")
    (contrib-hints
     "Opening a file names the contrib module it needs, when that is off")
    (house-style
     "Indentation as the agent writes it, in every language (F6 switches it)"
     off))
  "EaaLM's named defaults: (NAME DESCRIPTION) or (NAME DESCRIPTION off).
Each is on unless NAME is in `eaalm-disabled-defaults'; one marked
`off' is off unless NAME is in `eaalm-enabled-defaults'.")

(defvar eaalm-disabled-defaults nil
  "The names of the defaults in `eaalm-defaults' to switch off.
For the personal file.  A change takes effect at the next start.")

(defvar eaalm-enabled-defaults nil
  "The names of the defaults in `eaalm-defaults' marked `off' to switch on.
For the personal file.  A change takes effect at the next start.")

(defun eaalm-defaults--opt-in-p (entry)
  "Return t if ENTRY, of `eaalm-defaults', is off unless switched on."
  (eq (nth 2 entry) 'off))

(defun eaalm-default-p (name)
  "Return t if the default NAME is on.
Signal an error if NAME is not in `eaalm-defaults'."
  (let ((entry (or (assq name eaalm-defaults)
                   (error "No such default: %s" name))))
    (if (eaalm-defaults--opt-in-p entry)
        (and (memq name eaalm-enabled-defaults) t)
      (not (memq name eaalm-disabled-defaults)))))

(defun eaalm-defaults--warn-unknown (list names)
  "Warn about NAMES, the value of the variable LIST, that are no default."
  (when-let* ((unknown (seq-remove (lambda (name) (assq name eaalm-defaults))
                                   names)))
    (display-warning 'eaalm-defaults
                     (format "No such default in %s: %s (M-x eaalm-defaults lists them)"
                             list (mapconcat #'symbol-name unknown ", ")))))

(defun eaalm-defaults-check ()
  "Warn about names in the personal file's lists that are no default.
Those are `eaalm-disabled-defaults' and `eaalm-enabled-defaults'.
For `emacs-startup-hook'."
  (eaalm-defaults--warn-unknown 'eaalm-disabled-defaults
                                eaalm-disabled-defaults)
  (eaalm-defaults--warn-unknown 'eaalm-enabled-defaults
                                eaalm-enabled-defaults))

(defun eaalm-defaults ()
  "Show EaaLM's named defaults, each with whether it is on."
  (interactive)
  (with-help-window "*EaaLM defaults*"
    (princ "EaaLM's defaults.  To switch one off, add its name to\n")
    (princ "`eaalm-disabled-defaults' in your personal file.  Those marked\n")
    (princ "\"(off by default)\" are off until you add the name to\n")
    (princ "`eaalm-enabled-defaults' instead.  Then restart.\n\n")
    (dolist (entry eaalm-defaults)
      (princ (format "%-4s %-20s %s%s\n"
                     (if (eaalm-default-p (car entry)) "on" "off")
                     (car entry) (cadr entry)
                     (if (eaalm-defaults--opt-in-p entry)
                         " (off by default)"
                       ""))))))

(provide 'eaalm-defaults)
;;; eaalm-defaults.el ends here
