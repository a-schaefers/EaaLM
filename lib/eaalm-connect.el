;;; eaalm-connect.el --- Connect EaaLM to Workbench in one command  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: tools, convenience
;; URL: https://github.com/a-schaefers/EaaLM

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
;;   3. Claude Code knows emacs-os-mcp (`claude mcp add' otherwise).
;;   4. The commander's agent token is in ~/.authinfo (made with
;;      `wb server token add' otherwise; it is never shown).
;;   5. The orchestrator runs in tmux, and the commander opens.
;;
;; The report goes to the *eaalm-connect* buffer.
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
  "Add a line for a step to the report: STATUS (ok, done, todo) and TEXT."
  (with-current-buffer (get-buffer-create eaalm-connect--buffer-name)
    (let ((inhibit-read-only t))
      (goto-char (point-max))
      (insert (pcase status
                ('ok   (propertize "  ok    " 'face 'success))
                ('done (propertize "  done  " 'face 'success))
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

(defun eaalm-connect--claude-knows-mcp-p ()
  "Return t if Claude Code has emacs-os-mcp among its user MCP servers.
This reads Claude Code's config file rather than asking `claude mcp get',
which checks the server's health: the server is this Emacs, busy waiting
for the answer, so the check would hang until it times out."
  (let ((file (expand-file-name eaalm-connect-claude-config-file)))
    (and (file-readable-p file)
         (let ((config (with-temp-buffer
                         (insert-file-contents file)
                         (json-parse-buffer :object-type 'alist))))
           (and (assq (intern emacs-os-mcp-server-name)
                      (alist-get 'mcpServers config))
                t)))))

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
  "Run emacs-os-mcp's `claude mcp add' command; return t if it worked."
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
  "Check Claude Code's emacs-os-mcp entry, offering to add it; return t if set."
  (cond
   ((eaalm-connect--claude-knows-mcp-p)
    (eaalm-connect--report 'ok "Claude Code knows emacs-os-mcp")
    t)
   ((and (y-or-n-p "Claude Code does not know emacs-os-mcp.  Add it (claude mcp add)? ")
         (eaalm-connect--add-mcp-to-claude))
    (eaalm-connect--report 'done "Added emacs-os-mcp to Claude Code (claude mcp add)")
    t)
   (t (eaalm-connect--report 'todo "Claude Code does not know emacs-os-mcp: M-x emacs-os-mcp-claude-code-setup copies the command")
      nil)))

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
    (eaalm-connect--report 'todo "Stopped here; run M-x eaalm-connect again once it is done")))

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
