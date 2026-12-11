;;; init-ai.el --- emacs-os-mcp: the AI drives this Emacs -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; The AI in this Emacs: the MCP server that lets Claude Code and
;; OpenCode drive it (future MCP tool configuration goes here too), the
;; emacs-os commander, and `eaalm-connect' to join them to Workbench.

;;; Code:

;; Lets Claude Code / OpenCode drive this Emacs over MCP.
;; Set up a client with M-x emacs-os-mcp-claude-code-setup or
;; M-x emacs-os-mcp-opencode-setup.
;;
;; Several Emacsen share one client entry: each registers under a name
;; (automatic, or launch with
;;   emacs --eval '(setq emacs-os-mcp-instance-name "mail")'
;; or M-x emacs-os-mcp-rename-instance), and whichever holds port 8731
;; forwards calls to the others.
(use-package emacs-os-mcp
  :ensure (:host github :repo "emacs-os/emacs-os-mcp")
  :defer t
  :hook (elpaca-after-init . emacs-os-mcp-mode))

;; The emacs-os commander: the startup buffer, a comint REPL whose other
;; end is the Workbench orchestrator, running in the package's own
;; repository (its CLAUDE.md tells the orchestrator how to answer).  Built
;; for Workbench: https://github.com/a-schaefers/workbench
;;
;;   F12      show or hide it from anywhere (selects it if in another window)
;;   C-`      drop it down from the top of the frame, Quake-style, and back
;;            up
;;   RET      send the line            M-p / M-n  history
;;   C-c C-c  interrupt it (Escape too, while it thinks)
;;   C-c C-a  answer its question or permission prompt (/answer)
;;   /help    its own commands
;;   /start   launch the orchestrator in tmux; the header line ends with
;;            the parachute: tmux attach -t emacs-os-commander
;;   /model /effort /mode    what it runs with (alone: pick with completion)
;;   /usage /compact [TEXT]  context and rate limits; compact, keeping TEXT
;;   /new [TEXT] /resume     another conversation here; switch between them
;;   /sandbox [PROFILE [TEXT]]  a sandboxed agent (mail, browse) in a
;;            sandboxed Emacs of its own, for risky work; a buffer of its
;;            own, whose header says "sandbox: mail"
;;   /who     which door this buffer is: the orchestrator or a sandbox
;;   /away /back             its questions go to the phone, or come back
;;   /save [FILE]            the conversation as text or Org
;;   M-x emacs-os-commander-send-region, -send-buffer, -send-file  from any
;;            buffer; hidden, the mode line counts unseen replies
;;
;; Token: "machine localhost port 8090 login emacs-os-commander password
;; ..." in ~/.authinfo (wb server token add emacs-os-commander --repo
;; DIR, DIR being that repository).  /answer, /new, /resume, /sandbox, /away,
;; /back and bypass mode also need a delegate token, which only the owner
;; can make:
;; wb server token add emacs-os-commander-as-user --as-user, saved as login
;; emacs-os-commander-as-user; and wb server answers on for /answer.
(use-package emacs-os-commander
  :ensure (:host github :repo "emacs-os/emacs-os-commander")
  :commands (emacs-os-commander emacs-os-commander-buffer
             emacs-os-commander-start-orchestrator
             emacs-os-commander-drop-down)
  :bind (("<f12>" . emacs-os-commander-toggle)
         ("C-`" . emacs-os-commander-drop-down))
  :init
  ;; The startup buffer only where Workbench is installed; elsewhere the
  ;; usual startup screen.
  (if (executable-find "wb")
      (setq initial-buffer-choice #'emacs-os-commander-buffer)
    (setq inhibit-startup-screen nil))
  ;; Claude Code is optional.  Without it, or when the personal file sets
  ;; `eaalm-agent-program' to "opencode", the agent runs in OpenCode, and
  ;; /new starts its conversations there.  A driver the personal file
  ;; names itself wins.  eaalm-connect defines the option, and is not
  ;; loaded yet, so this reads only what the personal file set.
  (defvar emacs-os-commander-new-driver)
  (unless (bound-and-true-p emacs-os-commander-new-driver)
    (when (equal (or (bound-and-true-p eaalm-agent-program)
                     (if (executable-find "claude") "claude" "opencode"))
                 "opencode")
      (setq emacs-os-commander-new-driver "opencode"))))

;; M-x eaalm-connect joins this Emacs to Workbench in one command: it
;; checks each step of the manual's "Connect Emacs to Workbench", does
;; the missing ones after asking (wb server on, emacs-os-mcp's entry in
;; Claude Code or, without it, OpenCode, the commander's token in
;; ~/.authinfo, /start) and reports in
;; *eaalm-connect*.  At startup one message says what to do while the
;; connection is not set up yet.
(use-package eaalm-connect
  :ensure nil
  :load-path "lib"
  :commands eaalm-connect
  :hook (emacs-startup . eaalm-connect-hint))

(provide 'init-ai)
;;; init-ai.el ends here
