;;; eaalm-connect.el --- Connect EaaLM to Workbench in one command  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: tools, convenience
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

;; `M-x eaalm-connect' joins this Emacs to Workbench, the steps of the
;; manual's "Connect Emacs to Workbench" in one command.  It checks each
;; step in turn, offers to do the ones it can (each asked first, since
;; they start a server or write your configuration), and stops at the
;; first it cannot do, saying what to do instead.  Running it again is
;; safe: a step already done is only checked.
;;
;; The steps:
;;
;;   1. wb, tmux and the orchestrator's program (claude) are on PATH.
;;   2. Workbench's chat listens (`wb server on' otherwise).
;;   3. Claude Code knows emacs-os-mcp, and its entry reads the token
;;      when it connects, or runs emacs-os-mcp's bridge to its unix
;;      socket, which reads it at each message (`claude mcp add-json'
;;      otherwise).  An entry that holds a copy of the token stops
;;      working at the next login, where emacs-os-mcp makes a new token
;;      for each login.
;;   4. The commander's agent token is in ~/.authinfo (made with
;;      `wb server token add' otherwise; it is never shown).
;;   5. The orchestrator runs in tmux, and the commander opens.
;;
;; The report goes to the *eaalm-connect* buffer.  At its end comes
;; what each part says of itself: emacs-os-mcp's own check, which also
;; asks the server (a program of its own, since the server is this
;; Emacs), the commander's check of its sandboxed conversations, and
;; Workbench's `wb profiles', which says which sandboxed agents can run.
;;
;; `eaalm-connect-hint' says in one message, at startup, when the
;; connection is not set up yet; it does nothing once it is.

;;; Code:

(require 'auth-source)
(require 'url-parse)

(defvar emacs-os-commander-url)
(defvar emacs-os-commander-token-login)
(defvar emacs-os-commander-directory)
(defvar emacs-os-commander-orchestrator-command)
(defvar emacs-os-mcp-server-name)
(defvar emacs-os-mcp-token-file)
(defvar emacs-os-mcp-port)
(declare-function emacs-os-commander-start-orchestrator "emacs-os-commander" ())
(declare-function emacs-os-commander "emacs-os-commander" ())
(declare-function emacs-os-mcp-claude-code-setup "emacs-os-mcp" ())

(defgroup eaalm-connect nil
  "Connect EaaLM to Workbench."
  :group 'tools
  :prefix "eaalm-connect-")

(defcustom eaalm-connect-authinfo-file "~/.authinfo"
  "File the commander's agent token is saved in."
  :type 'file)

(defcustom eaalm-connect-claude-config-file "~/.claude.json"
  "Claude Code's config file, where its user MCP servers are listed."
  :type 'file)

(defconst eaalm-connect--buffer-name "*eaalm-connect*"
  "Name of the buffer the report goes to.")

;;;; The report

(defun eaalm-connect--report (status text)
  "Add a line for a step to the report: STATUS and TEXT.
STATUS is ok, done, note (it works, but not for long) or todo."
  (with-current-buffer (get-buffer-create eaalm-connect--buffer-name)
    (let ((inhibit-read-only t))
      (goto-char (point-max))
      (insert (pcase status
                ('ok   (propertize "  ok    " 'face 'success))
                ('done (propertize "  done  " 'face 'success))
                ('note (propertize "  note  " 'face 'warning))
                (_     (propertize "  todo  " 'face 'warning)))
              text "\n"))))

(defun eaalm-connect--start-report ()
  "Empty the report buffer and show it."
  (with-current-buffer (get-buffer-create eaalm-connect--buffer-name)
    (let ((inhibit-read-only t))
      (erase-buffer)
      (insert (propertize "Connecting EaaLM to Workbench" 'face 'bold) "\n\n"))
    (special-mode))
  (display-buffer eaalm-connect--buffer-name))

;;;; Checks

(defun eaalm-connect--chat-address ()
  "Return (HOST . PORT) of Workbench's chat."
  (let ((url (url-generic-parse-url emacs-os-commander-url)))
    (cons (url-host url) (url-port url))))

(defun eaalm-connect--chat-listening-p ()
  "Return t if something accepts connections at Workbench's chat address."
  (let ((address (eaalm-connect--chat-address)))
    (condition-case nil
        (progn (delete-process
                (open-network-stream "eaalm-connect-probe" nil
                                     (car address) (cdr address)))
               t)
      (error nil))))

(defun eaalm-connect--bridge-p (entry)
  "Return t if ENTRY, a Claude Code MCP entry, runs emacs-os-mcp's bridge.
The bridge passes each message to the server's unix socket with the
token, which it reads from `emacs-os-mcp-token-file' at each one."
  (let ((command (alist-get 'command entry)))
    (and (equal (alist-get 'type entry) "stdio")
         (stringp command)
         (equal (file-name-nondirectory command) "emacs-os-mcp-bridge"))))

(defun eaalm-connect--claude-entry ()
  "Return how Claude Code's entry for emacs-os-mcp gets the token.
The value is nil when Claude Code has no such user MCP server, `reads'
when the entry reads the token each time it connects or runs
emacs-os-mcp's bridge to its unix socket (which reads it at each
message), `copy' when it holds a copy of the token, and `none' when it
sends no token.  Of the values only the bridge's command is looked at:
a copy of the token is a secret.

This reads Claude Code's config file rather than asking `claude mcp get',
which checks the server's health: the server is this Emacs, busy waiting
for the answer, so the check would hang until it times out."
  (let ((file (expand-file-name eaalm-connect-claude-config-file)))
    (when-let* (((file-readable-p file))
                (config (with-temp-buffer
                          (insert-file-contents file)
                          (json-parse-buffer :object-type 'alist)))
                (entry (assq (intern emacs-os-mcp-server-name)
                             (alist-get 'mcpServers config))))
      (cond ((assq 'Authorization (alist-get 'headers (cdr entry))) 'copy)
            ((assq 'headersHelper (cdr entry)) 'reads)
            ((eaalm-connect--bridge-p (cdr entry)) 'reads)
            (t 'none)))))

(defun eaalm-connect--token-lasts-p ()
  "Return t if emacs-os-mcp's token is the same after the next login.
It is not where the token file is in the runtime directory, which is
emptied at each logout: a copy of that token is soon worth nothing."
  (let ((runtime (getenv "XDG_RUNTIME_DIR")))
    (not (and runtime
              (file-in-directory-p (expand-file-name emacs-os-mcp-token-file)
                                   runtime)))))

(defun eaalm-connect--token-saved-p ()
  "Return t if auth-source has the commander's agent token."
  (let ((address (eaalm-connect--chat-address)))
    (and (auth-source-search :host (car address)
                             :port (number-to-string (cdr address))
                             :user emacs-os-commander-token-login
                             :max 1)
         t)))

;;;; Fixes

(defun eaalm-connect--token-from-output (output)
  "Return the agent token (wba-...) printed in OUTPUT, or nil."
  (when (string-match "wba-[A-Za-z0-9_-]+" output)
    (match-string 0 output)))

(defun eaalm-connect--authinfo-line (token)
  "Return the ~/.authinfo line that holds the commander's TOKEN."
  (let ((address (eaalm-connect--chat-address)))
    (format "machine %s port %d login %s password %s\n"
            (car address) (cdr address) emacs-os-commander-token-login token)))

(defun eaalm-connect--save-token (token)
  "Append the commander's TOKEN to `eaalm-connect-authinfo-file'.
A new file is made readable by you alone."
  (let ((file (expand-file-name eaalm-connect-authinfo-file)))
    (with-file-modes #o600
      (write-region (eaalm-connect--authinfo-line token) nil file t 'silent))
    (auth-source-forget-all-cached)))

(defun eaalm-connect--make-token ()
  "Make the commander's agent token with wb and save it; return t if saved."
  (with-temp-buffer
    (call-process "wb" nil t nil "server" "token" "add"
                  emacs-os-commander-token-login
                  "--repo" (expand-file-name emacs-os-commander-directory))
    (let ((token (eaalm-connect--token-from-output (buffer-string))))
      (when token
        (eaalm-connect--save-token token)
        t))))

(defun eaalm-connect--add-mcp-to-claude ()
  "Run emacs-os-mcp's command that sets Claude Code's entry; return t if it worked.
The command replaces an entry of the same name."
  (eql 0 (call-process-shell-command
          (let ((inhibit-message t))
            (emacs-os-mcp-claude-code-setup)))))

;;;; Steps

(defun eaalm-connect--programs ()
  "Check the programs; return t if all are on PATH."
  (let ((missing (seq-remove #'executable-find
                             (list "wb" "tmux"
                                   (car emacs-os-commander-orchestrator-command)))))
    (if missing
        (progn (eaalm-connect--report
                'todo (format "Not on PATH: %s (for Workbench, see the manual's Quick start, Workbench first)"
                              (string-join missing ", ")))
               nil)
      (eaalm-connect--report 'ok "wb, tmux and the orchestrator's program are on PATH")
      t)))

(defun eaalm-connect--chat ()
  "Check Workbench's chat, offering to start it; return t if it listens."
  (cond
   ((eaalm-connect--chat-listening-p)
    (eaalm-connect--report 'ok (format "Workbench's chat listens at %s" emacs-os-commander-url))
    t)
   ((and (y-or-n-p "Workbench's chat is not running.  Start it (wb server on)? ")
         (eql 0 (call-process "wb" nil nil nil "server" "on"))
         (eaalm-connect--chat-listening-p))
    (eaalm-connect--report 'done "Started Workbench's chat (wb server on)")
    t)
   (t (eaalm-connect--report 'todo "Workbench's chat does not listen: run wb server on")
      nil)))

(defun eaalm-connect--mcp ()
  "Check Claude Code's emacs-os-mcp entry, offering to set it; return t if set.
An entry that holds a copy of a token made new at each login still
works today: that is worth a note and an offer, and it is no failure."
  (let ((entry (eaalm-connect--claude-entry)))
    (cond
     ((or (eq entry 'reads)
          (and (eq entry 'copy) (eaalm-connect--token-lasts-p)))
      (eaalm-connect--report 'ok "Claude Code knows emacs-os-mcp")
      t)
     ((eq entry 'copy)
      (if (and (y-or-n-p "Claude Code's entry holds a copy of the token, \
which works until the next login.  Replace it? ")
               (eaalm-connect--add-mcp-to-claude))
          (eaalm-connect--report 'done "Claude Code now reads the token when it connects; in a running session, /mcp reconnects")
        (eaalm-connect--report 'note "Claude Code's entry holds a copy of the token, which works until the next login: M-x emacs-os-mcp-claude-code-setup copies the command that replaces it"))
      t)
     ((and (y-or-n-p (if entry
                         "Claude Code's entry for emacs-os-mcp sends no token.  Replace it? "
                       "Claude Code does not know emacs-os-mcp.  Add it? "))
           (eaalm-connect--add-mcp-to-claude))
      (eaalm-connect--report 'done "Added emacs-os-mcp to Claude Code")
      t)
     (t (eaalm-connect--report 'todo "Claude Code does not know emacs-os-mcp: M-x emacs-os-mcp-claude-code-setup copies the command")
        nil))))

(defun eaalm-connect--token ()
  "Check the commander's agent token, offering to make it; return t if saved."
  (cond
   ((eaalm-connect--token-saved-p)
    (eaalm-connect--report 'ok "The commander's agent token is saved")
    t)
   ((and (y-or-n-p (format "Make the commander's agent token and save it in %s? "
                           eaalm-connect-authinfo-file))
         (eaalm-connect--make-token))
    (eaalm-connect--report 'done (format "Made the commander's agent token and saved it in %s"
                                         eaalm-connect-authinfo-file))
    t)
   (t (eaalm-connect--report 'todo "No agent token for the commander: see Commander setup in the manual")
      nil)))

(defun eaalm-connect--orchestrator ()
  "Start the orchestrator and open the commander; return t if it runs."
  (let ((note (emacs-os-commander-start-orchestrator)))
    (if (string-match-p "\\`\\(Started\\|Already running\\)" note)
        (progn (eaalm-connect--report 'ok note)
               (emacs-os-commander)
               t)
      (eaalm-connect--report 'todo note)
      nil)))

;;;; What each part says of itself

(defun eaalm-connect--verify-program ()
  "Return the program with which emacs-os-mcp checks its own setup, or nil.
It is beside the package's source, and an older emacs-os-mcp has none."
  ;; The .el, which in a package's build is a link into its source.
  (when-let* ((library (locate-library "emacs-os-mcp.el"))
              (program (expand-file-name
                        "tools/emacs-os-mcp-verify"
                        (file-name-directory (file-truename library))))
              ((file-executable-p program)))
    program))

(defun eaalm-connect--verified (process _event)
  "Add what PROCESS, emacs-os-mcp's own check, said to the report."
  (unless (process-live-p process)
    (let ((lines (with-current-buffer (process-buffer process)
                   (split-string (buffer-string) "\n" t))))
      (kill-buffer (process-buffer process))
      (dolist (line lines)
        (eaalm-connect--report (if (string-match-p ": ok\\(?::\\|\\'\\)" line)
                                   'ok
                                 'todo)
                               (concat "emacs-os-mcp, " line))))))

(defun eaalm-connect--ask-emacs-os-mcp ()
  "Run emacs-os-mcp's own check; its lines go to the report when it ends.
It asks the server, which is this Emacs, so it must not be waited for."
  (when-let* ((program (eaalm-connect--verify-program)))
    (make-process :name "eaalm-connect-verify"
                  :buffer (generate-new-buffer " *eaalm-connect-verify*")
                  :command (list program
                                 "--port" (number-to-string emacs-os-mcp-port)
                                 "--name" emacs-os-mcp-server-name
                                 "--claude-config"
                                 (expand-file-name
                                  eaalm-connect-claude-config-file))
                  :connection-type 'pipe
                  :noquery t
                  :sentinel #'eaalm-connect--verified)))

(defun eaalm-connect--ask-commander ()
  "Add what the commander says of its sandboxed conversations to the report.
An older commander has no such check, and is said to be one."
  (if (fboundp 'emacs-os-commander-verify-lines)
      (dolist (line (emacs-os-commander-verify-lines))
        (eaalm-connect--report (if (string-prefix-p "ok:" line) 'ok 'todo)
                               (concat "commander, " line)))
    (eaalm-connect--report
     'note "commander, too old for sandboxed conversations: M-x eaalm-update")))

(defun eaalm-connect--profiles-lines (status output)
  "Return the report's lines for `wb profiles --json': (STATUS TEXT)...
STATUS is the program's exit status, 1 when a profile cannot run, and
OUTPUT what it printed.  A Workbench without the command prints none."
  (let ((rows (condition-case nil
                  (list (json-parse-string output :object-type 'alist
                                           :array-type 'list
                                           :false-object nil))
                (error nil))))
    (cond
     ((not rows)
      (list (list 'note (format (concat "Workbench, too old for sandbox"
                                        " profiles (wb profiles exited %d):"
                                        " wb update")
                                status))))
     ((null (car rows))
      (list (list 'note (concat "Workbench, no sandbox profile yet:"
                                " wb profiles add browse --server emacs-browse"
                                " --model any"))))
     (t
      (mapcar (lambda (row)
                (let-alist row
                  (list (if .ok 'ok 'todo)
                        (format "Workbench, %s: %s" .profile
                                (if .ok "ok" (concat "cannot run: " .why))))))
              (car rows))))))

(defun eaalm-connect--profiled (process _event)
  "Add what PROCESS, Workbench's `wb profiles', said to the report."
  (unless (process-live-p process)
    (let ((output (with-current-buffer (process-buffer process)
                    (buffer-string))))
      (kill-buffer (process-buffer process))
      (pcase-dolist (`(,status ,text)
                     (eaalm-connect--profiles-lines
                      (process-exit-status process) output))
        (eaalm-connect--report status text)))))

(defun eaalm-connect--ask-workbench ()
  "Run `wb profiles --json'; its lines go to the report when it ends."
  (when (executable-find "wb")
    (make-process :name "eaalm-connect-profiles"
                  :buffer (generate-new-buffer " *eaalm-connect-profiles*")
                  :command '("wb" "profiles" "--json")
                  :connection-type 'pipe
                  :stderr (get-buffer-create " *eaalm-connect-profiles-err*")
                  :noquery t
                  :sentinel #'eaalm-connect--profiled)))

;;;; Commands

;;;###autoload
(defun eaalm-connect ()
  "Connect this Emacs to Workbench, doing each missing step after asking.
The report goes to the *eaalm-connect* buffer.  Running it again only
checks the steps already done."
  (interactive)
  (require 'emacs-os-commander)
  (require 'emacs-os-mcp)
  (eaalm-connect--start-report)
  (if (and (eaalm-connect--programs)
           (eaalm-connect--chat)
           (eaalm-connect--mcp)
           (eaalm-connect--token)
           (eaalm-connect--orchestrator))
      (eaalm-connect--report 'ok "Connected: type what you want at the commander's prompt")
    (eaalm-connect--report 'todo "Stopped here; run M-x eaalm-connect again once it is done"))
  (eaalm-connect--ask-emacs-os-mcp)
  (eaalm-connect--ask-commander)
  (eaalm-connect--ask-workbench))

;;;###autoload
(defun eaalm-connect-hint ()
  "Say in one message how to connect to Workbench, unless it is set up.
For `emacs-startup-hook'."
  (unless noninteractive
    (cond
     ((not (executable-find "wb"))
      (message "EaaLM: no Workbench yet; the manual's Quick start (F1) sets it up"))
     ((and (require 'emacs-os-commander nil t)
           (not (eaalm-connect--token-saved-p)))
      (message "EaaLM: not connected to Workbench yet; M-x eaalm-connect does it")))))

(provide 'eaalm-connect)
;;; eaalm-connect.el ends here
