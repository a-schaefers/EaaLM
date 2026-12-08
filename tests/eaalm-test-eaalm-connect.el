;;; eaalm-test-eaalm-connect.el --- Connecting to Workbench  -*- lexical-binding: t; -*-

;;; Commentary:

;; `eaalm-connect' starts servers and writes configuration, so it asks
;; before each step, and it handles a token that nobody may see.

;;; Code:

(require 'eaalm-helper)
(require 'eaalm-connect)

;; The two packages it connects, which are not installed here.
(defvar emacs-os-commander-url)
(defvar emacs-os-commander-token-login)
(defvar emacs-os-commander-directory)
(defvar emacs-os-commander-orchestrator-command)
(defvar emacs-os-mcp-server-name)
(defvar emacs-os-mcp-token-file)
(provide 'emacs-os-commander)
(provide 'emacs-os-mcp)

(defvar eaalm-test--done nil
  "The steps the running test did, newest first.")

(defun eaalm-test--connect (missing answer)
  "Run `eaalm-connect' where the steps in MISSING are not done yet.
ANSWER is what the user says to every question.  Return the steps it
did, in order, and the report as text."
  (setq eaalm-test--done nil)
  (cl-flet ((done-p (step) (lambda () (not (memq step missing))))
            (do-it (step) (lambda (&rest _)
                            (push step eaalm-test--done)
                            (setq missing (remq step missing))
                            t)))
    (let ((emacs-os-commander-orchestrator-command '("claude"))
          (emacs-os-commander-url "http://localhost:8090"))
      (cl-letf (((symbol-function 'y-or-n-p) (lambda (_) answer))
                ((symbol-function 'display-buffer) #'ignore)
                ((symbol-function 'eaalm-connect--chat-listening-p) (done-p 'chat))
                ((symbol-function 'call-process)
                 (lambda (&rest _) (funcall (do-it 'chat)) 0))
                ((symbol-function 'eaalm-connect--claude-entry)
                 (lambda () (and (not (memq 'mcp missing)) 'reads)))
                ((symbol-function 'eaalm-connect--ask-emacs-os-mcp) #'ignore)
                ((symbol-function 'eaalm-connect--ask-commander) #'ignore)
                ((symbol-function 'eaalm-connect--ask-workbench) #'ignore)
                ((symbol-function 'eaalm-connect--add-mcp-to-claude) (do-it 'mcp))
                ((symbol-function 'eaalm-connect--token-saved-p) (done-p 'token))
                ((symbol-function 'eaalm-connect--make-token) (do-it 'token))
                ((symbol-function 'emacs-os-commander-start-orchestrator)
                 (lambda () (funcall (do-it 'orchestrator)) "Started it"))
                ((symbol-function 'emacs-os-commander) #'ignore))
        (eaalm-test-with-programs (unless (memq 'programs missing)
                                    '("wb" "tmux" "opencode" "claude"))
          (eaalm-connect)))))
  (list (reverse eaalm-test--done)
        (with-current-buffer eaalm-connect--buffer-name (buffer-string))))

(ert-deftest eaalm-connect-does-what-is-missing-and-only-that ()
  "Running it again is safe, and is the way on after a step failed."
  (pcase-dolist (`(,missing ,answer ,done ,connected)
                 '((()                t   (orchestrator)                t)
                   ((chat mcp token)  t   (chat mcp token orchestrator) t)
                   ((token)           t   (token orchestrator)          t)
                   ;; No to a question ends it there.
                   ((mcp token)       nil ()                            nil)
                   ;; Nothing is started when a program is missing.
                   ((programs chat)   t   ()                            nil)))
    (ert-info ((format "missing: %s, answer: %s" missing answer))
      (pcase-let ((`(,did ,report) (eaalm-test--connect missing answer)))
        (should (equal done did))
        (should (eq connected (and (string-search "Connected:" report) t)))))))

(ert-deftest eaalm-connect-the-token-is-for-the-user-alone ()
  "It is saved where only the user can read it, and shown nowhere."
  (eaalm-test-with-directory directory
    (let ((eaalm-connect-authinfo-file (expand-file-name "authinfo" directory))
          (emacs-os-commander-url "http://localhost:8090")
          (emacs-os-commander-token-login "emacs-os-commander")
          (emacs-os-commander-directory directory)
          (emacs-os-commander-orchestrator-command '("claude"))
          (messages nil))
      (cl-letf (((symbol-function 'call-process)
                 (lambda (&rest _) (insert "Token: wba-secret_1\n") 0))
                ((symbol-function 'message)
                 (lambda (&rest args) (push args messages))))
        (should (eaalm-connect--make-token)))
      (should (equal "machine localhost port 8090 login emacs-os-commander password wba-secret_1\n"
                     (with-temp-buffer
                       (insert-file-contents eaalm-connect-authinfo-file)
                       (buffer-string))))
      (should (equal #o600 (file-modes eaalm-connect-authinfo-file)))
      (should-not (string-search "wba-" (format "%S" messages))))))

(defun eaalm-test--mcp-step (entry lasts answer)
  "Run the Claude Code step where its entry for emacs-os-mcp is ENTRY.
ENTRY is the JSON of the entry, or nil for none.  LASTS says whether the
token outlives a login, and ANSWER is the user's to a question.  Return
the step's value, whether the entry was set again, and the report."
  (eaalm-test-with-directory directory
    (let* ((eaalm-connect-claude-config-file (expand-file-name "claude.json" directory))
           (emacs-os-commander-orchestrator-command '("claude"))
           (emacs-os-mcp-server-name "emacs")
           (emacs-os-mcp-token-file (expand-file-name "token" directory))
           (process-environment
            (cons (concat "XDG_RUNTIME_DIR=" (if lasts "/nowhere" directory))
                  process-environment))
           (set-again nil))
      (write-region (format "{\"mcpServers\": {%s}}"
                            (if entry (concat "\"emacs\": " entry) ""))
                    nil eaalm-connect-claude-config-file nil 'silent)
      (cl-letf (((symbol-function 'y-or-n-p) (lambda (_) answer))
                ((symbol-function 'display-buffer) #'ignore)
                ((symbol-function 'eaalm-connect--add-mcp-to-claude)
                 (lambda () (setq set-again t))))
        (eaalm-connect--start-report)
        (list (eaalm-test-with-programs '("claude") (eaalm-connect--mcp))
              set-again
              (with-current-buffer eaalm-connect--buffer-name
                (buffer-string)))))))

(ert-deftest eaalm-connect-a-copied-token-works-until-the-next-login ()
  "emacs-os-mcp makes a new token at each login, in the runtime directory.
An entry that reads it when it connects is right, and so is one that
runs the bridge to the unix socket, which reads it at each message.  One that holds a
copy still works today, so it is a note and an offer, not a failure;
with a token that is kept, a copy is as good as ever.  The copy itself
is a secret and shows up nowhere."
  (let ((reads "{\"type\": \"http\", \"headersHelper\": \"cat /run/x\"}")
        (bridge (concat "{\"type\": \"stdio\", \"command\": \"/src/tools/emacs-os-mcp-bridge\","
                        " \"args\": [\"--socket\", \"/run/x/door.sock\", \"--token-file\", \"/run/x/token\"]}"))
        (copy "{\"type\": \"http\", \"headers\": {\"Authorization\": \"Bearer s3cret\"}}"))
    (pcase-dolist (`(,entry ,lasts ,answer ,ok ,set-again ,says)
                   `((,reads nil nil t nil "  ok  ")
                     (,bridge nil nil t nil "  ok  ")
                     (,copy  t   nil t nil "  ok  ")
                     (,copy  nil t   t t   "  done  ")
                     (,copy  nil nil t nil "  note  ")
                     (nil    nil t   t t   "  done  ")
                     (nil    nil nil nil nil "  todo  ")))
      (ert-info ((format "entry: %s, lasts: %s, answer: %s" entry lasts answer))
        (pcase-let ((`(,value ,did ,report) (eaalm-test--mcp-step entry lasts answer)))
          (should (eq ok (and value t)))
          (should (eq set-again did))
          (should (string-search says report))
          (should-not (string-search "s3cret" report)))))))

;; Claude Code is optional: without it the agent runs in OpenCode,
;; which Workbench needs anyway.
;; A token made while Claude Code ran the agent opens no conversation in
;; OpenCode, and the commander's lines would then reach nobody.
(ert-deftest eaalm-connect-a-claude-code-token-does-not-start-opencode ()
  "Switching the agent to OpenCode needs a token that dispatches.
The check says so and how to fix it, and leaves ~/.authinfo alone."
  (let ((emacs-os-commander-orchestrator-command '("claude"))
        (emacs-os-commander-token-login "emacs-os-commander")
        (eaalm-connect-authinfo-file "~/.authinfo")
        (calls 0))
    (pcase-dolist (`(,programs ,listed ,status ,says)
                   '((("wb" "tmux" "opencode") "agent  repos /r" todo "wb server token revoke")
                     (("wb" "tmux" "opencode") "agent  repos /r  dispatch opencode" ok nil)
                     (("wb" "tmux" "opencode" "claude") "agent  repos /r" ok nil)))
      (ert-info ((format "on PATH: %s, listed: %s" programs listed))
        (cl-letf (((symbol-function 'eaalm-connect--token-saved-p) #'always)
                  ((symbol-function 'call-process)
                   (lambda (&rest _)
                     (setq calls (1+ calls))
                     (insert "emacs-os-commander-as-user  user (speaks as you)\n"
                             "emacs-os-commander  " listed "\n")
                     0)))
          (eaalm-test-with-programs programs
            (let ((line (eaalm-connect--check-token)))
              (should (eq status (car line)))
              (when says (should (string-search says (cadr line)))))))))
    (should (> calls 0))))

(ert-deftest eaalm-connect-without-claude-code-the-agent-runs-in-opencode ()
  "OpenCode alone is enough, and its config file is the user's.
Without Claude Code, connecting adds emacs-os-mcp to OpenCode's config
file and keeps every other server there, and the old file beside it.
Its token dispatches, since nothing listens in tmux.  The same holds
when Claude Code is installed but `eaalm-agent-program' chooses
OpenCode.  A
file with comments is not plain JSON: EaaLM leaves it alone and says
what to add."
  (eaalm-test-with-directory directory
    (let ((eaalm-connect-opencode-config-file
           (expand-file-name "opencode.json" directory))
          (emacs-os-commander-orchestrator-command '("claude"))
          (emacs-os-mcp-server-name "emacs")
          (emacs-os-mcp-token-file (expand-file-name "token" directory)))
      (cl-letf (((symbol-function 'y-or-n-p) #'always)
                ((symbol-function 'display-buffer) #'ignore)
                ((symbol-function 'emacs-os-mcp-opencode-setup)
                 (lambda (&rest _)
                   "\"emacs\": {\"type\": \"remote\", \"headers\": {\"Authorization\": \"Bearer {file:~/token}\"}}")))
        (eaalm-test-with-programs '("wb" "tmux" "opencode")
          (should (equal "opencode" (eaalm-connect-agent-program)))
          (should (string-search "runs in OpenCode"
                                 (cadr (eaalm-connect--check-programs))))
          ;; Nothing listens in tmux, so the commander's lines must open
          ;; the conversation themselves.
          (let ((emacs-os-commander-token-login "emacs-os-commander")
                (emacs-os-commander-directory directory))
            (should (member "--dispatch" (eaalm-connect--token-arguments)))
            (eaalm-test-with-programs '("wb" "tmux" "opencode" "claude")
              (should-not (member "--dispatch" (eaalm-connect--token-arguments)))
              ;; The user may keep the agent in OpenCode while Claude
              ;; Code is installed too.
              (let ((eaalm-agent-program "opencode"))
                (should (equal "opencode" (eaalm-connect-agent-program)))
                (should (string-search "runs in OpenCode"
                                       (cadr (eaalm-connect--check-programs))))
                (should (member "--dispatch" (eaalm-connect--token-arguments))))))
          (write-region "{\"model\": \"m\", \"mcp\": {\"servers\": {\"krita\": {\"type\": \"local\"}}}}"
                        nil eaalm-connect-opencode-config-file nil 'silent)
          (should (eq 'todo (car (eaalm-connect--check-mcp))))
          (eaalm-connect--start-report)
          (should (eaalm-connect--mcp))
          (should (eq 'ok (car (eaalm-connect--check-mcp))))
          (let ((config (eaalm-connect--opencode-config)))
            (should (equal "m" (alist-get 'model config)))
            (should (equal '(krita emacs)
                           (mapcar #'car (alist-get 'servers (alist-get 'mcp config))))))
          (should (file-exists-p (concat eaalm-connect-opencode-config-file "~")))
          (write-region "{\n  // mine\n  \"mcp\": {}\n}" nil
                        eaalm-connect-opencode-config-file nil 'silent)
          (eaalm-connect--start-report)
          (should-not (eaalm-connect--mcp))
          (should (string-search "// mine"
                                 (with-temp-buffer
                                   (insert-file-contents eaalm-connect-opencode-config-file)
                                   (buffer-string)))))))))

;; The commander starts Claude Code in a tmux session.  OpenCode's
;; background service runs the agent with no terminal, so nothing runs
;; in tmux on that path.
(ert-deftest eaalm-connect-needs-tmux-only-for-claude-code ()
  "With OpenCode alone, a machine without tmux connects.
When the agent runs in Claude Code, a missing tmux stops the
connection, since the agent's session could not start."
  (let ((emacs-os-commander-orchestrator-command '("claude")))
    (pcase-dolist (`(,programs ,agent ,status ,says)
                   '((("wb" "opencode") nil ok "runs in OpenCode")
                     (("wb" "opencode" "claude") "opencode" ok "runs in OpenCode")
                     (("wb" "opencode" "claude") nil todo "Not on PATH: tmux")
                     (("wb" "tmux" "opencode" "claude") nil ok "runs in Claude Code")))
      (ert-info ((format "on PATH: %s, eaalm-agent-program: %s" programs agent))
        (let ((eaalm-agent-program agent))
          (eaalm-test-with-programs programs
            (let ((line (eaalm-connect--check-programs)))
              (should (eq status (car line)))
              (should (string-search says (cadr line))))))))))

;; In OpenCode's background service nobody sits at a terminal, so the
;; agent's tool requests need an answer from Workbench's web page.  With
;; answers off, Workbench refuses them, and the agent cannot drive Emacs.
(ert-deftest eaalm-connect-in-opencode-the-web-page-answers-tool-requests ()
  "Only an agent in OpenCode needs answers on, and turning them on asks.
The check runs `wb server answers' with no argument, which only reads
the setting.  The fix runs `wb server answers on' after a yes and
nothing after a no.  Claude Code asks in its own terminal, so with it
the step does not apply and runs nothing."
  (let ((emacs-os-commander-orchestrator-command '("claude")))
    (pcase-dolist (`(,programs ,setting ,answer ,status ,ran ,goes-on)
                   '((("wb" "tmux" "opencode") "on" nil ok
                      (("server" "answers")) t)
                     (("wb" "tmux" "opencode") "off (default)" nil todo
                      (("server" "answers")) nil)
                     (("wb" "tmux" "opencode") "off (default)" t todo
                      (("server" "answers") ("server" "answers" "on")
                       ("server" "answers"))
                      t)
                     (("wb" "tmux" "opencode" "claude") "off (default)" t nil
                      () t)))
      (ert-info ((format "on PATH: %s, answers: %s, answer: %s"
                         programs setting answer))
        (let ((ran-wb nil))
          (cl-letf (((symbol-function 'y-or-n-p) (lambda (_) answer))
                    ((symbol-function 'display-buffer) #'ignore)
                    ((symbol-function 'call-process)
                     (lambda (_program _infile buffer _display &rest args)
                       (push args ran-wb)
                       (when (equal args '("server" "answers" "on"))
                         (setq setting "on"))
                       (when buffer
                         (insert "answering prompts from the web app: " setting "\n"))
                       0)))
            (eaalm-test-with-programs programs
              (should (eq status (car (eaalm-connect--check-answers))))
              (setq ran-wb nil)
              (eaalm-connect--start-report)
              (should (eq goes-on
                          (eaalm-connect--step #'eaalm-connect--check-answers
                                               #'eaalm-connect--fix-answers)))
              (should (equal ran (reverse ran-wb))))))))))

(ert-deftest eaalm-connect-says-which-sandboxed-agents-can-run ()
  "A profile that cannot run is a step to do, not a broken Workbench.
`wb profiles' exits 1 then, with its verdicts all the same; only a
Workbench that prints none is too old for sandbox profiles."
  (should (equal (eaalm-connect--profiles-lines
                  1 (concat "[{\"profile\":\"mail\",\"ok\":false,"
                            "\"why\":\"no network namespace (update)\"},"
                            "{\"profile\":\"browse\",\"ok\":true}]"))
                 '((todo "Workbench, mail: cannot run: no network namespace (update)")
                   (ok "Workbench, browse: ok"))))
  (should (eq 'note (caar (eaalm-connect--profiles-lines 0 "[]"))))
  (should (string-match-p "too old"
                          (cadar (eaalm-connect--profiles-lines
                                  2 "wb: error: invalid choice\n")))))

;;; eaalm-test-eaalm-connect.el ends here
