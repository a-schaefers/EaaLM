;;; init-defaults.el --- better-defaults, setup, built-ins, keys, server -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; technomancy's better-defaults first, then the setup questions, the
;; built-in settings better-defaults doesn't cover and the global keys.
;; Loads before Elpaca so everything after it can override it.

;;; Code:

;; technomancy's better-defaults first, so everything after can override it.
;; It turns on ido unless vertico is already active, and Elpaca only starts
;; vertico after init, so turn ido straight back off: vertico is the UI.
;; Its backups all go to one directory on the disk, but not a file in
;; /dev/shm, which is memory: "pass edit" hands a password over there
;; (to EDITOR, emacsclient), and its backup would keep the old one.
(use-package better-defaults
  :load-path "lib"
  :ensure nil
  :demand t
  :config
  (ido-mode -1)
  (add-to-list 'backup-directory-alist '("\\`/dev/shm/" . nil)))

;; EaaLM's defaults that you may switch off one by one, in the personal
;; file: (setq eaalm-disabled-defaults '(electric-pair)).  M-x
;; eaalm-defaults lists them.  The modules ask with `eaalm-default-p'.
(use-package eaalm-defaults
  :ensure nil
  :load-path "lib"
  :demand t
  :hook (emacs-startup . eaalm-defaults-check))

;; The setup questions, asked in the completion box once Emacs is up and
;; saved in eaalm-setup.eld.  M-x eaalm-setup changes an answer.  A new
;; question is an `eaalm-setup-define' in the module it is about.
;;
;; The one here is the keys.  Evil turns on the optional module init-evil,
;; which loads last, so the answer has to be known by now.  Holy is this
;; configuration without it, with crux's keys from the user file.
(use-package eaalm-setup
  :ensure nil
  :load-path "lib"
  :demand t
  :preface
  (defvar eaalm-keys nil
    "The keys: `holy' (Emacs's, with crux's additions) or `evil' (Vim's).
nil means not chosen yet, which is holy; \\[eaalm-setup] asks.  A value
set in ~/.personal.el is never asked about.")
  (defun eaalm-keys-restart ()
    "Return what a restart will do for the keys just chosen, or nil."
    (unless (eq (eq eaalm-keys 'evil) (boot-loaded-p 'init-evil))
      (if (eq eaalm-keys 'evil)
          "Vim's keys come on when Emacs starts."
        "Emacs's own keys come back when Emacs starts.")))
  :hook (emacs-startup . eaalm-setup-maybe)
  :config
  ;; A personal file that turns on the module has answered already.
  (when (and (null eaalm-keys) (memq 'init-evil boot-enabled-modules))
    (setq eaalm-keys 'evil))
  (eaalm-setup-define
   'eaalm-keys
   :title "keys"
   :question "Which keys do you want?"
   :options '((holy "Holy"
                    "Emacs keys, with smarter versions of the everyday ones.")
              (evil "Evil"
                    "Vim keys almost everywhere, with a SPC leader."))
   :restart #'eaalm-keys-restart)
  (when (eq eaalm-keys 'evil)
    (add-to-list 'boot-enabled-modules 'init-evil)))

;; Built-in settings better-defaults doesn't cover, and the global keys.
(use-package emacs
  :ensure nil
  :preface
  (defun eaalm-edit-init-file ()
    "Open init.el, the module manifest."
    (interactive)
    (find-file (expand-file-name "init.el" user-emacs-directory)))
  (defun eaalm-edit-personal-file ()
    "Open `boot-personal-file'."
    (interactive)
    (find-file boot-personal-file))
  (defvar org-return-follows-link)
  (defun eaalm-readme ()
    "Show README.org, the manual of this configuration, read-only.
In it, RET follows a link, and \\[eaalm-readme] puts back the buffer it
was called from."
    (interactive)
    (let ((file (expand-file-name "README.org" user-emacs-directory)))
      (if (and buffer-file-name (file-equal-p buffer-file-name file))
          (quit-window)
        (find-file-read-only file)
        (setq-local org-return-follows-link t))))
  (defvar eaalm-secret-files
    '("/\\.authinfo\\(?:\\.gpg\\)?\\'" "/\\.netrc\\'" "/\\.ssh/" "/\\.gnupg/"
      "/\\.password-store/" "/\\.mbsyncrc\\'" "/\\.msmtprc\\'" "/\\.wl\\'"
      "/\\.pgpass\\'" "/\\.git-credentials\\'" "/\\.aws/credentials\\'")
    "Regexps for the names of files that hold passwords, keys or tokens.
Emacs keeps no backup and no auto-save copy of one: a copy would be a
second place to read the secret from, and it is in plain text, in a
directory that other programs read.  Add yours in the user file.")
  (defun eaalm-secret-file-p (file)
    "Return t if FILE holds secrets.
It is one of `auth-sources', or its name matches `eaalm-secret-files'."
    (let ((file (expand-file-name file))
          (case-fold-search nil))
      (and (or (seq-some (lambda (source)
                           (and (stringp source)
                                (equal file (expand-file-name source))))
                         (bound-and-true-p auth-sources))
               (seq-some (lambda (regexp) (string-match-p regexp file))
                         eaalm-secret-files))
           t)))
  (defun eaalm-backup-enable-p (file)
    "Return t if Emacs may keep a backup of FILE: of a secret one, never.
For `backup-enable-predicate'."
    (and (normal-backup-enable-predicate file)
         (not (eaalm-secret-file-p file))))
  (defun eaalm-keep-secret-uncopied ()
    "Make no auto-save copy of this file if it holds secrets.
For `find-file-hook'.  Its backup is `eaalm-backup-enable-p''s matter."
    (when (and buffer-file-name (eaalm-secret-file-p buffer-file-name))
      (auto-save-mode -1)))
  :init
  (setq use-short-answers t                ; y/n, never "yes"/"no"
        ;; packages' native-compile warnings go to the log, not a window
        native-comp-async-report-warnings-errors 'silent
        ;; minibuffer, as the Vertico README recommends
        enable-recursive-minibuffers t
        read-extended-command-predicate #'command-completion-default-include-p
        minibuffer-prompt-properties '(read-only t cursor-intangible t face minibuffer-prompt)
        ;; a file keeps the ending it has: better-defaults would add a
        ;; final newline, and some modes copy the mode- variable
        require-final-newline nil
        mode-require-final-newline nil
        ;; Elpaca builds symlink into ~/repos: open the real file, no asking
        vc-follow-symlinks t
        ;; refuse bad TLS certificates instead of warning and connecting
        gnutls-verify-error t
        gnutls-min-prime-bits 2048
        ;; bigger reads from processes (the commander's stream, MCP, comint)
        read-process-output-max (* 1024 1024)
        ;; sudo and TRAMP passwords are remembered for the session
        password-cache-expiry nil
        ;; ! in Dired opens the file in its desktop application
        dired-guess-shell-alist-user
        `(("" ,(if (eq system-type 'darwin) "open" "xdg-open &")))
        ;; no second, plain copy of a file of passwords
        backup-enable-predicate #'eaalm-backup-enable-p)
  (add-hook 'find-file-hook #'eaalm-keep-secret-uncopied)
  (add-hook 'minibuffer-setup-hook #'cursor-intangible-mode)
  (global-auto-revert-mode 1)              ; show files the AI edits on disk
  (recentf-mode 1)                         ; for eaalm-recentf-vertico (init-completion)
  (delete-selection-mode 1)                ; typing replaces the selection
  (global-goto-address-mode 1)             ; URLs are clickable everywhere
  (when (eaalm-default-p 'electric-pair)
    (electric-pair-mode 1))                ; close brackets (paredit's own in Lisp)
  (when (eaalm-default-p 'f1-manual)
    (keymap-global-set "<f1>" #'eaalm-readme)) ; help stays on C-h
  ;; $EDITOR is emacsclient (see init-env), so serve it.  The first Emacs
  ;; takes the usual socket; another gets its own, and points emacsclient in
  ;; its own shells at it, so files open in the Emacs you are in.  An
  ;; Emacs already serving keeps its socket when this module is loaded
  ;; again: the server answering is then its own, and a new name would
  ;; cut off every shell and tool that holds the old one.
  (require 'server)
  (unless (process-live-p server-process)
    (when (server-running-p)
      (setq server-name (format "server-%d" (emacs-pid))))
    (server-start))
  (setenv "EMACS_SOCKET_NAME" (expand-file-name server-name server-socket-dir))
  :bind (("C-c i"     . eaalm-edit-init-file)
         ;; windows: C-x 1/2/3/0 on one key
         ("C-1"       . delete-other-windows)
         ("C-2"       . split-window-below)
         ("C-3"       . split-window-right)
         ("C-0"       . delete-window)
         ;; resize with Shift + arrows
         ("S-<right>" . enlarge-window-horizontally)
         ("S-<left>"  . shrink-window-horizontally)
         ("S-<down>"  . shrink-window)
         ("S-<up>"    . enlarge-window)))

(provide 'init-defaults)
;;; init-defaults.el ends here
