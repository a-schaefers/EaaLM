;;; eaalm-connect.el --- Connect EaaLM to Workbench in one command  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: tools, convenience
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

;; `M-x eaalm-connect' joins this Emacs to Workbench, the steps of the
;; manual's "Connect Emacs to Workbench" in one command.  It checks each
;; step in turn, offers to do the ones it can (each asked first, since
;; they start a server or write your configuration), and stops at the
;; first it cannot do, saying what to do instead.  Running it again is
;; safe: a step already done is only checked.
;;
;; The steps:
;;
;;   1. wb and OpenCode are on PATH, and tmux too when the agent runs
;;      in Claude Code.  The agent runs in the orchestrator's program
;;      (Claude Code) when it is installed, and in OpenCode otherwise
;;      (`eaalm-connect-agent-program').  The user may choose either
;;      with `eaalm-agent-program'.
;;   2. Workbench's chat listens (`wb server on' otherwise).
;;   3. The agent's program knows emacs-os-mcp, and its entry reads the
;;      token when it connects, or runs emacs-os-mcp's bridge to its
;;      unix socket, which reads it at each message.  Otherwise Claude
;;      Code gets it with `claude mcp add-json', and OpenCode in its
;;      config file.  An entry that holds a copy of the token stops
;;      working at the next login, where emacs-os-mcp makes a new token
;;      for each login.
;;   4. The commander's agent token is in ~/.authinfo (made with
;;      `wb server token add' otherwise; it is never shown).  When the
;;      agent runs in OpenCode, the token dispatches: each line the
;;      commander sends opens or reuses a conversation that OpenCode's
;;      background service runs, since nothing in tmux listens.
;;   5. When the agent runs in OpenCode, Workbench lets its web page
;;      and the commander's C-c C-a answer the agent's tool requests
;;      (`wb server answers on' otherwise).  With answers off, Workbench
;;      refuses every tool request but reading files and running wb, so
;;      the agent could not drive Emacs.
;;   6. The orchestrator runs in tmux, and the commander opens.
;;
;; The report goes to the *eaalm-connect* buffer.  At its end comes
;; what each part says of itself: emacs-os-mcp's own check, which also
;; asks the server (a program of its own, since the server is this
;; Emacs), the commander's check of its sandboxed conversations, and
;; Workbench's `wb profiles', which says which sandboxed agents can run.
;;
;; Each step is a check, which changes nothing, and a fix, which asks
;; first.  `M-x eaalm-doctor' runs the checks alone, through
;; `eaalm-connect-check-lines'.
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
(defvar emacs-os-commander-tmux-session)
(defvar emacs-os-mcp-server-name)
(defvar emacs-os-mcp-token-file)
(defvar emacs-os-mcp-port)
(declare-function emacs-os-commander-start-orchestrator "emacs-os-commander" ())
(declare-function emacs-os-commander "emacs-os-commander" ())
(declare-function emacs-os-mcp-claude-code-setup "emacs-os-mcp" ())
(declare-function emacs-os-mcp-opencode-setup "emacs-os-mcp" (&optional socket))
(declare-function emacs-os-commander-verify-lines "emacs-os-commander" ())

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

(defcustom eaalm-connect-opencode-config-file "~/.config/opencode/opencode.json"
  "OpenCode's config file, where its MCP servers are listed."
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

;;;; The agent's program

;; The commander is to get a counterpart of its own,
;; `emacs-os-commander-orchestrator-driver', which is not released yet.
;; This option does not depend on it.
(defcustom eaalm-agent-program nil
  "Program the agent runs in, or nil to pick it by what is on PATH.
Nil means Claude Code when it is installed, and OpenCode otherwise.
\"opencode\" keeps the agent in OpenCode even when Claude Code is
installed, and \"claude\" keeps it in Claude Code.  The personal file
sets it.  init-ai reads it too, for the conversations /new starts."
  :type '(choice (const :tag "Pick by PATH" nil)
                 (const :tag "Claude Code" "claude")
                 (const :tag "OpenCode" "opencode")))

(defun eaalm-connect--orchestrator-program ()
  "Return the program that starts the orchestrator, Claude Code's.
Before the commander loads, as in bin/eaalm doctor, it is the
commander's default, claude."
  (if (boundp 'emacs-os-commander-orchestrator-command)
      (car emacs-os-commander-orchestrator-command)
    "claude"))

(defun eaalm-connect-agent-program ()
  "Return the program the agent runs in: \"claude\", \"opencode\" or nil.
It is `eaalm-agent-program' when the user chose one.  Otherwise it is
the orchestrator's program, Claude Code, when that is on PATH, and
OpenCode otherwise, which Workbench needs in any case."
  (cond (eaalm-agent-program)
        ((executable-find (eaalm-connect--orchestrator-program))
         "claude")
        ((executable-find "opencode") "opencode")))

(defun eaalm-connect-needed-programs ()
  "Return the programs the connection needs on PATH.
Workbench and OpenCode are always needed.  tmux is needed only when the
agent runs in Claude Code, which the commander starts in a tmux
session.  With OpenCode alone, OpenCode's background service runs the
agent, and nothing runs in tmux."
  (append '("wb")
          (and (equal (eaalm-connect-agent-program) "claude") '("tmux"))
          '("opencode")))

(defun eaalm-connect--opencode-config ()
  "Return OpenCode's config as an alist, or nil if there is none.
Return `unreadable' when the file is there but is not plain JSON (a
comment in it, say)."
  (let ((file (expand-file-name eaalm-connect-opencode-config-file)))
    (when (file-readable-p file)
      (condition-case nil
          (with-temp-buffer
            (insert-file-contents file)
            (json-parse-buffer :object-type 'alist))
        (json-error 'unreadable)))))

(defun eaalm-connect--opencode-entry ()
  "Return how OpenCode's entry for emacs-os-mcp gets the token.
The values are those of `eaalm-connect--claude-entry', and `unreadable'
when OpenCode's config file is not plain JSON.  OpenCode reads a
header's \"{file:...}\" from the file each time it connects."
  (let ((config (eaalm-connect--opencode-config)))
    (if (eq config 'unreadable)
        'unreadable
      (when-let* ((entry (assq (intern emacs-os-mcp-server-name)
                               (alist-get 'servers (alist-get 'mcp config)))))
        (let ((auth (alist-get 'Authorization (alist-get 'headers (cdr entry)))))
          (cond ((and (stringp auth) (string-search "{file:" auth)) 'reads)
                (auth 'copy)
                ((eaalm-connect--bridge-p
                  (let ((command (alist-get 'command (cdr entry))))
                    (if (vectorp command)
                        `((type . "stdio") (command . ,(aref command 0)))
                      (cdr entry))))
                 'reads)
                (t 'none)))))))

(defun eaalm-connect--add-mcp-to-opencode ()
  "Put emacs-os-mcp's entry in OpenCode's config file; return t if it worked.
The entry replaces one of the same name.  The old file is kept beside it
with \"~\" added to its name."
  (let* ((file (expand-file-name eaalm-connect-opencode-config-file))
         (config (eaalm-connect--opencode-config))
         (entry (json-parse-string
                 (concat "{" (let ((inhibit-message t))
                               (emacs-os-mcp-opencode-setup))
                         "}")
                 :object-type 'alist))
         (mcp (alist-get 'mcp config))
         (servers (assq-delete-all (caar entry)
                                   (copy-alist (alist-get 'servers mcp)))))
    (unless (eq config 'unreadable)
      (setf (alist-get 'servers mcp) (append servers entry))
      (setf (alist-get 'mcp config) mcp)
      (make-directory (file-name-directory file) t)
      (when (file-exists-p file)
        (copy-file file (concat file "~") t))
      (with-temp-file file
        (insert (json-serialize config))
        (json-pretty-print-buffer))
      t)))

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

(defun eaalm-connect--token-dispatches-p ()
  "Return t if Workbench says the commander's token opens OpenCode's agent.
It reads `wb server token list', whose line for a dispatching token
says \"dispatch opencode\".  The list shows no token itself."
  (with-temp-buffer
    (and (eql 0 (call-process "wb" nil t nil "server" "token" "list"))
         (progn (goto-char (point-min))
                (re-search-forward
                 (concat "^" (regexp-quote emacs-os-commander-token-login)
                         "[ \t].*\\bdispatch opencode\\b")
                 nil t))
         t)))

;; `wb server answers' with no argument only says how the setting is:
;; "answering prompts from the web app: on", or "off (default)".
(defun eaalm-connect--answers-on-p ()
  "Return t if Workbench's web page may answer the agent's tool requests.
It reads `wb server answers', which changes nothing without an argument."
  (with-temp-buffer
    (and (eql 0 (call-process "wb" nil t nil "server" "answers"))
         (progn (goto-char (point-min))
                (re-search-forward ": on\\b" nil t))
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

(defun eaalm-connect--token-arguments ()
  "Return the arguments of `wb' that make the commander's agent token.
When the agent runs in OpenCode the token dispatches: a line it sends
opens a conversation on OpenCode, or reuses the one it opened.
`--no-boot' leaves the web app's start at login as the user has it."
  (append (list "server" "token" "add" emacs-os-commander-token-login
                "--repo" (expand-file-name emacs-os-commander-directory))
          (and (equal (eaalm-connect-agent-program) "opencode")
               '("--dispatch" "--driver" "opencode" "--no-boot"))))

(defun eaalm-connect--make-token ()
  "Make the commander's agent token with wb and save it; return t if saved."
  (with-temp-buffer
    (apply #'call-process "wb" nil t nil (eaalm-connect--token-arguments))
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
;;
;; Each step is a check, which says how things are and changes nothing,
;; and a fix, which asks first and returns what it did.  `eaalm-connect'
;; runs both; `eaalm-doctor' runs only the checks
;; (`eaalm-connect-check-lines').

(defun eaalm-connect--check-programs ()
  "Return the line for the programs: (STATUS TEXT)."
  (let ((missing (seq-remove #'executable-find (eaalm-connect-needed-programs))))
    (cond
     (missing
      (list 'todo (format "Not on PATH: %s (for Workbench, see the manual's Quick start, Workbench first)"
                          (string-join missing ", "))))
     ((equal (eaalm-connect-agent-program) "claude")
      (if (executable-find (eaalm-connect--orchestrator-program))
          (list 'ok "wb, tmux and OpenCode are on PATH; the agent runs in Claude Code")
        (list 'todo "eaalm-agent-program chooses Claude Code, but claude is not on PATH")))
     (eaalm-agent-program
      (list 'ok "wb and OpenCode are on PATH; the agent runs in OpenCode, as eaalm-agent-program chooses"))
     (t
      (list 'ok "wb and OpenCode are on PATH; the agent runs in OpenCode, since Claude Code is not installed")))))

(defun eaalm-connect--check-chat ()
  "Return the line for Workbench's chat: (STATUS TEXT)."
  (if (eaalm-connect--chat-listening-p)
      (list 'ok (format "Workbench's chat listens at %s" emacs-os-commander-url))
    (list 'todo "Workbench's chat does not listen: run wb server on")))

(defun eaalm-connect--fix-chat ()
  "Start Workbench's chat after asking; return what was done, or nil."
  (and (y-or-n-p "Workbench's chat is not running.  Start it (wb server on)? ")
       (eql 0 (call-process "wb" nil nil nil "server" "on"))
       (eaalm-connect--chat-listening-p)
       "Started Workbench's chat (wb server on)"))

(defun eaalm-connect--check-mcp ()
  "Return the line for the agent program's emacs-os-mcp entry: (STATUS TEXT).
An entry that holds a copy of a token made new at each login still
works today: that is worth a note, and it is no failure."
  (if (equal (eaalm-connect-agent-program) "opencode")
      (eaalm-connect--check-opencode-mcp)
    (eaalm-connect--check-claude-mcp)))

(defun eaalm-connect--check-opencode-mcp ()
  "Return the line for OpenCode's emacs-os-mcp entry: (STATUS TEXT)."
  (let ((entry (eaalm-connect--opencode-entry))
        (file (abbreviate-file-name
               (expand-file-name eaalm-connect-opencode-config-file))))
    (cond
     ((or (eq entry 'reads)
          (and (eq entry 'copy) (eaalm-connect--token-lasts-p)))
      (list 'ok "OpenCode knows emacs-os-mcp"))
     ((eq entry 'unreadable)
      (list 'todo (format "%s is not plain JSON, so EaaLM leaves it alone: M-x emacs-os-mcp-opencode-setup copies the entry to add under \"mcp\" and \"servers\""
                          file)))
     ((eq entry 'copy)
      (list 'note "OpenCode's entry holds a copy of the token, which works until the next login: M-x eaalm-connect replaces it"))
     ((eq entry 'none)
      (list 'todo "OpenCode's entry for emacs-os-mcp sends no token: M-x eaalm-connect replaces it"))
     (t (list 'todo (format "OpenCode does not know emacs-os-mcp: M-x eaalm-connect adds it to %s"
                            file))))))

(defun eaalm-connect--check-claude-mcp ()
  "Return the line for Claude Code's emacs-os-mcp entry: (STATUS TEXT)."
  (let ((entry (eaalm-connect--claude-entry)))
    (cond
     ((or (eq entry 'reads)
          (and (eq entry 'copy) (eaalm-connect--token-lasts-p)))
      (list 'ok "Claude Code knows emacs-os-mcp"))
     ((eq entry 'copy)
      (list 'note "Claude Code's entry holds a copy of the token, which works until the next login: M-x emacs-os-mcp-claude-code-setup copies the command that replaces it"))
     ((eq entry 'none)
      (list 'todo "Claude Code's entry for emacs-os-mcp sends no token: M-x emacs-os-mcp-claude-code-setup copies the command that replaces it"))
     (t (list 'todo "Claude Code does not know emacs-os-mcp: M-x emacs-os-mcp-claude-code-setup copies the command")))))

(defun eaalm-connect--fix-mcp ()
  "Set the agent program's emacs-os-mcp entry after asking; return what was done."
  (if (equal (eaalm-connect-agent-program) "opencode")
      (eaalm-connect--fix-opencode-mcp)
    (eaalm-connect--fix-claude-mcp)))

(defun eaalm-connect--fix-opencode-mcp ()
  "Set OpenCode's emacs-os-mcp entry after asking; return what was done."
  (let ((entry (eaalm-connect--opencode-entry))
        (file (abbreviate-file-name
               (expand-file-name eaalm-connect-opencode-config-file))))
    (and (not (eq entry 'unreadable))
         (y-or-n-p (format (pcase entry
                             ('copy "OpenCode's entry holds a copy of the token, \
which works until the next login.  Replace it in %s? ")
                             ('none "OpenCode's entry for emacs-os-mcp sends no token.  Replace it in %s? ")
                             (_ "OpenCode does not know emacs-os-mcp.  Add it to %s? "))
                           file))
         (eaalm-connect--add-mcp-to-opencode)
         (format "Added emacs-os-mcp to %s; OpenCode connects at its next start"
                 file))))

(defun eaalm-connect--fix-claude-mcp ()
  "Set Claude Code's emacs-os-mcp entry after asking; return what was done."
  (let ((entry (eaalm-connect--claude-entry)))
    (and (y-or-n-p (pcase entry
                     ('copy "Claude Code's entry holds a copy of the token, \
which works until the next login.  Replace it? ")
                     ('none "Claude Code's entry for emacs-os-mcp sends no token.  Replace it? ")
                     (_ "Claude Code does not know emacs-os-mcp.  Add it? ")))
         (eaalm-connect--add-mcp-to-claude)
         (if (eq entry 'copy)
             "Claude Code now reads the token when it connects; in a running session, /mcp reconnects"
           "Added emacs-os-mcp to Claude Code"))))

(defun eaalm-connect--check-token ()
  "Return the line for the commander's agent token: (STATUS TEXT).
When the agent runs in OpenCode, a token made for Claude Code opens no
conversation, so the commander's lines would reach nobody.  Making it
again means changing ~/.authinfo, which is the user's to do."
  (cond
   ((not (eaalm-connect--token-saved-p))
    (list 'todo "No agent token for the commander: see Commander setup in the manual"))
   ((and (equal (eaalm-connect-agent-program) "opencode")
         (not (eaalm-connect--token-dispatches-p)))
    (list 'todo (format "The commander's token was made for Claude Code, so it cannot start the agent in OpenCode: run wb server token revoke %s, delete its line in %s, then M-x eaalm-connect again"
                        emacs-os-commander-token-login
                        eaalm-connect-authinfo-file)))
   (t (list 'ok "The commander's agent token is saved"))))

(defun eaalm-connect--fix-token ()
  "Make the commander's agent token after asking; return what was done.
A token that is saved but made for Claude Code is left for the user."
  (and (not (eaalm-connect--token-saved-p))
       (y-or-n-p (format "Make the commander's agent token and save it in %s? "
                         eaalm-connect-authinfo-file))
       (eaalm-connect--make-token)
       (format "Made the commander's agent token and saved it in %s"
               eaalm-connect-authinfo-file)))

(defun eaalm-connect--check-answers ()
  "Return the line for answers from Workbench's web page: (STATUS TEXT).
Return nil when the agent does not run in OpenCode, or wb is missing:
Claude Code asks in its own terminal, and the programs' line already
names wb.  In OpenCode's background service nobody is at a terminal,
so with answers off Workbench refuses every tool request but reading
files and running wb."
  (when (and (equal (eaalm-connect-agent-program) "opencode")
             (executable-find "wb"))
    (if (eaalm-connect--answers-on-p)
        (list 'ok "Workbench's web page and C-c C-a can answer the agent's tool requests")
      (list 'todo "Workbench refuses the agent's tool requests, since nobody may answer them: run wb server answers on"))))

(defun eaalm-connect--fix-answers ()
  "Turn on answers from Workbench's web page after asking.
Return what was done, or nil."
  (and (y-or-n-p "Let Workbench's web page and C-c C-a answer the agent's tool requests (wb server answers on)? ")
       (eql 0 (call-process "wb" nil nil nil "server" "answers" "on"))
       (eaalm-connect--answers-on-p)
       "Workbench's web page and C-c C-a now answer the agent's tool requests (wb server answers on)"))

(defun eaalm-connect--orchestrator-running-p ()
  "Return t if the orchestrator's tmux session runs."
  (and (executable-find "tmux")
       (eql 0 (call-process "tmux" nil nil nil "has-session" "-t"
                            emacs-os-commander-tmux-session))))

(defconst eaalm-connect--opencode-start
  "The agent runs in OpenCode: your first line at the commander's prompt starts its conversation, which opencode shows under /sessions.  Its model must be an API model"
  "What to say when the agent runs in OpenCode, where nothing runs in tmux.")

(defun eaalm-connect--check-orchestrator ()
  "Return the line for the orchestrator: (STATUS TEXT)."
  (cond ((eaalm-connect--orchestrator-running-p)
         (list 'ok "The orchestrator runs in tmux"))
        ((equal (eaalm-connect-agent-program) "opencode")
         (list 'ok eaalm-connect--opencode-start))
        (t (list 'note "The orchestrator does not run: M-x eaalm-connect starts it"))))

(defconst eaalm-connect--steps
  '((eaalm-connect--check-programs)
    (eaalm-connect--check-chat . eaalm-connect--fix-chat)
    (eaalm-connect--check-mcp . eaalm-connect--fix-mcp)
    (eaalm-connect--check-token . eaalm-connect--fix-token)
    (eaalm-connect--check-answers . eaalm-connect--fix-answers))
  "The steps before the orchestrator, in order: (CHECK . FIX).
CHECK returns (STATUS TEXT), STATUS being ok, note or todo, or nil when
the step does not apply here.  FIX, which may be nil, asks and returns
what it did, or nil when it did nothing.")

(defun eaalm-connect--step (check fix)
  "Run CHECK; unless it is ok, FIX; report the outcome.
Return t if `eaalm-connect' may go on: the step is ok, fixed, only
worth a note, or does not apply (CHECK returned nil)."
  (let ((line (funcall check)))
    (or (null line)
        (pcase-let ((`(,status ,text) line))
          (let ((done (and (not (eq status 'ok)) fix (funcall fix))))
            (cond ((eq status 'ok) (eaalm-connect--report 'ok text))
                  (done (eaalm-connect--report 'done done))
                  (t (eaalm-connect--report status text)))
            (and (or (memq status '(ok note)) done) t))))))

(defun eaalm-connect--mcp ()
  "Check the agent's emacs-os-mcp entry, offering to set it; return t if set."
  (eaalm-connect--step #'eaalm-connect--check-mcp #'eaalm-connect--fix-mcp))

(defun eaalm-connect--orchestrator ()
  "Start the orchestrator and open the commander; return t if it runs.
When the agent runs in OpenCode, open the commander and say how to start
a conversation there, which `emacs-os-commander-start-orchestrator'
cannot do."
  (if (equal (eaalm-connect-agent-program) "opencode")
      (progn (eaalm-connect--report 'ok eaalm-connect--opencode-start)
             (emacs-os-commander)
             t)
    (eaalm-connect--claude-orchestrator)))

(defun eaalm-connect--claude-orchestrator ()
  "Start the orchestrator in tmux and open the commander; return t if it runs."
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

(defun eaalm-connect--verify-lines (output)
  "Return the lines for OUTPUT, what emacs-os-mcp's own check printed.
Each is (STATUS TEXT)."
  (mapcar (lambda (line)
            (list (if (string-match-p ": ok\\(?::\\|\\'\\)" line) 'ok 'todo)
                  (concat "emacs-os-mcp, " line)))
          (split-string output "\n" t)))

(defun eaalm-connect--report-lines (lines)
  "Add LINES, each (STATUS TEXT), to the report."
  (pcase-dolist (`(,status ,text) lines)
    (eaalm-connect--report status text)))

(defun eaalm-connect--ask-emacs-os-mcp (&optional done)
  "Run emacs-os-mcp's own check; call DONE with its lines when it ends.
DONE gets a list of (STATUS TEXT); without it, they go to the report.
The check asks the server, which may be this Emacs, so it must not be
waited for here.  Return the process, or nil without the program."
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
                  :sentinel
                  (lambda (process _event)
                    (unless (process-live-p process)
                      (let ((output (with-current-buffer (process-buffer process)
                                      (buffer-string))))
                        (kill-buffer (process-buffer process))
                        (funcall (or done #'eaalm-connect--report-lines)
                                 (eaalm-connect--verify-lines output))))))))

(defun eaalm-connect--commander-lines ()
  "Return what the commander says of its sandboxed conversations.
Each line is (STATUS TEXT).  An older commander has no such check, and
is said to be one."
  (if (fboundp 'emacs-os-commander-verify-lines)
      (mapcar (lambda (line)
                (list (if (string-prefix-p "ok:" line) 'ok 'todo)
                      (concat "commander, " line)))
              (emacs-os-commander-verify-lines))
    (list (list 'note
                "commander, too old for sandboxed conversations: M-x eaalm-update"))))

(defun eaalm-connect--ask-commander ()
  "Add what the commander says of its sandboxed conversations to the report."
  (eaalm-connect--report-lines (eaalm-connect--commander-lines)))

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
      (eaalm-connect--report-lines
       (eaalm-connect--profiles-lines (process-exit-status process) output)))))

(defun eaalm-connect--workbench-lines ()
  "Run `wb profiles --json' and return its lines, each (STATUS TEXT).
Nil when wb is not on PATH."
  (when (executable-find "wb")
    (with-temp-buffer
      (let ((status (call-process "wb" nil '(t nil) nil "profiles" "--json")))
        (eaalm-connect--profiles-lines status (buffer-string))))))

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

;;;; For the doctor

;;;###autoload
(defun eaalm-connect-check-lines ()
  "Check what `eaalm-connect' does, doing nothing; return the lines.
Each is (STATUS TEXT), STATUS being ok, note or todo: its steps' checks,
the orchestrator, and what the commander and Workbench say of
themselves.  emacs-os-mcp's own check, which may ask this Emacs, is
`eaalm-connect--ask-emacs-os-mcp'.  For `eaalm-doctor'."
  (require 'emacs-os-commander)
  (require 'emacs-os-mcp)
  (append (delq nil (mapcar (lambda (step) (funcall (car step)))
                            eaalm-connect--steps))
          (list (eaalm-connect--check-orchestrator))
          (eaalm-connect--commander-lines)
          (eaalm-connect--workbench-lines)))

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
  (if (and (seq-every-p (lambda (step)
                          (eaalm-connect--step (car step) (cdr step)))
                        eaalm-connect--steps)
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
