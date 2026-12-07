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
                ((symbol-function 'eaalm-connect--claude-knows-mcp-p) (done-p 'mcp))
                ((symbol-function 'eaalm-connect--add-mcp-to-claude) (do-it 'mcp))
                ((symbol-function 'eaalm-connect--token-saved-p) (done-p 'token))
                ((symbol-function 'eaalm-connect--make-token) (do-it 'token))
                ((symbol-function 'emacs-os-commander-start-orchestrator)
                 (lambda () (funcall (do-it 'orchestrator)) "Started it"))
                ((symbol-function 'emacs-os-commander) #'ignore))
        (eaalm-test-with-programs (unless (memq 'programs missing)
                                    '("wb" "tmux" "claude"))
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

;;; eaalm-test-eaalm-connect.el ends here
