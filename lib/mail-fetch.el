;;; mail-fetch.el --- Fetch mail with outside programs, now or on a timer  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: mail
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

;; Mail kept on your own disk is fetched by programs of its own: mbsync
;; for IMAP, mpop for POP, then notmuch to index what came.  This runs
;; them, one after the other, without blocking Emacs.
;;
;;   M-x mail-fetch        fetch now
;;   M-x mail-fetch-mode   fetch every `mail-fetch-interval' seconds
;;
;; `mail-fetch-commands' says which programs.  The first that fails stops
;; the rest, and what it said is in the buffer *mail-fetch*.  A fetch
;; never starts while the last one runs.
;;
;; Loading this file changes nothing; the commands do.

;;; Code:

(defgroup mail-fetch nil
  "Fetch mail with outside programs, now or on a timer."
  :group 'mail
  :prefix "mail-fetch-")

(defcustom mail-fetch-commands '(("mbsync" "-a") ("notmuch" "new"))
  "The programs that fetch mail, each a list: the program and its arguments.
They run one after the other, and the first that fails stops the rest.
For POP, use mpop instead of mbsync, with \"keep on\" in ~/.mpoprc if
the mail is to stay on the server: (\"mpop\" \"-a\")."
  :type '(repeat (repeat string)))

(defcustom mail-fetch-interval 300
  "Seconds between two fetches, while `mail-fetch-mode' is on."
  :type 'natnum)

(defcustom mail-fetch-done-hook nil
  "Hook run after a fetch in which every program succeeded.
It runs after timed fetches as well: count the new mail, refresh a
list of messages."
  :type 'hook)

(defconst mail-fetch--buffer-name "*mail-fetch*"
  "Name of the buffer with what the programs said.")

(defvar mail-fetch--process nil
  "The process of the fetch that runs, or nil.")

(defvar mail-fetch--timer nil
  "The timer of `mail-fetch-mode', or nil.")

(defun mail-fetch--running-p ()
  "Return t if a fetch runs now."
  (and mail-fetch--process (process-live-p mail-fetch--process) t))

(defun mail-fetch--run (commands quiet)
  "Run the first of COMMANDS, and the rest after it if it succeeds.
QUIET non-nil means say nothing unless one fails."
  (if (null commands)
      (progn (setq mail-fetch--process nil)
             (unless quiet (message "Fetching mail...done"))
             (run-hooks 'mail-fetch-done-hook))
    (let ((buffer (get-buffer-create mail-fetch--buffer-name)))
      (with-current-buffer buffer
        (goto-char (point-max))
        (insert (format "\n$ %s\n" (mapconcat #'identity (car commands) " "))))
      (setq mail-fetch--process
            (condition-case err
                (make-process
                 :name "mail-fetch"
                 :buffer buffer
                 :command (car commands)
                 :connection-type 'pipe
                 :noquery t
                 :sentinel
                 (lambda (process _event)
                   (unless (process-live-p process)
                     (if (zerop (process-exit-status process))
                         (mail-fetch--run (cdr commands) quiet)
                       (setq mail-fetch--process nil)
                       (mail-fetch--failed (car commands))))))
              (file-error
               (with-current-buffer buffer
                 (insert (error-message-string err) "\n"))
               (mail-fetch--failed (car commands))
               nil))))))

(defun mail-fetch--failed (command)
  "Say that COMMAND failed, and where to read why."
  (message "Fetching mail...failed: %s (see %s)"
           (car command) mail-fetch--buffer-name))

(defun mail-fetch--from-timer ()
  "Fetch, quietly, unless a fetch runs already."
  (unless (mail-fetch--running-p)
    (mail-fetch--run mail-fetch-commands t)))

;;;###autoload
(defun mail-fetch ()
  "Fetch mail now with the programs of `mail-fetch-commands'."
  (interactive)
  (if (mail-fetch--running-p)
      (message "Fetching mail already")
    (message "Fetching mail...")
    (mail-fetch--run mail-fetch-commands nil)))

;;;###autoload
(define-minor-mode mail-fetch-mode
  "Fetch mail every `mail-fetch-interval' seconds, quietly.
A fetch says something only when one of its programs fails."
  :global t
  :group 'mail-fetch
  (when mail-fetch--timer
    (cancel-timer mail-fetch--timer)
    (setq mail-fetch--timer nil))
  (when mail-fetch-mode
    (setq mail-fetch--timer
          (run-with-timer 0 mail-fetch-interval #'mail-fetch--from-timer))))

(provide 'mail-fetch)
;;; mail-fetch.el ends here
