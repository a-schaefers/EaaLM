;;; eaalm-test-eaalm-doctor.el --- The doctor  -*- lexical-binding: t; -*-

;;; Commentary:

;; `eaalm-doctor' says what is missing or wrong, and bin/eaalm doctor
;; says it with an exit code a script can act on.  Its checks are
;; EaaLM's own: the manual's table of programs, and `eaalm-connect''s.

;;; Code:

(require 'eaalm-helper)
(require 'eaalm-doctor)

;; The two packages `eaalm-connect' joins, which are not installed here.
(defvar emacs-os-commander-url)
(defvar emacs-os-commander-orchestrator-command)
(provide 'emacs-os-commander)
(provide 'emacs-os-mcp)

;; init.el's boot functions and variables, as bin/eaalm has them.
(eaalm-doctor--define-boot)

(ert-deftest eaalm-doctor-finds-builds-older-than-their-source ()
  "A source that changed after its build loads uncompiled, or old.
A local clone is left out: you edit it, so it is newer all the time."
  (eaalm-test-with-directory directory
    (let ((sources (expand-file-name "sources/" directory))
          (builds (expand-file-name "builds/" directory))
          (clone (expand-file-name "clone/" directory)))
      (dolist (package '("fresh" "stale"))
        (make-directory (expand-file-name package sources) t)
        (make-directory (expand-file-name package builds) t)
        (let ((el (expand-file-name (concat package "/" package ".el") sources))
              (elc (expand-file-name (concat package "/" package ".elc") builds)))
          ;; Elpaca links each file of the build to the source.
          (write-region "" nil el nil 'silent)
          (make-symbolic-link el (concat (file-name-sans-extension elc) ".el"))
          (write-region "" nil elc nil 'silent)
          (set-file-times el (encode-time '(0 0 12 1 1 2026 nil nil t)))
          (set-file-times elc (encode-time
                               (if (equal package "stale")
                                   '(0 0 12 1 1 2025 nil nil t)
                                 '(0 0 12 1 1 2027 nil nil t))))))
      ;; A local clone, as stale, but outside the sources.
      (make-directory clone t)
      (make-directory (expand-file-name "mine" builds) t)
      (write-region "" nil (expand-file-name "mine.el" clone) nil 'silent)
      (make-symbolic-link (expand-file-name "mine.el" clone)
                          (expand-file-name "mine/mine.el" builds))
      (write-region "" nil (expand-file-name "mine/mine.elc" builds) nil 'silent)
      (set-file-times (expand-file-name "mine/mine.elc" builds)
                      (encode-time '(0 0 12 1 1 2025 nil nil t)))
      (should (equal '("stale") (eaalm-doctor-stale-builds builds sources))))))

(defun eaalm-test--programs-table ()
  "Return the first two cells of each row of the manual's programs table."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "docs/modules.org" eaalm-test-root))
    (re-search-forward "^\\* Programs it uses$")
    (let ((rows nil))
      (while (re-search-forward "^|\\([^-].*\\)|$" nil t)
        (let ((cells (mapcar #'string-trim (split-string (match-string 1) "|"))))
          (push (list (nth 0 cells) (nth 1 cells)) rows)))
      ;; Without the header.
      (cdr (nreverse rows)))))

(ert-deftest eaalm-doctor-checks-the-programs-the-manual-lists ()
  "The table in Modules is the one list of programs: the doctor has its
rows, in its order, so a program added to one is added to the other."
  (should (equal (eaalm-test--programs-table)
                 (mapcar (lambda (row) (list (car row) (cadr row)))
                         eaalm-doctor-programs))))

(ert-deftest eaalm-doctor-takes-a-group-name-for-its-modules ()
  "A group name such as init-devops is no misspelling, and the modules
it stands for count as on when the doctor checks without Emacs running."
  (let ((boot-enabled-modules '(init-devops init-no-such-module))
        (boot-module-groups '((init-devops init-terraform init-nix)))
        (boot-log nil)
        (boot-skipped nil)
        (eaalm-doctor--offline t))
    (let ((texts (mapcar #'cadr (eaalm-doctor--boot-lines))))
      (should-not (seq-some (lambda (text) (string-search "init-devops" text))
                            texts))
      (should (seq-some (lambda (text) (string-search "init-no-such-module" text))
                        texts)))
    (should (eaalm-doctor--module-on-p 'init-terraform))))

(ert-deftest eaalm-doctor-a-todo-is-exit-2-a-note-exit-1 ()
  "A program EaaLM needs is a todo; another, a note; one for a module
that is off, nothing.  One your login shell finds says where it is.
bin/eaalm doctor exits with the worst: 2, 1 or 0.  A check that fails
is a todo, not a doctor that fails."
  (eaalm-test-with-directory shell
    (write-region "" nil (expand-file-name "rg" shell) nil 'silent)
    (set-file-modes (expand-file-name "rg" shell) #o755)
    (let ((eaalm-doctor-programs
           '(("git" "builds" :programs ("git") :needed t)
             ("rg" "search" :programs ("rg") :module init-completion)
             ("mpv" "music" :programs ("mpv") :module init-media)))
          (boot-log '((init-completion 0.1 nil)))
          (eaalm-doctor--offline nil))
      (pcase-dolist (`(,programs ,shell-path ,statuses ,code ,says)
                     `((("git" "rg" "mpv") nil (ok ok) 0 nil)
                       (("rg" "mpv") nil (todo ok) 2 "git is not on PATH")
                       (("git") nil (ok note) 1 "rg is not on PATH")
                       (("git") (,shell) (ok note) 1 "eaalm-path-insert")))
        (ert-info ((format "on PATH: %s, in the shell: %s" programs shell-path))
          (cl-letf (((symbol-function 'eaalm-doctor--shell-path)
                     (lambda () shell-path)))
            (let ((lines (eaalm-test-with-programs programs
                           (eaalm-doctor-check-programs))))
              (should (equal statuses (mapcar #'car lines)))
              (should (eql code (eaalm-doctor-exit-code lines)))
              (when says
                (should (seq-some (lambda (line) (string-search says (cadr line)))
                                  lines)))))))))
  (let ((lines (eaalm-doctor--run (lambda () (error "Boom")))))
    (should (eq 'todo (caar lines)))
    (should (eql 2 (eaalm-doctor-exit-code lines)))))

(ert-deftest eaalm-doctor-wants-tmux-only-for-claude-code ()
  "The doctor's tmux row agrees with `eaalm-connect': tmux is a todo
when the agent runs in Claude Code, and not checked with OpenCode
alone.  The sandbox's own rows check it when that module is on."
  (let ((eaalm-doctor-programs (list (assoc "=tmux=" eaalm-doctor-programs)))
        (eaalm-doctor--offline nil))
    (pcase-dolist (`(,programs ,agent ,statuses)
                   '((("wb" "opencode" "claude") nil (todo))
                     (("wb" "opencode") nil ())
                     (("wb" "opencode" "claude") "opencode" ())))
      (ert-info ((format "on PATH: %s, eaalm-agent-program: %s" programs agent))
        (let ((eaalm-agent-program agent))
          (cl-letf (((symbol-function 'eaalm-doctor--shell-path) #'ignore)
                    ((symbol-function 'eaalm-doctor--module-on-p) #'always))
            (eaalm-test-with-programs programs
              (should (equal statuses
                             (mapcar #'car (eaalm-doctor-check-programs)))))))))))

(ert-deftest eaalm-doctor-says-what-eaalm-connect-would-stop-at ()
  "The doctor runs `eaalm-connect''s own checks, doing nothing: what
the doctor has to do is what `eaalm-connect' reports when told no."
  (pcase-dolist (`(,missing ,says)
                 '((chat "Workbench's chat does not listen")
                   (mcp "Claude Code does not know emacs-os-mcp")
                   (token "No agent token for the commander")))
    (ert-info ((format "missing: %s" missing))
      (let ((emacs-os-commander-orchestrator-command '("claude"))
            (emacs-os-commander-url "http://localhost:8090")
            (asked nil))
        (cl-letf (((symbol-function 'y-or-n-p) (lambda (_) (setq asked t) nil))
                  ((symbol-function 'display-buffer) #'ignore)
                  ((symbol-function 'eaalm-connect--chat-listening-p)
                   (lambda () (not (eq missing 'chat))))
                  ((symbol-function 'eaalm-connect--claude-entry)
                   (lambda () (and (not (eq missing 'mcp)) 'reads)))
                  ((symbol-function 'eaalm-connect--token-saved-p)
                   (lambda () (not (eq missing 'token))))
                  ((symbol-function 'eaalm-connect--orchestrator-running-p)
                   (lambda () t))
                  ((symbol-function 'eaalm-connect--commander-lines) #'ignore)
                  ((symbol-function 'eaalm-connect--workbench-lines) #'ignore)
                  ((symbol-function 'eaalm-connect--ask-emacs-os-mcp) #'ignore)
                  ((symbol-function 'eaalm-connect--ask-commander) #'ignore)
                  ((symbol-function 'eaalm-connect--ask-workbench) #'ignore)
                  ((symbol-function 'eaalm-doctor--module-on-p) (lambda (_) t)))
          (eaalm-test-with-programs '("wb" "tmux" "opencode" "claude")
            (let ((todo (seq-filter (lambda (line) (eq (car line) 'todo))
                                    (eaalm-doctor-check-workbench))))
              (should-not asked)
              (should (equal 1 (length todo)))
              (should (string-prefix-p says (cadar todo)))
              (eaalm-connect)
              (should (string-search (cadar todo)
                                     (with-current-buffer eaalm-connect--buffer-name
                                       (buffer-string)))))))))))

;;; eaalm-test-eaalm-doctor.el ends here
