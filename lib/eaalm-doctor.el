;;; eaalm-doctor.el --- What is missing or wrong, and what to do  -*- lexical-binding: t; -*-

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

;; `M-x eaalm-doctor' checks this EaaLM and says, a line each, what is
;; ok, what is worth a note and what is to do, with what to do.  It
;; changes nothing.  `eaalm-doctor-lines' returns the same lines as data,
;; (STATUS TEXT) each, for the agent.
;;
;; What it checks, each only where it applies (a module's programs only
;; when the module is on):
;;
;;   Emacs      the version, native compilation, tree-sitter
;;   Programs   those of the manual's "Programs it uses"
;;              (`eaalm-doctor-programs'), and whether one that Emacs
;;              cannot find is on your login shell's PATH
;;   Grammars   every tree-sitter grammar installed loads
;;   Packages   builds older than their source, failed installs, packages
;;              nothing uses, and the pins
;;   Your configuration
;;              modules that failed or were skipped, names that are no
;;              module, old variable names in the personal file, a user
;;              file older than its template, a password file others read
;;   Workbench  `eaalm-connect''s checks, doing nothing
;;
;; bin/eaalm doctor runs it in `emacs --batch' (`eaalm-doctor-batch'),
;; without starting the configuration: it loads init.el's definitions
;; and the personal file, and reads the rest from the disk.  So it works
;; when Emacs does not start, starts no server, and moves no package.
;; What only a running EaaLM knows (the modules' errors, Elpaca's failed
;; orders, the packages nothing uses) is M-x eaalm-doctor's.
;; bin/eaalm info prints the facts a bug report needs
;; (`eaalm-doctor-info-batch').

;;; Code:

(require 'cl-lib)
(require 'seq)
(require 'subr-x)
(require 'eaalm-channel)
(require 'eaalm-connect)

(defvar boot-log)
(defvar boot-skipped)
(defvar boot-enabled-modules)
(defvar boot-module-groups)
(defvar boot-disabled-modules)
(defvar boot-disabled-packages)
(defvar boot-optional-modules)
(defvar boot-modules-directory)
(defvar boot-personal-file)
(defvar boot-lisp-directory)
(defvar boot-user-file)
(defvar boot-user-template)
(defvar boot-old-names)
(defvar eaalm-keys)
(defvar eaalm-mail-program)
(defvar eaalm-disabled-defaults)
(defvar eaalm-enabled-defaults)
(declare-function boot--enabled-modules "init" ())
(declare-function boot-loaded-p "init" (module))
(declare-function boot-wanted-p "init" (module))
(declare-function boot-personal "init" ())
(declare-function boot--contrib-p "init" (module))
(declare-function boot--requires "init" (module))
(declare-function boot--file "init" (module))
(declare-function elpaca--queued "elpaca" (&optional n))
(declare-function elpaca<-status "elpaca" (e))
(declare-function treesit-available-p "treesit.c" ())
(declare-function treesit-language-available-p "treesit.c" (language &optional detail))

(defconst eaalm-doctor--buffer-name "*eaalm-doctor*"
  "Name of the buffer the doctor's report goes to.")

;;;; The programs

(defconst eaalm-doctor-programs
  '(("Emacs 31 or newer" "everything")
    ("=git=, a C compiler" "Elpaca builds the packages; tree-sitter grammars"
     :programs ("git" ("cc" "gcc" "clang")) :needed t)
    ("OpenCode (=opencode=)" "Workbench's subagents; the agent, without Claude Code"
     :programs ("opencode") :needed t :module init-ai)
    ("the Claude Code CLI (=claude=)" "the agent, when it is installed"
     :programs ("claude") :module init-ai)
    ("Workbench (=wb=)" "the agent's plugin, its subagents, sandboxed agents"
     :programs ("wb") :needed t :module init-ai)
    ("=tmux=" "keeps the agent running, when it runs in Claude Code"
     :programs ("tmux") :needed t :module init-ai :agent "claude")
    ("ripgrep (=rg=)" "file finding, project search"
     :programs ("rg") :module init-completion)
    ("Universal Ctags (=ctags=)" "definitions without a language server"
     :programs ("ctags") :module init-code)
    ("=man-pages=" "~C-c C-d m~ in C and C++")
    ("language servers, linters" "exact definitions, completion, diagnostics")
    ("debug adapters, or gdb, pdb and the like" "~F7~")
    ("=sbcl=" "Common Lisp through SLIME"
     :programs ("sbcl") :module init-lisp)
    ("=mpv=" "music and video"
     :programs ("mpv") :module init-media)
    ("=mbsync= (isync) or =mpop=, =notmuch=" "your mail on disk, by IMAP or by POP"
     :programs (("mbsync" "mpop") "notmuch") :module init-comms
     :when eaalm-mail-fetch-flag)
    ("embr's browser (its own setup)" "=M-x embr-browse=")
    ("a language's own program" "running Org's code blocks")
    ("Enchant, a dictionary, =pkg-config=" "spelling"
     :programs ("pkg-config") :module init-spelling)
    ("=pandoc=, a TeX distribution" "Markdown to other formats, PDF"
     :programs ("pandoc") :module init-markdown)
    ("a TeX distribution, Ghostscript (=gs=)" "LaTeX, its PDF and pictures"
     :programs ("latex" "gs") :module init-latex)
    ("ripgrep (=rg=)" "the project search of Actions"
     :programs ("rg") :module init-actions)
    ("your languages' formatters, =diff=" "format on save"
     :programs ("diff") :module init-format)
    ("=direnv=" "a project's environment"
     :programs ("direnv") :module init-direnv)
    ("=docker= or =podman=, =kubectl=" "containers, Kubernetes"
     :programs (("docker" "podman")) :module init-containers)
    ("=sqlite3=, =psql=, =mysql=" "your databases"
     :programs (("sqlite3" "psql" "mysql")) :module init-database)
    ("=terraform-ls= or =tofu-ls=" "Terraform"
     :programs (("terraform-ls" "tofu-ls")) :module init-terraform)
    ("=nixd= or =nil=" "Nix"
     :programs (("nixd" "nil")) :module init-nix)
    ("=ansible-language-server=, =ansible-doc=" "Ansible"
     :programs ("ansible-language-server" "ansible-doc") :module init-ansible)
    ("=systemd-lsp=, =just-lsp=" "systemd units and justfiles"
     :programs (("systemd-lsp" "just-lsp")) :module init-sysadmin)
    ("=godot=" "running and debugging a Godot game"
     :programs ("godot") :module init-godot)
    ("=jupytext=, =R=, =julia=" "notebooks, R and Julia")
    ("=ghc=, =ocaml=, =elm=, =gleam=" "functional languages")
    ("=guile= or =racket=" "Scheme and Racket"
     :programs (("guile" "racket")) :module init-schemes)
    ("=zig=, =nim=, =nasm=, =cmake=, =gdb=" "systems languages")
    ("=flutter=, =dart=, =swift=" "mobile languages")
    ("=mutool= or =gs=, =pdftotext=, =unzip=" "PDF and EPUB"
     :programs (("mutool" "gs") "pdftotext" "unzip") :module init-reading)
    ("=curl=" "feeds"
     :programs ("curl") :module init-feeds)
    ("=gpg=, =pass=" "passwords"
     :programs ("gpg" "pass") :module init-passwords)
    ("=bwrap= (bubblewrap), =tmux=, Linux" "sandboxed copies of Emacs"
     :programs ("bwrap" "tmux") :module init-sandbox :system gnu/linux)
    ("=sandbox-exec=, =tmux=, macOS" "the mail sandbox on a Mac"
     :programs ("sandbox-exec" "tmux") :module init-sandbox :system darwin)
    ("=pasta= (passt)" "the web in the browse sandbox"
     :programs ("pasta") :module init-sandbox :system gnu/linux)
    ("=Xwayland=" "a sandboxed Emacs in a window of its own")
    ("=osascript=, macOS" "the new-mail notice on a Mac"
     :programs ("osascript") :module init-comms :system darwin
     :when eaalm-mail-fetch-flag)
    ("=python3=" "emacs-os-mcp's check and its socket bridge"
     :programs ("python3") :module init-ai)
    ("ImageMagick, P052 (fonts-urw-base35)"
     "the website's cards, when you build it yourself"))
  "The manual's \"Programs it uses\", a row each: (LABEL PURPOSE . PLIST).
LABEL and PURPOSE are the table's first two cells, and a test keeps
them the same.  PLIST says what to check:
`:programs'  a list of programs, each a name or a list of names of
             which any one will do; without it, nothing is checked (a
             row of many programs, or none in particular)
`:needed'    non-nil when EaaLM needs them: missing is a todo, not a note
`:module'    the module they are for: checked only when it is on
`:system'    the `system-type' they are for
`:when'      a variable that must be non-nil for them to be needed
`:agent'     the program the agent must run in, \"claude\" or
             \"opencode\" (`eaalm-connect-agent-program')")

(defvar eaalm-doctor--offline nil
  "Non-nil means no boot ran here: `eaalm-doctor-batch' set things up.
Then a module is on when the personal file wants it, not when it
loaded.")

(defvar eaalm-doctor--login-path t
  "The directories of PATH in your login shell, or t before they are known.")

(defun eaalm-doctor--plain (text)
  "Return TEXT, a cell of the manual's tables, without its Org markup."
  (replace-regexp-in-string "[=~]" "" text))

(defun eaalm-doctor--module-on-p (module)
  "Return t if MODULE is on: loaded, or, offline, wanted."
  (if eaalm-doctor--offline
      (and (boot-wanted-p module)
           (or (not (boot--contrib-p module))
               (memq module (boot--enabled-modules)))
           t)
    (and (fboundp 'boot-loaded-p) (boot-loaded-p module))))

(defun eaalm-doctor--applies-p (plist)
  "Return t if the programs of a row with PLIST are to be checked here."
  (let ((module (plist-get plist :module))
        (system (plist-get plist :system))
        (flag (plist-get plist :when))
        (agent (plist-get plist :agent)))
    (and (plist-get plist :programs)
         (or (not module) (eaalm-doctor--module-on-p module))
         (or (not system) (eq system system-type))
         (or (not flag) (and (boundp flag) (symbol-value flag)))
         (or (not agent) (equal agent (eaalm-connect-agent-program)))
         t)))

(defun eaalm-doctor--names (need)
  "Return NEED, a program or a list of programs, as text."
  (if (stringp need) need (string-join need " or ")))

(defun eaalm-doctor--found-p (need)
  "Return t if NEED, a program or a list of any of them, is on PATH."
  (and (seq-some #'executable-find (ensure-list need)) t))

(defun eaalm-doctor--shell-path ()
  "Return the directories of PATH in your login shell, or nil.
Asked once, with one shell rather than one for each program, since
starting a login shell may take a while."
  (when (eq eaalm-doctor--login-path t)
    (setq eaalm-doctor--login-path
          (let ((shell (getenv "SHELL")))
            (when (and shell (file-executable-p shell))
              (with-temp-buffer
                (call-process shell nil '(t nil) nil "-lic"
                              "printf '\\n@@%s@@\\n' \"$PATH\"")
                (goto-char (point-min))
                (when (re-search-forward "^@@\\(.*\\)@@$" nil t)
                  (split-string (match-string 1) ":" t)))))))
  eaalm-doctor--login-path)

(defun eaalm-doctor--in-shell (need)
  "Return the directory where your login shell finds NEED, or nil.
NEED is a program or a list of any of them."
  (when-let* ((path (eaalm-doctor--shell-path))
              (file (seq-some (lambda (program)
                                (locate-file program path nil
                                             #'file-executable-p))
                              (ensure-list need))))
    (directory-file-name (file-name-directory file))))

(defun eaalm-doctor--program-lines (row)
  "Return the lines for ROW of `eaalm-doctor-programs'."
  (pcase-let* ((`(,label ,purpose . ,plist) row)
               (missing (seq-remove #'eaalm-doctor--found-p
                                    (plist-get plist :programs))))
    (if (null missing)
        (list (list 'ok (format "%s: %s" (eaalm-doctor--plain label)
                                (eaalm-doctor--plain purpose))))
      (mapcar
       (lambda (need)
         (let ((directory (eaalm-doctor--in-shell need)))
           (if directory
               (list 'note
                     (format "%s is in %s, on your shell's PATH but not Emacs's: add \"%s\" to eaalm-path-insert in ~/.personal.el"
                             (eaalm-doctor--names need)
                             (abbreviate-file-name directory)
                             (abbreviate-file-name directory)))
             (list (if (plist-get plist :needed) 'todo 'note)
                   (format "%s is not on PATH, for %s: see the manual's Programs it uses"
                           (eaalm-doctor--names need)
                           (eaalm-doctor--plain purpose))))))
       missing))))

;;;; The checks

(defun eaalm-doctor-check-emacs ()
  "Return the lines for Emacs itself."
  (list (if (>= emacs-major-version 31)
            (list 'ok (format "Emacs %s" emacs-version))
          (list 'todo (format "Emacs %s is too old: EaaLM needs 31 or newer (see the manual's Install)"
                              emacs-version)))
        (if (native-comp-available-p)
            (list 'ok "Native compilation")
          (list 'note "This Emacs is built without native compilation: Lisp runs slower"))
        (if (and (fboundp 'treesit-available-p) (treesit-available-p))
            (list 'ok "Tree-sitter")
          (list 'todo "This Emacs is built without tree-sitter: languages get no highlighting or indentation from it"))))

(defun eaalm-doctor-check-programs ()
  "Return the lines for the programs of `eaalm-doctor-programs'."
  (setq eaalm-doctor--login-path t)
  (mapcan #'eaalm-doctor--program-lines
          (seq-filter (lambda (row) (eaalm-doctor--applies-p (cddr row)))
                      eaalm-doctor-programs)))

(defun eaalm-doctor--grammar-languages (directory)
  "Return the languages of the tree-sitter grammars in DIRECTORY."
  (when (file-directory-p directory)
    (mapcar (lambda (file)
              (string-match "\\`libtree-sitter-\\(.+\\)\\.[a-z]+\\'" file)
              (intern (match-string 1 file)))
            (directory-files directory nil
                             "\\`libtree-sitter-.+\\.\\(?:so\\|dylib\\|dll\\)\\'"))))

(defun eaalm-doctor-check-grammars ()
  "Return the lines for the tree-sitter grammars installed."
  (when (and (fboundp 'treesit-available-p) (treesit-available-p))
    (let* ((languages (eaalm-doctor--grammar-languages
                       (locate-user-emacs-file "tree-sitter")))
           (broken (seq-keep (lambda (language)
                               (let ((detail (treesit-language-available-p
                                              language t)))
                                 (unless (car detail)
                                   (cons language (cdr detail)))))
                             languages)))
      (append
       (when (> (length languages) (length broken))
         (list (list 'ok (format "%d tree-sitter grammars load"
                                 (- (length languages) (length broken))))))
       (mapcar (lambda (entry)
                 (list 'todo (format "The %s grammar does not load (%S): M-x treesit-install-language-grammar %s"
                                     (car entry) (cdr entry) (car entry))))
               broken)))))

(defun eaalm-doctor-stale-builds (builds sources)
  "Return the packages in BUILDS compiled before their source changed.
BUILDS and SOURCES are Elpaca's directories.  A build whose files are
not in SOURCES is a local clone, which you edit: it is left out."
  (let ((sources (file-name-as-directory (file-truename sources))))
    (seq-keep
     (lambda (build)
       (when (and (file-directory-p build)
                  (seq-some
                   (lambda (elc)
                     (let ((el (concat (file-name-sans-extension elc) ".el")))
                       (and (file-exists-p el)
                            (file-in-directory-p (file-truename el) sources)
                            (file-newer-than-file-p el elc))))
                   (directory-files build t "\\.elc\\'")))
         (file-name-nondirectory build)))
     (and (file-directory-p builds)
          (directory-files builds t directory-files-no-dot-files-regexp)))))

(defun eaalm-doctor--elpaca-lines ()
  "Return the lines for Elpaca's builds and, once it ran, its orders."
  (let ((stale (eaalm-doctor-stale-builds (eaalm-channel--directory "builds")
                                          (eaalm-channel--directory "sources")))
        (failed (and (fboundp 'elpaca--queued)
                     (cl-loop for (id . e) in (elpaca--queued)
                              when (eq (elpaca<-status e) 'failed)
                              collect (symbol-name id))))
        (unused (and (fboundp 'elpaca--queued) after-init-time
                     (eaalm-prune--unused))))
    (append
     (cond (stale
            (list (list 'todo (format "Built before their source changed, so they load uncompiled: %s.  M-x elpaca-rebuild rebuilds one"
                                      (string-join stale ", ")))))
           ((file-directory-p (eaalm-channel--directory "builds"))
            (list (list 'ok "Every package is built from its source"))))
     (when failed
       (list (list 'todo (format "Failed to install: %s.  M-x elpaca-log says why"
                                 (string-join failed ", ")))))
     (when unused
       (list (list 'note (format "%d package directories nothing uses: M-x eaalm-prune deletes them"
                                 (length unused))))))))

(defun eaalm-doctor--pins-lines ()
  "Return the lines for the channel and the pins."
  (let ((pins (eaalm-channel--pins)))
    (cond
     ((not (and pins (file-directory-p (eaalm-channel--directory "sources"))))
      nil)
     ((null eaalm-channel)
      (list (list 'note "No package channel chosen yet: M-x eaalm-setup asks")))
     ((not (eaalm-channel--applied-p))
      (list (list 'note (format "The pins changed since Emacs last started: a restart moves the packages (%s)"
                                eaalm-channel))))
     (t
      (let ((pending (eaalm-channel--pending
                      (if (eq eaalm-channel 'rolling)
                          pins
                        (eaalm-channel--merged-pins pins)))))
        (if pending
            (list (list 'note (format "Not where %s wants them: %s.  Delete %s and restart to move them"
                                      eaalm-channel
                                      (mapconcat (lambda (pin) (symbol-name (car pin)))
                                                 pending ", ")
                                      (abbreviate-file-name
                                       (eaalm-channel--stamp-file)))))
          (list (list 'ok (format "The packages are where %s wants them"
                                  eaalm-channel)))))))))

(defun eaalm-doctor-check-packages ()
  "Return the lines for the packages: builds, orders and pins."
  (append (eaalm-doctor--elpaca-lines)
          (eaalm-doctor--pins-lines)))

(defun eaalm-doctor--boot-lines ()
  "Return the lines for what `boot' logged and skipped."
  (append
   (cl-loop for (module _ error) in boot-log
            when error
            collect (list 'todo (format "%s failed to load: %s.  See the manual's Loading fails"
                                        (if (eq module 'personal)
                                            "Your personal file"
                                          (format "Module %s" module))
                                        (error-message-string error))))
   (unless eaalm-doctor--offline
     (cl-loop for module in boot-skipped
              for missing = (and (boot-wanted-p module)
                                 (seq-remove #'boot-loaded-p
                                             (boot--requires module)))
              when missing
              collect (list 'todo (format "Module %s was skipped: it needs %s, which did not load"
                                          module (mapconcat #'symbol-name missing ", ")))))
   (cl-loop for module in boot-enabled-modules
            unless (or (memq module boot-optional-modules)
                       (assq module boot-module-groups)
                       (file-exists-p (concat (boot--file module) ".el")))
            collect (list 'todo (format "boot-enabled-modules names %s, which is no module: misspelled?"
                                        module)))))

(defun eaalm-doctor--old-names-lines ()
  "Return a line for each old variable name the personal file uses."
  (let ((file (expand-file-name boot-personal-file)))
    (when (file-readable-p file)
      (with-temp-buffer
        (insert-file-contents file)
        (with-syntax-table emacs-lisp-mode-syntax-table
          (cl-loop for (old . new) in boot-old-names
                   when (progn (goto-char (point-min))
                               (re-search-forward
                                (concat "\\_<" (regexp-quote (symbol-name old)) "\\_>")
                                nil t))
                   collect (list 'note (format "%s sets %s, an old name: rename it %s"
                                               (abbreviate-file-name file) old new))))))))

(defun eaalm-doctor--user-file-lines ()
  "Return a line when the user file is older than its template."
  (when (and (file-exists-p boot-user-file)
             (file-newer-than-file-p boot-user-template boot-user-file))
    (list (list 'note "user-defaults.el changed after your user file was made: M-x boot-user-file-diff shows what is new"))))

(defun eaalm-doctor--secret-files-lines ()
  "Return a line for each password file that others may read.
Only its mode is looked at, never what it holds."
  (cl-loop for source in (bound-and-true-p auth-sources)
           for file = (and (stringp source) (expand-file-name source))
           when (and file (file-exists-p file)
                     (not (zerop (logand (file-modes file) #o077))))
           collect (list 'todo (format "%s can be read by others: chmod 600 %s"
                                       (abbreviate-file-name file)
                                       (abbreviate-file-name file)))))

(defun eaalm-doctor-check-configuration ()
  "Return the lines for your configuration: modules, names, files."
  (let ((lines (append (eaalm-doctor--boot-lines)
                       (eaalm-doctor--old-names-lines)
                       (eaalm-doctor--user-file-lines)
                       (eaalm-doctor--secret-files-lines))))
    (or lines
        (list (list 'ok (if eaalm-doctor--offline
                            "Your personal file loads"
                          "Every module that is on loaded"))))))

(defun eaalm-doctor--emacs-os-mcp-lines ()
  "Return the lines of emacs-os-mcp's own check, waiting for it.
Only where the server is not this Emacs: here, it would wait for itself."
  (let* ((lines t)
         (process (eaalm-connect--ask-emacs-os-mcp
                   (lambda (these) (setq lines these))))
         (until (+ (float-time) 30)))
    (while (and process (eq lines t) (< (float-time) until))
      (accept-process-output process 0.5))
    (if (listp lines) lines nil)))

(defun eaalm-doctor-check-workbench ()
  "Return the lines of `eaalm-connect''s checks, when the AI module is on."
  (when (eaalm-doctor--module-on-p 'init-ai)
    (if (and (require 'emacs-os-commander nil t)
             (require 'emacs-os-mcp nil t))
        (append (eaalm-connect-check-lines)
                (when noninteractive
                  (eaalm-doctor--emacs-os-mcp-lines)))
      (list (list 'note "emacs-os-mcp and the commander are not installed yet: Emacs installs them when it starts")))))

(defvar eaalm-doctor-checks
  '(("Emacs" . eaalm-doctor-check-emacs)
    ("Programs" . eaalm-doctor-check-programs)
    ("Tree-sitter grammars" . eaalm-doctor-check-grammars)
    ("Packages" . eaalm-doctor-check-packages)
    ("Your configuration" . eaalm-doctor-check-configuration)
    ("Workbench" . eaalm-doctor-check-workbench))
  "The doctor's checks, in order: (TITLE . FUNCTION).
FUNCTION returns a list of lines, (STATUS TEXT) each, STATUS being ok,
note or todo.  It changes nothing.")

(defun eaalm-doctor--run (check)
  "Return the lines of CHECK, a function; a check that fails is a todo."
  (condition-case error
      (funcall check)
    (error (list (list 'todo (format "The check %s failed: %s"
                                     check (error-message-string error)))))))

;;;###autoload
(defun eaalm-doctor-lines ()
  "Return the doctor's lines: (STATUS TEXT) each, STATUS ok, note or todo.
They are those of every check in `eaalm-doctor-checks', in order."
  (mapcan (lambda (check) (eaalm-doctor--run (cdr check)))
          eaalm-doctor-checks))

(defun eaalm-doctor-exit-code (lines)
  "Return the exit code for LINES: 0 all ok, 1 a note, 2 a todo."
  (cond ((assq 'todo lines) 2)
        ((assq 'note lines) 1)
        (t 0)))

(defun eaalm-doctor--summary (lines)
  "Return the sentence that sums LINES up."
  (let ((todo (seq-count (lambda (line) (eq (car line) 'todo)) lines))
        (note (seq-count (lambda (line) (eq (car line) 'note)) lines)))
    (if (zerop (+ todo note))
        "All is well."
      (format "%d to do, %d to note." todo note))))

;;;; The report

(defun eaalm-doctor--label (status)
  "Return the column that shows STATUS."
  (pcase status
    ('ok   (propertize "  ok    " 'face 'success))
    ('note (propertize "  note  " 'face 'warning))
    (_     (propertize "  todo  " 'face 'error))))

(defun eaalm-doctor--insert (lines)
  "Insert LINES, each (STATUS TEXT), at the end of the report."
  (with-current-buffer (get-buffer-create eaalm-doctor--buffer-name)
    (let ((inhibit-read-only t))
      (save-excursion
        (goto-char (point-max))
        (pcase-dolist (`(,status ,text) lines)
          (insert (eaalm-doctor--label status) text "\n"))))))

(defun eaalm-doctor--fill ()
  "Write the report in the current buffer."
  (let ((inhibit-read-only t)
        (sections (mapcar (lambda (check)
                            (cons (car check) (eaalm-doctor--run (cdr check))))
                          eaalm-doctor-checks)))
    (erase-buffer)
    (insert (propertize "EaaLM doctor" 'face 'bold)
            "  (g checks again, q quits)\n\n"
            (eaalm-doctor--summary (mapcan (lambda (section)
                                             (copy-sequence (cdr section)))
                                           sections))
            "\n")
    (pcase-dolist (`(,title . ,lines) sections)
      (when lines
        (insert "\n" (propertize title 'face 'bold) "\n")
        (eaalm-doctor--insert lines)))
    (goto-char (point-min))
    ;; It asks the server, this Emacs: its lines come when it is done.
    (when (and (eaalm-doctor--module-on-p 'init-ai)
               (require 'emacs-os-mcp nil t))
      (eaalm-connect--ask-emacs-os-mcp
       (lambda (lines)
         (when-let* ((buffer (get-buffer eaalm-doctor--buffer-name)))
           (with-current-buffer buffer
             (let ((inhibit-read-only t))
               (save-excursion
                 (goto-char (point-max))
                 (insert "\n" (propertize "emacs-os-mcp's own check" 'face 'bold)
                         "\n"))))
           (eaalm-doctor--insert lines)))))))

;;;###autoload
(defun eaalm-doctor ()
  "Check this EaaLM and show what is ok, worth a note, or to do.
Each line to do says what to do.  It changes nothing; \\<special-mode-map>\\[revert-buffer] in the
report checks again.  `eaalm-doctor-lines' returns the same as data."
  (interactive)
  (with-current-buffer (get-buffer-create eaalm-doctor--buffer-name)
    (special-mode)
    (setq-local revert-buffer-function
                (lambda (&rest _) (eaalm-doctor--fill)))
    (eaalm-doctor--fill))
  (pop-to-buffer eaalm-doctor--buffer-name))

;;;; From a shell: bin/eaalm

(defun eaalm-doctor--define-boot ()
  "Define what init.el defines, without booting: no module loads.
Its variables, functions and the old names' aliases, so that the
personal file loads as it does at startup."
  (with-temp-buffer
    (insert-file-contents (locate-user-emacs-file "init.el"))
    (condition-case nil
        (while t
          (let ((form (read (current-buffer))))
            (when (memq (car-safe form)
                        '(defvar defconst defun defmacro pcase-dolist
                                 define-obsolete-function-alias))
              (eval form t))))
      (end-of-file nil))))

(defun eaalm-doctor--offline-setup ()
  "Set up just enough of EaaLM, in `emacs --batch', for the doctor.
init.el's definitions, the personal file, the setup's answers, the
environment as init-env sets it, and the packages' directories on the
load path.  Nothing is installed, moved or started."
  (setq eaalm-doctor--offline t
        ;; As better-defaults has it: a package's newer source wins.
        load-prefer-newer t)
  (eaalm-doctor--define-boot)
  (boot-personal)
  (let ((answers (eaalm-setup--read)))
    (dolist (variable '(eaalm-keys eaalm-channel eaalm-mail-program))
      (unless (and (boundp variable) (symbol-value variable))
        (set variable (alist-get variable answers)))))
  (when (eq eaalm-keys 'evil)
    (add-to-list 'boot-enabled-modules 'init-evil))
  (when (boot-wanted-p 'init-env)
    (load (expand-file-name "init-env" boot-modules-directory) nil t))
  (let ((builds (eaalm-channel--directory "builds")))
    (when (file-directory-p builds)
      (dolist (directory (directory-files builds t directory-files-no-dot-files-regexp))
        (when (file-directory-p directory)
          (add-to-list 'load-path directory t))))))

(defun eaalm-doctor--print (lines)
  "Print LINES, each (STATUS TEXT), on standard output."
  (pcase-dolist (`(,status ,text) lines)
    (princ (format "  %-5s %s\n" status text))))

(defun eaalm-doctor-batch ()
  "Run the doctor in `emacs --batch', print its lines and exit.
The exit code is `eaalm-doctor-exit-code''s.  For bin/eaalm doctor."
  (eaalm-doctor--offline-setup)
  (let ((all nil))
    (princ "EaaLM doctor\n")
    (pcase-dolist (`(,title . ,check) eaalm-doctor-checks)
      (let ((lines (eaalm-doctor--run check)))
        (when lines
          (princ (format "\n%s\n" title))
          (eaalm-doctor--print lines)
          (setq all (append all lines)))))
    (princ (format "\n%s\n" (eaalm-doctor--summary all)))
    (unless (zerop (eaalm-doctor-exit-code all))
      (princ "M-x eaalm-doctor in Emacs checks what only a running EaaLM knows too.\n"))
    (kill-emacs (eaalm-doctor-exit-code all))))

;;;; Facts for a bug report

(defun eaalm-doctor--output (program &rest args)
  "Return the trimmed output of PROGRAM with ARGS, or nil if it failed."
  (when (executable-find program)
    (with-temp-buffer
      (when (eql 0 (apply #'call-process program nil '(t nil) nil args))
        (string-trim (buffer-string))))))

(defun eaalm-doctor--system ()
  "Return the operating system and its kernel, without the host's name."
  (let ((name (pcase system-type
                ('gnu/linux
                 (when (file-readable-p "/etc/os-release")
                   (with-temp-buffer
                     (insert-file-contents "/etc/os-release")
                     (when (re-search-forward "^PRETTY_NAME=\"?\\([^\"\n]*\\)" nil t)
                       (match-string 1)))))
                ('darwin
                 (let ((version (eaalm-doctor--output "sw_vers" "-productVersion")))
                   (and version (concat "macOS " version)))))))
    (string-join (delq nil (list name (eaalm-doctor--output "uname" "-sr")
                                 (symbol-name system-type)))
                 ", ")))

(defun eaalm-doctor--eaalm-version ()
  "Return EaaLM's commit, its branch, and whether it has local changes."
  (let ((directory user-emacs-directory))
    (if-let* ((commit (eaalm-channel--git directory "rev-parse" "--short" "HEAD")))
        (concat commit
                (when-let* ((branch (eaalm-channel--git directory "symbolic-ref"
                                                        "--short" "-q" "HEAD")))
                  (format " (%s)" branch))
                (unless (equal "" (or (eaalm-channel--git
                                       directory "status" "--porcelain"
                                       "--untracked-files=no")
                                      ""))
                  ", with local changes"))
      "not a git clone")))

(defun eaalm-doctor--symbols (symbols)
  "Return SYMBOLS as text, or \"none\"."
  (if symbols (mapconcat #'symbol-name symbols " ") "none"))

(defun eaalm-doctor-info-lines ()
  "Return the facts a bug report needs: (NAME VALUE) each.
Nothing personal: no file name, user name or host."
  (let ((builds (eaalm-channel--directory "builds"))
        (lisp-d (and (file-directory-p boot-lisp-directory)
                     (directory-files boot-lisp-directory nil "\\`[^.].*\\.el\\'"))))
    `(("emacs" ,(format "%s (%s)" emacs-version system-configuration))
      ("build" ,system-configuration-features)
      ("native-comp" ,(if (native-comp-available-p) "yes" "no"))
      ("system" ,(eaalm-doctor--system))
      ("eaalm" ,(eaalm-doctor--eaalm-version))
      ("channel" ,(if eaalm-channel (symbol-name eaalm-channel) "not chosen"))
      ("keys" ,(if (eq (bound-and-true-p eaalm-keys) 'evil) "evil" "holy"))
      ("mail" ,(if (bound-and-true-p eaalm-mail-program)
                   (symbol-name eaalm-mail-program)
                 "not chosen"))
      ("enabled" ,(eaalm-doctor--symbols boot-enabled-modules))
      ("disabled" ,(eaalm-doctor--symbols boot-disabled-modules))
      ("packages off" ,(eaalm-doctor--symbols boot-disabled-packages))
      ("defaults off" ,(eaalm-doctor--symbols
                        (bound-and-true-p eaalm-disabled-defaults)))
      ("defaults on" ,(eaalm-doctor--symbols
                       (bound-and-true-p eaalm-enabled-defaults)))
      ("packages" ,(format "%d built, %d pinned"
                           (if (file-directory-p builds)
                               (length (seq-filter
                                        #'file-directory-p
                                        (directory-files
                                         builds t
                                         directory-files-no-dot-files-regexp)))
                             0)
                           (length (eaalm-channel--pins))))
      ("lisp.d" ,(format "%d files" (length lisp-d))))))

(defun eaalm-doctor-info-batch ()
  "Print the facts for a bug report and exit.  For bin/eaalm info."
  (eaalm-doctor--offline-setup)
  (princ "EaaLM info\n")
  (pcase-dolist (`(,name ,value) (eaalm-doctor-info-lines))
    (princ (format "  %-13s %s\n" name value)))
  (kill-emacs 0))

(provide 'eaalm-doctor)
;;; eaalm-doctor.el ends here
