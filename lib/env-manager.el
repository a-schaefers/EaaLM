;;; env-manager.el --- ENV/PATH management for Emacs -*- lexical-binding: t; no-byte-compile: t; -*-

;; Copyright (C) 2026 Adam Schaefers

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
;;
;; Example
;; (use-package env-manager
;;   :load-path "lib"
;;   :ensure nil
;;   :demand t
;;   :init
;;   (setq eaalm-env '((EDITOR . "emacsclient")
;;                  (VISUAL . "$EDITOR")
;;                  (PAGER  . "cat")))
;;   (setq eaalm-path-insert '("~/bin"))
;;   (setq eaalm-path-append '()))
;;

;;; Code:

(require 'subr-x)

(defvar eaalm-env nil
  "Alist of extra environment variables to set (SYMBOL|STRING . VALUE).")

(defvar eaalm-path-insert nil
  "List of directories to insert at the front of `exec-path`.")

(defvar eaalm-path-append nil
  "List of directories to append to the end of `exec-path`.")

(defun eaalm-apply-env-and-path ()
  "Apply ENV/PATH customization."

  ;; ENV
  (dolist (pair (and (boundp 'eaalm-env) eaalm-env))
    (let* ((var (if (symbolp (car pair)) (symbol-name (car pair)) (car pair)))
           (raw (cdr pair))
           (val (substitute-env-vars (if (stringp raw) raw (format "%s" raw)))))
      (setenv var val)))

  ;; PATH
  (dolist (item (and (boundp 'eaalm-path-insert) eaalm-path-insert))
    (add-to-list 'exec-path (expand-file-name item)))
  (dolist (item (and (boundp 'eaalm-path-append) eaalm-path-append))
    (add-to-list 'exec-path (expand-file-name item) t))

  (setenv "PATH" (string-trim-right (string-join exec-path ":") ":$")))

(eaalm-apply-env-and-path)

(provide 'env-manager)
