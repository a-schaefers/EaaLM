;;; init-ai.el --- emacs-os-mcp: the AI drives this Emacs -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; The AI in this Emacs: the MCP server that lets Claude Code and
;; OpenCode drive it (future MCP tool configuration goes here too), the
;; emacs-os commander, `eaalm-connect' to join them to Workbench, and
;; minuet's code completion at point.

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

;; Minuet: AI code completion at point, on demand.  One key, and it loads
;; only when pressed: no language server, nothing in the background.
;;
;;   M-/        complete at point with the model in use
;;   C-u M-/    the next model, and after the last one hippie-expand, which
;;              needs none; remembered between sessions
;;   While a suggestion shows:
;;   TAB        accept it              M-a  accept a line
;;   M-w        accept a word          M-e  dismiss
;;   M-n / M-p  next / previous suggestion
;;
;; Which models is the user's business: `eaalm-completion-models', set in
;; ~/.personal.el (see personal-example.el).  Without any, M-/ is
;; hippie-expand, and no code leaves the machine.
(use-package minuet
  :ensure t
  :preface
  (defvar minuet-request-timeout)
  (defvar minuet-openai-compatible-options)
  (declare-function minuet-show-suggestion "minuet" ())
  (defvar eaalm-completion-models nil
    "Models for \\[eaalm-complete], each (NAME . PLIST); the first is the default.
Any service or local server with an OpenAI-compatible chat API will do.
:url      its chat completions address
:model    the model's name there
:timeout  seconds to wait (default 15)
:options  more request parameters, a plist
The key is the password of the address's host in ~/.authinfo.  A server on
this machine needs none.")
  (defvar eaalm-completion-file (locate-user-emacs-file "completion-model")
    "File that remembers the model in use between sessions.")
  (defvar eaalm-completion-model 'unset
    "Name of the model in use, or nil for `hippie-expand'.
It is the symbol `unset' until the first completion.")
  (defun eaalm-completion-restore ()
    "Return the model to start with: the one last used, or the first.
Nil, which is `hippie-expand', when that was last used or there is none."
    (let ((saved (and (file-readable-p eaalm-completion-file)
                      (with-temp-buffer
                        (insert-file-contents eaalm-completion-file)
                        (string-trim (buffer-string))))))
      (cond ((equal saved "") nil)
            ((assoc saved eaalm-completion-models) saved)
            (t (caar eaalm-completion-models)))))
  (defun eaalm-completion-key (url)
    "Return the API key for URL from auth-source (~/.authinfo).
A server on this machine gets a word it ignores: minuet sends no request
without a key."
    (require 'url-parse)
    (let ((host (url-host (url-generic-parse-url url))))
      (or (auth-source-pick-first-password :host host)
          (and (member host '("localhost" "127.0.0.1")) "none"))))
  (defun eaalm-completion-use (name)
    "Complete with the model NAME from now on; nil is `hippie-expand'."
    (setq eaalm-completion-model name)
    (when-let* ((model (cdr (assoc name eaalm-completion-models)))
                (url (plist-get model :url)))
      (require 'minuet)
      (setq minuet-request-timeout (or (plist-get model :timeout) 15))
      (pcase-dolist (`(,key ,value)
                     `((:name ,name)
                       (:end-point ,url)
                       (:api-key ,(lambda () (eaalm-completion-key url)))
                       (:model ,(plist-get model :model))
                       (:optional ,(plist-get model :options))))
        (setf (plist-get minuet-openai-compatible-options key) value))))
  (defun eaalm-completion-next ()
    "Switch to the next model, or to `hippie-expand' after the last."
    (let* ((names (append (mapcar #'car eaalm-completion-models) '(nil)))
           (name (or (cadr (member eaalm-completion-model names))
                     (and (null eaalm-completion-model) (car names)))))
      (eaalm-completion-use name)
      (with-temp-file eaalm-completion-file
        (insert (or name "")))
      (message "Completion: %s"
               (cond (name)
                     (eaalm-completion-models "hippie-expand, no model")
                     (t "hippie-expand (models: `eaalm-completion-models')")))))
  (defun eaalm-complete (arg)
    "Complete at point with the model in use, or with `hippie-expand'.
With prefix argument ARG, switch to the next one instead."
    (interactive "P")
    (when (eq eaalm-completion-model 'unset)
      (eaalm-completion-use (eaalm-completion-restore)))
    (cond (arg (eaalm-completion-next))
          (eaalm-completion-model (minuet-show-suggestion))
          ;; Pose as `hippie-expand', so pressing M-/ again cycles its
          ;; expansions like a plain M-/ would.
          (t (setq this-command 'hippie-expand)
             (hippie-expand nil))))
  ;; Chat models do not always answer with bare code, despite minuet's
  ;; prompt.  On 2026-12-10, testing M-/ through minuet's own pipeline
  ;; with a local Qwen4 35B-A3B (thinking off) and DeepSeek V4.1 Flash in
  ;; Emacs Lisp, Python, C, Lua and Rust, near-empty files most of all,
  ;; suggestions came wrapped in a markdown fence (```emacs-lisp ...
  ;; ```), or with a lone backtick at one end, markdown's inline code:
  ;; `(defun hello-world`.  Accepting one put the fence in the file.  A
  ;; backtick at one end that pairs with one inside, as in echo `date`,
  ;; is code and stays.
  (defun eaalm-completion-drop-fences (completion)
    "Return COMPLETION without markdown fence lines or backticks at its ends.
Backticks at one end only go when they do not pair with others."
    (let* ((code (replace-regexp-in-string "^[ \t]*```[^\n]*\\(\n\\|\\'\\)" ""
                                           completion))
           (odd (= 1 (% (seq-count (lambda (c) (eq c ?`)) code) 2)))
           (start (string-prefix-p "`" code))
           (end (string-match-p "`[ \t\n]*\\'" code)))
      (when (or (and start end) (and start odd))
        (setq code (replace-regexp-in-string "\\``+" "" code)))
      (when (or (and start end) (and end odd))
        (setq code (replace-regexp-in-string "`+[ \t\n]*\\'" "" code)))
      code))
  ;; In the same tests (2026-12-10) a model sometimes wrote its line
  ;; breaks as the two characters \n, all on one line (in Lua, `return
  ;; ... \nend'), or sent the code as one JSON string, quotes and all.
  ;; Either one put a single line of broken code in the file.  Only a
  ;; completion of one line is touched (a line break at an end aside, as
  ;; a fence leaves), and a \n inside a string literal stays, so
  ;; print("a\nb") is kept as written.  So does ?\n, Emacs Lisp's newline
  ;; character.
  (defun eaalm-completion-real-newlines (completion)
    "Return COMPLETION with its escaped line breaks made real.
That is only when it is one line, line breaks at its ends aside.  A
\\n inside string quotes stays, and so does one after ?.  A COMPLETION
that is one JSON string holding several lines of code becomes that
code; a string of one line, such as \"hello\", stays a string."
    (let ((code (and (string-match-p "\\`[ \t\n]*\".*\"[ \t\n]*\\'" completion)
                     (ignore-errors
                       (json-parse-string (string-trim completion))))))
      (when (and (stringp code) (string-search "\n" code))
        (setq completion code)))
    (if (string-search "\n" (string-trim completion))
        completion
      (let ((quote nil) (i 0) (out nil) (n (length completion)))
        (while (< i n)
          (let ((c (aref completion i)))
            (cond ((and (eq c ?\\) (< (1+ i) n)
                        (or quote (and (> i 0)
                                       (eq (aref completion (1- i)) ??))))
                   ;; An escape in a string, or a Lisp character: as is.
                   (push (substring completion i (+ i 2)) out)
                   (setq i (+ i 2)))
                  ((and (eq c ?\\) (< (1+ i) n)
                        (eq (aref completion (1+ i)) ?n))
                   (push "\n" out)
                   (setq i (+ i 2)))
                  (t (cond ((eq c quote) (setq quote nil))
                           ((and (not quote) (memq c '(?\" ?')))
                            (setq quote c)))
                     (push (string c) out)
                     (setq i (1+ i))))))
        (apply #'concat (nreverse out)))))
  (defun eaalm-completion-clean (completions)
    "Return COMPLETIONS, a list of strings, each one cleaned for the buffer.
This is a `:filter-return' on minuet's parser, so every provider's
suggestions go through it."
    (mapcar (lambda (completion)
              (eaalm-completion-real-newlines
               (eaalm-completion-drop-fences completion)))
            completions))
  ;; minuet tells the model "use <tab-width> spaces for a tab", and
  ;; `tab-width' is 8 in every mode, so on 2026-12-10 Python and Emacs
  ;; Lisp suggestions came back indented 8 columns a level.  Tell the
  ;; model the mode's own indent step instead.
  (declare-function minuet--wrap-in-comment "minuet" (text))
  (defvar eaalm-completion-indent-variables
    '((gdscript-ts-mode . gdscript-indent-offset)
      (gdscript-mode . gdscript-indent-offset)
      (python-base-mode . python-indent-offset)
      (c-ts-base-mode . c-ts-mode-indent-offset)
      (c-mode . c-basic-offset)
      (c++-mode . c-basic-offset)
      (rust-ts-mode . rust-ts-mode-indent-offset)
      (rust-mode . rust-indent-offset)
      (lua-ts-mode . lua-ts-indent-offset)
      (lua-mode . lua-indent-level)
      (typescript-ts-base-mode . typescript-ts-mode-indent-offset)
      (js-base-mode . js-indent-level)
      (sh-base-mode . sh-basic-offset)
      (ruby-base-mode . ruby-indent-level)
      (go-ts-mode . go-ts-mode-indent-offset)
      (lisp-data-mode . lisp-body-indent)
      (scheme-mode . lisp-body-indent)
      (clojure-mode . lisp-body-indent)
      (clojure-ts-mode . lisp-body-indent))
    "Alist of (MODE . VARIABLE): the variable that holds MODE's indent step.
The first entry whose mode the buffer's derives from, and whose variable
holds a number, gives the step; without one it is `standard-indent'.")
  (defun eaalm-completion-indent-step ()
    "Return how many columns this buffer's mode indents a level."
    (or (seq-some (pcase-lambda (`(,mode . ,variable))
                    (and (derived-mode-p mode)
                         (boundp variable)
                         (integerp (symbol-value variable))
                         (symbol-value variable)))
                  eaalm-completion-indent-variables)
        standard-indent))
  (defun eaalm-completion-indent-comment ()
    "Return the indentation line of minuet's prompt, for this buffer's mode.
It replaces `minuet--add-tab-comment', which gives `tab-width'."
    (minuet--wrap-in-comment
     (if indent-tabs-mode
         "indentation: use \t for a tab"
       (format "indentation: indent each level by %d spaces"
               (eaalm-completion-indent-step)))))
  :bind (("M-/" . eaalm-complete)
         :map minuet-active-mode-map
         ("TAB" . minuet-accept-suggestion)
         ("M-a" . minuet-accept-suggestion-line)
         ("M-w" . minuet-accept-suggestion-word)
         ("M-e" . minuet-dismiss-suggestion)
         ("M-n" . minuet-next-suggestion)
         ("M-p" . minuet-previous-suggestion))
  :custom
  (minuet-provider 'openai-compatible)
  (minuet-n-completions 1)
  (minuet-context-window 8192)
  ;; minuet trims a suggestion's end that repeats the text after point,
  ;; but by default only from 15 characters on.  electric-pair-mode puts
  ;; a closing ) or quote after point as you type, and the model writes
  ;; its own as well, so on 2026-12-10 a lone ) came out twice.  The
  ;; start is the same: in Lua, with point just past `greet(name)', a
  ;; suggestion began with another ) (minuet trims from 2 characters).
  ;; Trim any overlap, even one character long.
  (minuet-after-cursor-filter-length 1)
  (minuet-before-cursor-filter-length 1)
  :config
  (advice-add 'minuet--parse-completion-itmes-default
              :filter-return #'eaalm-completion-clean)
  (advice-add 'minuet--add-tab-comment
              :override #'eaalm-completion-indent-comment))

(provide 'init-ai)
;;; init-ai.el ends here
