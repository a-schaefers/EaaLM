;;; eaalm-channel.el --- Stable or rolling packages, and updating EaaLM  -*- lexical-binding: t; -*-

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

;; EaaLM has two channels, in the variable `eaalm-channel':
;;
;;   stable   every package at the commit in pins.eld, which EaaLM's
;;            maintainers move in the repository.  Updating EaaLM updates
;;            the packages.
;;   rolling  no pins: the packages are Elpaca's and the user's business.
;;
;; pins.eld is a lock file in Elpaca's format (`elpaca-lock-file').  Elpaca
;; reads it only to install: it never moves a package that is already
;; built.  `eaalm-channel-prepare' does that part.  It runs before Elpaca
;; loads, and when the pins or the channel changed since the last start, it
;; checks out each package that is somewhere else and deletes its build;
;; Elpaca then finds it missing and builds it as usual.  So a git pull and
;; a restart is a whole update, and checking out an older EaaLM and a
;; restart is a whole rollback.
;;
;; Until the user has chosen, a new install uses the pins and an existing
;; one is left where it is.
;;
;; A package built from a local clone (see personal-example.el) is never
;; pinned: its source directory is the user's own working copy.  Nor is
;; one in `eaalm-unpinned-packages', or one whose recipe names another
;; repository than its pin (a fork).
;;
;; The user's own packages, those lisp.d adds, are never written to
;; pins.eld, which belongs to EaaLM.  `eaalm-pins-mine' pins them in
;; lisp.d/pins.eld instead (`eaalm-own-pins-file'), which goes with
;; pins.eld into the lock file Elpaca reads.
;;
;; Commands:
;;
;;   `eaalm-update'          pull EaaLM, then reload or restart
;;   `eaalm-pins-mine'       pin your own packages, in lisp.d/pins.eld
;;   `eaalm-prune'           delete the packages nothing uses any more
;;   `eaalm-pins-installed'  maintainers: pin what is installed here
;;   `eaalm-pins-latest'     maintainers: pin the newest of everything

;;; Code:

(require 'eaalm-setup)
(require 'cl-lib)
(require 'seq)
(require 'subr-x)

(defvar elpaca-lock-file)
(defvar elpaca-menu-lock-file--cache)
(defvar elpaca-order)
(defvar elpaca-recipe-functions)
(defvar boot-log)
(defvar boot-modules-directory)
(declare-function boot-reload "init" (module))
(declare-function elpaca--queued "elpaca" (&optional n))
(declare-function elpaca-recipe "elpaca" (&optional order interactive))
(declare-function elpaca<-recipe "elpaca" (e))
(declare-function elpaca<-declaration "elpaca" (e))
(declare-function elpaca<-source-dir "elpaca" (e))
(declare-function elpaca<-build-dir "elpaca" (e))
(defvar elpaca-sources-directory)
(defvar elpaca-builds-directory)
(declare-function elpaca-git--repo-uri "elpaca-git" (recipe))

(defgroup eaalm-channel nil
  "Stable or rolling packages, and updating EaaLM."
  :group 'tools
  :prefix "eaalm-")

(defcustom eaalm-channel nil
  "Where package versions come from: `stable', `rolling' or nil.
`stable' is the commits in `eaalm-pins-file', `rolling' whatever Elpaca
installs.  nil means not chosen yet: \\[eaalm-setup] asks.  A value set
in ~/.personal.el is never asked about."
  :type '(choice (const :tag "Not chosen yet" nil)
                 (const stable)
                 (const rolling)))

(defcustom eaalm-pins-file (locate-user-emacs-file "pins.eld")
  "The pins: a lock file in Elpaca's format, in the repository."
  :type 'file)

(defcustom eaalm-own-pins-file (locate-user-emacs-file "lisp.d/pins.eld")
  "Your own pins, for the packages lisp.d adds: written by \[eaalm-pins-mine].
On stable they go with `eaalm-pins-file' into the lock file Elpaca reads,
and win over it."
  :type 'file)

(defcustom eaalm-unpinned-packages nil
  "Packages that stay unpinned on stable, a list of symbols.
Elpaca installs them at their newest and `elpaca-update' moves them, as on
rolling.  For the personal file."
  :type '(repeat symbol))

(defvar boot-project-packages)
(defvar boot-lisp-directory)

(defcustom eaalm-channel-jobs 8
  "How many git processes may use the network at once."
  :type 'natnum)

;;;; Files

(defun eaalm-channel--directory (name)
  "Return the directory NAME of Elpaca's, which may not be loaded yet."
  (file-name-as-directory
   (expand-file-name name (locate-user-emacs-file "elpaca/"))))

(defun eaalm-channel--source (pin)
  "Return the source directory of PIN, an element of the pins."
  (file-name-as-directory
   (expand-file-name (plist-get (cdr pin) :directory)
                     (eaalm-channel--directory "sources"))))

(defun eaalm-channel--ref (pin)
  "Return the commit of PIN, an element of the pins."
  (plist-get (plist-get (cdr pin) :recipe) :ref))

(defun eaalm-channel--pins ()
  "Return the pins, a list of (PACKAGE . ITEM), or nil without a file."
  (when (file-readable-p eaalm-pins-file)
    (with-temp-buffer
      (insert-file-contents eaalm-pins-file)
      (read (current-buffer)))))

(defun eaalm-channel--own-pins ()
  "Return your own pins from `eaalm-own-pins-file', or nil."
  (when (file-readable-p eaalm-own-pins-file)
    (with-temp-buffer
      (insert-file-contents eaalm-own-pins-file)
      (read (current-buffer)))))

(defun eaalm-channel--merged-pins (pins)
  "Return PINS with your own pins over them, without the unpinned ones."
  (let ((own (eaalm-channel--own-pins)))
    (seq-remove (lambda (pin) (memq (car pin) eaalm-unpinned-packages))
                (append own (seq-remove (lambda (pin) (assq (car pin) own))
                                        pins)))))

(defun eaalm-channel--yours-p ()
  "Return t if you have pins of your own or packages unpinned."
  (and (or eaalm-unpinned-packages (eaalm-channel--own-pins)) t))

(defun eaalm-channel--lock-file (pins)
  "Return the lock file for Elpaca on stable, for PINS.
That is `eaalm-pins-file' itself, unless you pinned or unpinned packages:
then a file beside the packages, written anew, with PINS merged."
  (if (not (eaalm-channel--yours-p))
      eaalm-pins-file
    (let ((file (expand-file-name "eaalm-lock.eld"
                                  (locate-user-emacs-file "elpaca/")))
          (print-length nil)
          (print-level nil))
      (make-directory (file-name-directory file) t)
      (with-temp-file file
        (insert ";; Written at each start: EaaLM's pins with yours.  -*- mode: lisp-data -*-\n")
        (prin1 (eaalm-channel--merged-pins pins) (current-buffer)))
      file)))

(defun eaalm-channel--stamp-file ()
  "Return the file that says which channel and pins were applied last.
It is beside the packages, so deleting them deletes it."
  (expand-file-name "eaalm-applied" (locate-user-emacs-file "elpaca/")))

(defun eaalm-channel--state ()
  "Return a string for the channel and, when stable, the pins."
  (if (eq eaalm-channel 'rolling)
      "rolling"
    (with-temp-buffer
      (insert-file-contents-literally eaalm-pins-file)
      ;; Your pins and unpinned packages count when you have any; without,
      ;; the stamp is what it always was.
      (when (eaalm-channel--yours-p)
        (insert (prin1-to-string (list (eaalm-channel--own-pins)
                                       eaalm-unpinned-packages))))
      (concat "stable " (sha1 (current-buffer))))))

(defun eaalm-channel--applied-p ()
  "Return t if the channel and pins are the ones applied last."
  (let ((file (eaalm-channel--stamp-file)))
    (and (file-readable-p file)
         (equal (eaalm-channel--state)
                (with-temp-buffer
                  (insert-file-contents file)
                  (buffer-string))))))

;;;; Git

(defun eaalm-channel--environment ()
  "Return `process-environment' for a git that never asks or waits long."
  (append '("GIT_TERMINAL_PROMPT=0"
            "GIT_HTTP_LOW_SPEED_LIMIT=1000" "GIT_HTTP_LOW_SPEED_TIME=20")
          process-environment))

(defun eaalm-channel--git (directory &rest args)
  "Run git with ARGS in DIRECTORY; return its trimmed output, or nil."
  (let ((default-directory directory)
        (process-environment (eaalm-channel--environment)))
    (with-temp-buffer
      (when (eql 0 (apply #'call-process "git" nil '(t nil) nil args))
        (string-trim (buffer-string))))))

(defun eaalm-channel--git-all (jobs done)
  "Run JOBS, at most `eaalm-channel-jobs' at once, then call DONE.
Each job is (KEY DIRECTORY . ARGS), a git command.  DONE gets an alist
of (KEY . OUTPUT), with OUTPUT nil for a command that failed."
  (let ((results nil)
        (running 0)
        (next nil))
    (setq next
          (lambda ()
            (while (and jobs (< running eaalm-channel-jobs))
              (let* ((job (pop jobs))
                     (default-directory (cadr job))
                     (process-environment (eaalm-channel--environment))
                     (buffer (generate-new-buffer " *eaalm-git*")))
                (setq running (1+ running))
                (make-process
                 :name "eaalm-git" :buffer buffer :noquery t
                 :connection-type 'pipe
                 :stderr (get-buffer-create " *eaalm-git-errors*")
                 :command (cons "git" (cddr job))
                 :sentinel
                 (lambda (process _event)
                   (unless (process-live-p process)
                     (push (cons (car job)
                                 (and (eql 0 (process-exit-status process))
                                      (with-current-buffer buffer
                                        (string-trim (buffer-string)))))
                           results)
                     (kill-buffer buffer)
                     (setq running (1- running))
                     (funcall next))))))
            (when (and (null jobs) (zerop running) done)
              (funcall (prog1 done (setq done nil)) results))))
    (funcall next)))

(defun eaalm-channel--head (directory)
  "Return the commit checked out in DIRECTORY."
  (let ((file (expand-file-name ".git/HEAD" directory)))
    (or (and (file-readable-p file)
             (with-temp-buffer
               (insert-file-contents file)
               (and (looking-at "[0-9a-f]\\{40\\}$")
                    (match-string 0))))
        (eaalm-channel--git directory "rev-parse" "HEAD"))))

(defun eaalm-channel--detached-p (directory)
  "Return t if no branch is checked out in DIRECTORY."
  (null (eaalm-channel--git directory "symbolic-ref" "-q" "HEAD")))

(defun eaalm-channel--has-p (directory ref)
  "Return t if the repository in DIRECTORY has the commit REF."
  ;; In a partial clone, looking for a commit would otherwise fetch it.
  (let ((process-environment (cons "GIT_NO_LAZY_FETCH=1" process-environment)))
    (and (eaalm-channel--git directory "cat-file" "-e" (concat ref "^{commit}"))
         t)))

;;;; What has to move

(defun eaalm-channel--installed (pins)
  "Return one of PINS for each source directory that is on disk.
Packages can share one (Magit and magit-section do)."
  (seq-filter (lambda (pin)
                (file-exists-p (expand-file-name ".git" (eaalm-channel--source pin))))
              (seq-uniq pins (lambda (a b)
                               (equal (plist-get (cdr a) :directory)
                                      (plist-get (cdr b) :directory))))))

(defun eaalm-channel--pending (pins)
  "Return those of PINS whose source is not where the channel wants it.
One for each source directory."
  (seq-filter (lambda (pin)
                (let ((source (eaalm-channel--source pin)))
                  (if (eq eaalm-channel 'rolling)
                      (eaalm-channel--detached-p source)
                    (not (equal (eaalm-channel--head source)
                                (eaalm-channel--ref pin))))))
              (eaalm-channel--installed pins)))

;;;; Moving

(defun eaalm-channel--fetch-job (pin)
  "Return the job, for `eaalm-channel--git-all', that fetches PIN's source."
  (let ((source (eaalm-channel--source pin)))
    `(,(car pin) ,source "fetch" "--quiet"
      ,@(and (file-exists-p (expand-file-name ".git/shallow" source))
             '("--unshallow"))
      "origin")))

(defun eaalm-channel--fetch (pins done)
  "Fetch the sources of PINS that lack their commit, then call DONE.
DONE takes no arguments."
  (eaalm-channel--git-all
   (mapcar #'eaalm-channel--fetch-job
           (seq-remove (lambda (pin)
                         (eaalm-channel--has-p (eaalm-channel--source pin)
                                               (eaalm-channel--ref pin)))
                       pins))
   (lambda (_results) (funcall done))))

(defun eaalm-channel--branch (pin)
  "Return the branch PIN's package follows when it rolls."
  (or (plist-get (plist-get (cdr pin) :recipe) :branch)
      (let ((head (eaalm-channel--git (eaalm-channel--source pin) "symbolic-ref"
                                      "--short" "refs/remotes/origin/HEAD")))
        (and head (string-remove-prefix "origin/" head)))))

(defun eaalm-channel--checkout (pin)
  "Check out what the channel wants of PIN; return t if it worked.
Git refuses to overwrite a file the user changed, and then nothing moves."
  (let ((source (eaalm-channel--source pin)))
    ;; Building writes the autoloads, which a few packages track.
    (eaalm-channel--git source "checkout" "--quiet" "--" "*-autoloads.el")
    (and (if (eq eaalm-channel 'rolling)
             (let ((branch (eaalm-channel--branch pin)))
               (and branch
                    (eaalm-channel--git source "checkout" "--quiet" branch)
                    ;; The branch is as old as the clone.
                    (eaalm-channel--git source "merge" "--quiet" "--ff-only")))
           (eaalm-channel--git source "checkout" "--quiet" "--detach"
                               (eaalm-channel--ref pin)))
         t)))

(defun eaalm-channel--forget-build (pin pins)
  "Delete the builds made from PIN's source, so that Elpaca makes new ones.
PINS is all the pins."
  (let ((directory (plist-get (cdr pin) :directory)))
    (dolist (other pins)
      (when (equal directory (plist-get (cdr other) :directory))
        (let ((build (expand-file-name (symbol-name (car other))
                                       (eaalm-channel--directory "builds"))))
          (when (file-directory-p build)
            (delete-directory build t)))))
    ;; Elpaca's installer compiles it in place.  Without a build it loads
    ;; from there, and must not find the old version's files.
    (when (equal directory "elpaca")
      (dolist (file (directory-files-recursively
                     (eaalm-channel--source pin)
                     "\\(?:\\.elc\\|-autoloads\\.el\\)\\'"))
        (delete-file file)))))

(defun eaalm-channel--move (pins)
  "Move the installed packages of PINS to where the channel wants them.
Return the packages that could not move; they stay as they were."
  (let* ((pending (eaalm-channel--pending pins))
         (fetched (eq eaalm-channel 'rolling))
         (failed nil))
    (when pending
      (message "EaaLM: moving %d packages to %s..." (length pending) eaalm-channel)
      (unless fetched
        (eaalm-channel--fetch pending (lambda () (setq fetched t)))
        (while (not fetched)
          (accept-process-output nil 0.1)))
      (dolist (pin pending)
        (let* ((source (eaalm-channel--source pin))
               (old (eaalm-channel--head source)))
          (cond ((not (eaalm-channel--checkout pin))
                 (push (car pin) failed))
                ;; Going from a commit to its branch may change no file.
                ((not (equal old (eaalm-channel--head source)))
                 (eaalm-channel--forget-build pin pins)))))
      (message "EaaLM: moving %d packages to %s...done"
               (length pending) eaalm-channel))
    failed))

(defun eaalm-channel--apply (pins)
  "Make the installed packages match the channel and PINS.
This does nothing when they were applied already.  When a package could
not move, the next start tries again."
  (when (and (file-directory-p (eaalm-channel--directory "sources"))
             (not (eaalm-channel--applied-p)))
    (let ((failed (eaalm-channel--move pins)))
      (if failed
          (display-warning
           'eaalm-channel
           (format "Not moved to %s: %s.
They work as before.  The network was down, or you changed their files in
%s; the next start tries again."
                   eaalm-channel (mapconcat #'symbol-name failed ", ")
                   (abbreviate-file-name (eaalm-channel--directory "sources"))))
        (with-temp-file (eaalm-channel--stamp-file)
          (insert (eaalm-channel--state)))))))

;;;; Startup

(defvar eaalm-channel--pinned-repos nil
  "Alist of (PACKAGE . REPO) of the pins, set by `eaalm-channel-prepare'.")

(defun eaalm-channel--spare-clone (recipe)
  "Return a nil `:ref' for RECIPE when its pin must not apply.
For `elpaca-recipe-functions'.  Elpaca uses a local clone in place, so a
pin would check out a commit in the user's working copy; a fork has
none of the pin's commits; and `eaalm-unpinned-packages' says which
the user wants at their newest."
  (let* ((repo (plist-get recipe :repo))
         (package (plist-get recipe :package))
         (id (and package (intern package)))
         (pinned (alist-get id eaalm-channel--pinned-repos)))
    (when (or (and (stringp repo) (string-match-p "\\`[./~]" repo))
              (memq id eaalm-unpinned-packages)
              (and (stringp repo) (stringp pinned) (not (equal repo pinned))))
      '(:ref nil))))

(defun eaalm-channel--set-recipe (e recipe)
  "Make RECIPE the recipe of E, an Elpaca package.
What `setf' of `cl-struct-slot-value' does once Elpaca is loaded, which
it need not be when this file is compiled."
  (let ((offset (cl-struct-slot-offset 'elpaca 'recipe)))
    (if (consp e)                       ; Elpaca's structure is a list
        (setcar (nthcdr offset e) recipe)
      (aset e offset recipe))))

;;;###autoload
(defun eaalm-channel--lean-clone (clone e)
  "Call CLONE, `elpaca-git--clone', on E without the files of old commits.
Elpaca does that (`:depth' treeless) unless the recipe has a `:ref', as
every pinned one has.  Git fetches what the pinned commit needs when Elpaca
checks it out."
  (let ((recipe (elpaca<-recipe e)))
    (if (or (not (plist-get recipe :ref)) (plist-get recipe :remotes))
        (funcall clone e)
      (eaalm-channel--set-recipe e (append '(:ref nil :depth treeless) recipe))
      (unwind-protect (funcall clone e)
        (eaalm-channel--set-recipe e recipe)))))

(defun eaalm-channel-prepare ()
  "Set Elpaca up for `eaalm-channel'.  Call it before Elpaca loads.
During startup, also move the installed packages when the channel or the
pins changed.  Later it is too late for that: they are loaded."
  (let ((pins (eaalm-channel--pins)))
    (when pins
      (setq eaalm-channel--pinned-repos
            (mapcar (lambda (pin)
                      (cons (car pin)
                            (plist-get (plist-get (cdr pin) :recipe) :repo)))
                    pins))
      (unless (eq eaalm-channel 'rolling)
        (setq elpaca-lock-file (eaalm-channel--lock-file pins)
              ;; The installer's own order, which no lock file reaches.
              elpaca-order (cons 'elpaca (plist-get (alist-get 'elpaca pins)
                                                    :recipe)))
        ;; Last, after the personal file's function that finds the clones.
        (add-hook 'elpaca-recipe-functions #'eaalm-channel--spare-clone 90)
        (advice-add 'elpaca-git--clone :around #'eaalm-channel--lean-clone))
      (when (and eaalm-channel (not after-init-time))
        (eaalm-channel--apply (if (eq eaalm-channel 'rolling)
                                  pins
                                (eaalm-channel--merged-pins pins)))))))

(defun eaalm-channel-restart ()
  "Return what a restart will do for the channel just chosen, or nil.
For `eaalm-setup-define'."
  (let ((count (length (eaalm-channel--pending (eaalm-channel--pins)))))
    (unless (zerop count)
      (format "%d packages move to %s when Emacs starts." count eaalm-channel))))

;;;; Updating EaaLM

(defun eaalm-update--module (file)
  "Return the loaded module that FILE, relative to the repository, is."
  (when (string-match "\\`\\(?:modules\\|contrib\\)/\\(.+\\)\\.el\\'" file)
    (let ((module (intern (match-string 1 file))))
      (and (assq module boot-log) module))))

(defun eaalm-update--needs-restart-p (file)
  "Return t if a change to FILE takes a restart to apply."
  (or (member file '("init.el" "early-init.el" "modules/init-elpaca.el"))
      (and (equal file "pins.eld") (not (eq eaalm-channel 'rolling)))
      (string-prefix-p "lib/" file)))

(defun eaalm-update--finish (files)
  "Apply an update that changed FILES, relative to the repository."
  (let ((modules (delq nil (mapcar #'eaalm-update--module files)))
        (note (if (member "user-defaults.el" files)
                  "; M-x boot-user-file-diff shows what is new for your user file"
                "")))
    (cond
     ((seq-some #'eaalm-update--needs-restart-p files)
      (message "EaaLM: updated%s" note)
      (eaalm-setup-offer-restart "EaaLM is updated. A restart puts it to use."))
     (t (mapc #'boot-reload modules)
        (message "EaaLM: updated%s%s"
                 (if modules
                     (format ", reloaded %s" (mapconcat #'symbol-name modules ", "))
                   "")
                 note)))))

(defun eaalm-update--dropped-pins (old)
  "Return the packages pinned at the commit OLD and no longer, installed here.
EaaLM stopped using them; they stay where they are."
  (let* ((text (eaalm-channel--git (expand-file-name user-emacs-directory)
                                   "show" (concat old ":pins.eld")))
         (before (and text (ignore-errors (car (read-from-string text))))))
    (mapcar #'car
            (seq-filter (lambda (pin)
                          (and (not (assq (car pin) (eaalm-channel--pins)))
                               (file-directory-p (eaalm-channel--source pin))))
                        before))))

(defun eaalm-update--say-dropped (dropped)
  "Say what to do about DROPPED, packages EaaLM no longer pins."
  (when dropped
    (display-warning
     'eaalm-channel
     (format "EaaLM no longer uses or pins: %s.
They stay installed, where they are.  If your lisp.d uses them,
M-x eaalm-pins-mine pins them for you; if not, M-x eaalm-prune deletes them."
             (mapconcat #'symbol-name dropped ", ")))))

(defun eaalm-update--pulled (old)
  "Go on with an update after the pull, from the commit OLD."
  (let* ((directory (expand-file-name user-emacs-directory))
         (files (split-string (or (eaalm-channel--git directory "diff" "--name-only"
                                                      old "HEAD")
                                  "")
                              "\n" t)))
    (cond
     ((null files) (message "EaaLM is up to date"))
     ((and (member "pins.eld" files) (eq eaalm-channel 'stable))
      (eaalm-update--say-dropped (eaalm-update--dropped-pins old))
      ;; Fetch now, while Emacs is usable, so the restart is short.
      (message "EaaLM: fetching packages...")
      (eaalm-channel--fetch (eaalm-channel--pending (eaalm-channel--pins))
                            (lambda () (eaalm-update--later files))))
     (t (eaalm-update--later files)))))

(defun eaalm-update--later (files)
  "Run `eaalm-update--finish' on FILES from the command loop.
It may ask a question, which a process sentinel should not."
  (run-with-timer 0 nil #'eaalm-update--finish files))

;;;###autoload
(defun eaalm-update ()
  "Update EaaLM: pull its repository, then reload or offer a restart.
On the stable channel the packages move with it.  Your own commits are
rebased on top; when that conflicts, or you have uncommitted changes,
nothing changes."
  (interactive)
  (let* ((directory (expand-file-name user-emacs-directory))
         (old (or (eaalm-channel--git directory "rev-parse" "HEAD")
                  (user-error "Not a git repository: %s" directory))))
    (unless (equal "" (eaalm-channel--git directory "status" "--porcelain" "-uno"))
      (user-error "Uncommitted changes in %s: commit or stash them first" directory))
    (when (file-directory-p (expand-file-name ".git/rebase-merge" directory))
      (user-error "A rebase is in progress in %s: finish it first" directory))
    (message "EaaLM: pulling...")
    (eaalm-channel--git-all
     `((pull ,directory "pull" "--rebase" "--quiet"))
     (lambda (results)
       (if (alist-get 'pull results)
           (eaalm-update--pulled old)
         ;; There was no rebase before, so one in progress is this one.
         (eaalm-channel--git directory "rebase" "--abort")
         (message "EaaLM: git pull failed, nothing changed; run it in %s to see why"
                  (abbreviate-file-name directory)))))))

;;;; Pruning

(defun eaalm-prune--unused ()
  "Return the directories of Elpaca's packages that nothing queued uses.
They are left by a module or a package that was turned off.  A link (a
local clone's) is never among them, nor Elpaca's own directories."
  (let ((used (cl-loop for (_ . e) in (elpaca--queued)
                       append (delq nil (list (elpaca<-source-dir e)
                                              (elpaca<-build-dir e)))))
        (unused nil))
    (dolist (root (list elpaca-sources-directory elpaca-builds-directory))
      (dolist (directory (and (file-directory-p root)
                              (directory-files
                               root t directory-files-no-dot-files-regexp)))
        (unless (or (not (file-directory-p directory))
                    (file-symlink-p directory)
                    (equal (file-name-nondirectory directory) "elpaca")
                    (member (file-name-as-directory directory)
                            (mapcar #'file-name-as-directory used)))
          (push directory unused))))
    (nreverse unused)))

;;;###autoload
(defun eaalm-prune ()
  "Delete the packages that no module, contrib module or lisp.d file uses.
A module you turned off leaves its packages on the disk; this lists
them and deletes them after asking.  Turning the module on again
installs them again."
  (interactive)
  (unless after-init-time
    (user-error "Once Emacs has started"))
  (let ((unused (eaalm-prune--unused)))
    (if (null unused)
        (message "Nothing to prune: every package on the disk is used")
      (with-help-window "*eaalm-prune*"
        (princ "Packages on the disk that nothing uses:\n\n")
        (dolist (directory unused)
          (princ (concat "  " (abbreviate-file-name directory) "\n"))))
      (when (y-or-n-p (format "Delete these %d directories? " (length unused)))
        (dolist (directory unused)
          (delete-directory directory t))
        (message "Deleted %d directories of unused packages" (length unused))))))

;;;; Maintaining the pins

(defun eaalm-pins--recipe (e)
  "Return the recipe of E, an Elpaca struct, as a new user would get it.
That is without the pins and the personal file's changes."
  (let ((elpaca-lock-file nil)
        (elpaca-recipe-functions nil))
    (elpaca-recipe (elpaca<-declaration e))))

(defun eaalm-pins--directory (e)
  "Return the name of the source directory of E, an Elpaca struct."
  (file-name-nondirectory (directory-file-name (elpaca<-source-dir e))))

(defun eaalm-pins--template-packages ()
  "Return the packages that `boot-user-template' installs.
It is EaaLM's, although it loads from lisp.d as the user file."
  (let ((file (locate-user-emacs-file "user-defaults.el"))
        (packages nil))
    (when (file-readable-p file)
      (with-temp-buffer
        (insert-file-contents file)
        (condition-case nil
            (while t
              (let ((form (read (current-buffer))))
                (when (and (eq (car-safe form) 'use-package)
                           (plist-get (cddr form) :ensure))
                  (push (cadr form) packages))))
          (end-of-file nil))))
    packages))

(defun eaalm-pins--project-p (id)
  "Return t if the package ID is EaaLM's rather than the user's own.
EaaLM's are those the modules queued before lisp.d (with their
dependencies), the user file template's, and those pinned already."
  (and (or (memq id boot-project-packages)
           (memq id (eaalm-pins--template-packages))
           (assq id (eaalm-channel--pins)))
       t))

(defun eaalm-pins--yours ()
  "Return the queued packages that are the user's own, as (ID . E)."
  (seq-remove (lambda (queued) (eaalm-pins--project-p (car queued)))
              (elpaca--queued)))

(defun eaalm-pins--candidates ()
  "Return pins, commits aside, for every package of EaaLM's queued or pinned.
A pinned package that is not installed here, such as the optional Evil
module's, keeps its recipe.  The user's own packages are left out."
  (let ((pins nil))
    (pcase-dolist (`(,id . ,e) (elpaca--queued))
      (unless (or (assq id pins) (not (eaalm-pins--project-p id)))
        (push `(,id :source "EaaLM pins" :directory ,(eaalm-pins--directory e)
                    :recipe ,(eaalm-pins--recipe e))
              pins)))
    (dolist (pin (eaalm-channel--pins))
      (unless (assq (car pin) pins)
        (push pin pins)))
    (sort pins (lambda (a b) (string< (car a) (car b))))))

(defun eaalm-pins--print (pin)
  "Insert PIN with its commit on a line of its own, for readable diffs."
  (let* ((recipe (plist-get (cdr pin) :recipe))
         (rest nil))
    (while recipe
      (let ((key (pop recipe)) (value (pop recipe)))
        ;; Elpaca ignores the :depth of a pinned package and says so; see
        ;; `eaalm-channel--lean-clone'.
        (unless (memq key '(:ref :depth :source))
          (setq rest (append rest (list key value))))))
    (insert (format "(%S :source %S :directory %S\n :recipe (:ref %S\n  %s))\n"
                    (car pin) (plist-get (cdr pin) :source)
                    (plist-get (cdr pin) :directory)
                    (eaalm-channel--ref pin)
                    (substring (prin1-to-string rest) 1 -1)))))

(defun eaalm-pins--write (pins refs)
  "Write PINS to `eaalm-pins-file' with the commits in REFS.
REFS is an alist of (PACKAGE . COMMIT); all of them must be there."
  (let ((missing (seq-remove (lambda (pin) (alist-get (car pin) refs)) pins))
        (print-length nil)
        (print-level nil))
    (when missing
      (error "No commit for %s; %s is unchanged"
             (mapconcat (lambda (pin) (symbol-name (car pin))) missing ", ")
             (file-name-nondirectory eaalm-pins-file)))
    (with-temp-file eaalm-pins-file
      (insert ";; Pins: a lock file for Elpaca.  -*- mode: lisp-data -*-\n"
              ";; Written by M-x eaalm-pins-latest, eaalm-pins-installed or eaalm-pins-mine.\n(\n")
      (dolist (pin pins)
        (eaalm-pins--print
         `(,(car pin) :source ,(plist-get (cdr pin) :source)
           :directory ,(plist-get (cdr pin) :directory)
           :recipe ,(plist-put (copy-sequence (plist-get (cdr pin) :recipe))
                               :ref (alist-get (car pin) refs)))))
      (insert ")\n"))
    (message "Pinned %d packages in %s" (length pins)
             (abbreviate-file-name eaalm-pins-file))))

(defun eaalm-pins--installed-ref (e)
  "Return the commit E, an Elpaca struct, is at, checking it is published."
  (let* ((source (elpaca<-source-dir e))
         (ref (eaalm-channel--head source)))
    (when (string-empty-p (or (eaalm-channel--git source "branch" "-r" "--contains" ref)
                              ""))
      (user-error "Push %s first: nobody else has its commit %s"
                  (abbreviate-file-name source) (substring ref 0 7)))
    ref))

;;;###autoload
(defun eaalm-pins-installed ()
  "Pin every package at the commit installed here.
For EaaLM's maintainers, after adding a package or trying versions out."
  (interactive)
  (let ((refs (mapcar (lambda (pin) (cons (car pin) (eaalm-channel--ref pin)))
                      (eaalm-channel--pins))))
    (pcase-dolist (`(,id . ,e) (elpaca--queued))
      (when (eaalm-pins--project-p id)
        (setf (alist-get id refs) (eaalm-pins--installed-ref e))))
    (eaalm-pins--write (eaalm-pins--candidates) refs)
    (when-let* ((yours (eaalm-pins--yours)))
      (message "Left out, as your own: %s (M-x eaalm-pins-mine pins them in %s)"
               (mapconcat (lambda (queued) (symbol-name (car queued))) yours ", ")
               (abbreviate-file-name eaalm-own-pins-file)))))

;;;###autoload
(defun eaalm-pins-mine ()
  "Pin your own packages, those lisp.d adds, at the commit installed here.
They go to `eaalm-own-pins-file', never to EaaLM's pins; on stable, the
next start reads them.  Run it again to move your pins to what you have
installed since."
  (interactive)
  (let ((yours (eaalm-pins--yours)))
    (if (null yours)
        (message "No packages of your own: lisp.d adds none")
      (let ((eaalm-pins-file eaalm-own-pins-file))
        (eaalm-pins--write
         (mapcar (lambda (queued)
                   (let ((e (cdr queued)))
                     `(,(car queued) :source "Your pins"
                       :directory ,(eaalm-pins--directory e)
                       :recipe ,(eaalm-pins--recipe e))))
                 yours)
         (mapcar (lambda (queued)
                   (cons (car queued)
                         (eaalm-channel--head (elpaca<-source-dir (cdr queued)))))
                 yours))))))

(defun eaalm-pins--latest-job (pin)
  "Return the job that asks PIN's repository for its newest commit."
  (let ((recipe (plist-get (cdr pin) :recipe)))
    (list (car pin) (expand-file-name user-emacs-directory)
          "ls-remote" (elpaca-git--repo-uri recipe)
          (if (plist-get recipe :branch)
              (concat "refs/heads/" (plist-get recipe :branch))
            "HEAD"))))

;;;###autoload
(defun eaalm-pins-latest ()
  "Pin every package at its newest commit upstream.
For EaaLM's maintainers.  This only writes the pins: restart to get the
packages, try them, then commit the file, or restore it and restart to
go back."
  (interactive)
  (require 'elpaca-git)
  (let ((pins (eaalm-pins--candidates)))
    (message "Asking %d repositories..." (length pins))
    (eaalm-channel--git-all
     (mapcar #'eaalm-pins--latest-job pins)
     (lambda (results)
       (eaalm-pins--write
        pins
        (mapcar (lambda (result)
                  (cons (car result)
                        (and (cdr result)
                             (string-match "\\`[0-9a-f]\\{40\\}" (cdr result))
                             (match-string 0 (cdr result)))))
                results))))))

(provide 'eaalm-channel)
;;; eaalm-channel.el ends here
