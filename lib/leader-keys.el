;;; leader-keys.el --- One table of keys for every leader  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: convenience
;; URL: https://github.com/a-schaefers/EaaLM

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

;; `leader-keys' is what a leader key offers: SPC in the Evil module, M-m
;; in the leader module.  Both read it here, so the two menus are the same
;; one.  Loading this binds nothing.
;;
;; A command that is not defined, because its module or package is turned
;; off, is left out of the menu.

;;; Code:

(defvar leader-keys
  '((" " execute-extended-command)
    ("f" "files")
    ("ff" find-file) ("fr" consult-recent-file) ("fs" save-buffer)
    ("fd" dired-jump) ("fe" ediff-files)
    ("b" "buffers")
    ("bb" consult-buffer) ("bk" kill-current-buffer) ("bi" ibuffer)
    ("p" "project")
    ("pp" project-switch-project) ("pf" project-find-file)
    ("ps" consult-ripgrep) ("pd" project-dired) ("pc" project-compile)
    ("s" "search")
    ("ss" consult-line) ("sp" consult-ripgrep)
    ("w" "windows")
    ("ww" other-window) ("wv" split-window-right)
    ("ws" split-window-below) ("wd" delete-window)
    ("wo" delete-other-windows)
    ("g" "git")
    ("gg" magit-status) ("gb" magit-blame)
    ("t" "terminal")
    ("tt" eaalm-terminal) ("ts" better-shell-for-current-dir)
    ("c" "code")
    ("cc" compile) ("cd" eaalm-debug) ("cb" eaalm-debug-breakpoint)
    ("a" "apps")
    ("aa" emacs-os-commander-toggle) ("am" menu-bar-read-mail) ("ai" rcirc)
    ("aw" eww) ("ab" embr-browse) ("as" jellyfin-browse-songs)
    ("h" "help")
    ("hh" eaalm-readme) ("hf" describe-function) ("hv" describe-variable)
    ("hk" describe-key)
    ("e" "Emacs")
    ("eu" boot-user-file-edit) ("ed" boot-user-file-diff)
    ("ep" eaalm-edit-personal-file) ("er" boot-reload)
    ("q" "quit")
    ("qq" save-buffers-kill-terminal))
  "The keys after a leader: (KEYS COMMAND) or (PREFIX \"its name\").
A prefix comes before the keys that start with it.")

(defun leader-keys-names (keys)
  "Return KEYS, a string of characters, as `kbd' key names."
  (mapconcat (lambda (char) (if (eq char ?\s) "SPC" (char-to-string char)))
             keys " "))

(defun leader-keys-available ()
  "Return the elements of `leader-keys' without the undefined commands."
  (seq-filter (lambda (entry)
                (or (stringp (cadr entry)) (commandp (cadr entry))))
              leader-keys))

(defun leader-keys-map ()
  "Return a new keymap of `leader-keys', its prefixes named for which-key."
  (let ((map (make-sparse-keymap)))
    (pcase-dolist (`(,keys ,target) (leader-keys-available))
      (keymap-set map (leader-keys-names keys)
                  (if (stringp target)
                      (cons target (make-sparse-keymap))
                    target)))
    map))

(provide 'leader-keys)
;;; leader-keys.el ends here
