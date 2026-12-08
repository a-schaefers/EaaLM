;;; init.el --- Emacs as a Lisp machine -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; The module manifest: modules/NAME.el, loaded in order.  A module that
;; fails is logged and skipped so the rest still boots.  Three places are
;; yours, outside the repository:
;;
;; - `boot-personal-file' (~/.personal.el), loaded first: who you are,
;;   your accounts and servers, and what loads (`boot-disabled-modules',
;;   `boot-disabled-packages', `boot-enabled-modules').
;; - `boot-lisp-directory' (lisp.d/), loaded last: every .el file in it,
;;   so what you write there has the last word.
;; - `boot-user-file' (lisp.d/user.el), copied from user-defaults.el on
;;   the first start: the configuration's own choices of taste, for you
;;   to keep, change or delete.
;;
;; See the manual, docs/ (F1 in Emacs).

;;; Code:

;;;; Boot

(defvar boot-modules-directory (locate-user-emacs-file "modules/")
  "Directory holding the modules, init-NAME.el each.")

(defvar boot-contrib-directory (locate-user-emacs-file "contrib/")
  "Directory holding the contrib modules, init-NAME.el each.
None of them loads unless it is in `boot-enabled-modules'.")

(defvar boot-contrib-directories nil
  "More directories of modules that load as contrib modules do.
Yours, or a third party's: an init-NAME.el in one of them loads when
NAME is in `boot-enabled-modules'.  `boot-contrib-directory' is searched
first, then these in order.  Set it in `boot-personal-file'.")

(defvar boot-module-requires nil
  "Modules that need others to work, an alist of (MODULE REQUIRED...).
A module whose required module did not load is skipped, with a warning.
A module's file may also name them in its header, on a line such as
\";; Requires: init-comms\".")

(defvar boot-module-groups
  '((init-devops init-terraform init-nix init-ansible init-sysadmin))
  "Names that stand for several contrib modules: (NAME MODULE...).
NAME in `boot-enabled-modules' enables each of its MODULES there, in
order, and each loads and is logged in `boot-log' on its own.  A group
is a name and nothing more: it has no file, no code and no settings.
init-devops is one: it was one module before it was split.")

(defvar boot-personal-file "~/.personal.el"
  "File of personal settings, loaded before the modules when it exists.
It holds what is yours rather than the config's: your name, accounts,
servers, local clones.  See personal-example.el.")

(defvar boot-lisp-directory (locate-user-emacs-file "lisp.d/")
  "Directory of your own Lisp, loaded after every module.
Each .el file in it is loaded in alphabetical order, so what it sets
has the last word.  The directory is outside the repository.")

(defvar boot-user-template (locate-user-emacs-file "user-defaults.el")
  "The template of `boot-user-file', in the repository.")

(defvar boot-user-file (expand-file-name "user.el" boot-lisp-directory)
  "Your user file, copied from `boot-user-template' when missing.
It loads with the rest of `boot-lisp-directory', after the modules.
After an update, \[boot-user-file-diff] compares it with the template.")

(defvar boot-disabled-modules nil
  "Modules of the manifest that `boot' skips, a list of symbols.
Set it in `boot-personal-file', for example to (init-comms init-lisp).")

(defvar boot-disabled-packages nil
  "Packages whose `use-package' forms do nothing, a list of symbols.
Set it in `boot-personal-file'.  A form for a package in this list is
skipped as if it had `:if' nil: nothing is configured, bound or loaded.
A form that would install it does nothing at all, so it is not
installed unless a package you use needs it.  This applies to the
modules' forms only: yours in `boot-lisp-directory' run, so one of them
may replace the package.")

(defvar boot--lisp-d-flag nil
  "Non-nil while `boot-lisp-directory' loads.
Its forms are the user's own: `boot-disabled-packages' leaves them alone.")

(defvar boot-optional-modules '(init-evil init-leader)
  "Modules of the manifest that load only when asked for.
`boot' skips them unless they are in `boot-enabled-modules'.")

(defvar boot-enabled-modules nil
  "Optional and contrib modules to load, a list of symbols.
They are those of `boot-optional-modules' and the files in
`boot-contrib-directory'; a name of `boot-module-groups' stands for its
modules.  Set it in `boot-personal-file', for example to
\(init-leader init-org).")

(defvar boot-skipped nil
  "Modules of the manifest that `boot' did not load, in order.")

(defvar boot-log nil
  "Modules loaded by `boot', in order.
Each element is (MODULE SECONDS ERROR); ERROR is nil when MODULE loaded.")

(defvar boot--after-load nil
  "Alist of (MODULE . FUNCTIONS) that MODULE added to `after-load-alist'.
`boot-reload' removes them before it evaluates MODULE again.")

(defun boot--file (module)
  "Return the file name, without extension, of MODULE.
The module `personal' is `boot-personal-file'; a module named
lisp.d/NAME is NAME.el in `boot-lisp-directory'; the others are in
`boot-modules-directory' or a contrib directory (`boot--contrib-file')."
  (let ((name (symbol-name module)))
    (cond ((eq module 'personal)
           (file-name-sans-extension (expand-file-name boot-personal-file)))
          ((string-prefix-p "lisp.d/" name)
           (expand-file-name (substring name (length "lisp.d/"))
                             boot-lisp-directory))
          ((boot--contrib-p module)
           (boot--contrib-file module))
          (t (expand-file-name name boot-modules-directory)))))

(defun boot--contrib-file (module)
  "Return the file name, without extension, of contrib MODULE, or nil.
It is looked for in `boot-contrib-directory', then in each of
`boot-contrib-directories'."
  (let ((name (symbol-name module)))
    (seq-some (lambda (directory)
                (let ((file (expand-file-name name directory)))
                  (and (file-exists-p (concat file ".el")) file)))
              (cons boot-contrib-directory boot-contrib-directories))))

(defun boot--contrib-p (module)
  "Return t if MODULE is a contrib module.
A module of the same name in `boot-modules-directory' comes first."
  (let ((file (concat (symbol-name module) ".el")))
    (and (not (file-exists-p (expand-file-name file boot-modules-directory)))
         (boot--contrib-file module)
         t)))

(defun boot--after-load-functions ()
  "Return every function waiting in `after-load-alist'."
  (apply #'append (mapcar (lambda (elt) (copy-sequence (cdr elt)))
                          after-load-alist)))

(defun boot--settle ()
  "Run the `use-package' forms Elpaca has queued, once Elpaca is loaded.
With `:ensure', Elpaca queues the whole form, `:init' included, and
would otherwise run it later, from a timer or at the end of init."
  (when (fboundp 'elpaca-wait)
    (elpaca-wait)))

(defun boot--track (module function)
  "Call FUNCTION to evaluate MODULE, then run what it queued in Elpaca.
Record what MODULE added to `after-load-alist' in `boot--after-load'."
  (let ((before (boot--after-load-functions))
        (added nil))
    (unwind-protect
        (progn
          (funcall function)
          (boot--settle))
      (dolist (f (boot--after-load-functions))
        (unless (memq f before)
          (push f added)))
      (setf (alist-get module boot--after-load) added))))

(defun boot--forget (module)
  "Remove from `after-load-alist' what MODULE added there last time.
`eval-after-load' drops only an `equal' duplicate, so without this an
edited `:config' would run in its old and new versions."
  (let ((old (alist-get module boot--after-load)))
    (dolist (elt after-load-alist)
      (let ((keep nil))
        (dolist (f (cdr elt))
          (unless (memq f old)
            (push f keep)))
        (setcdr elt (nreverse keep))))))

(defun boot--defvars (file)
  "Return the variables FILE gives a value with a top-level `defvar'."
  (with-temp-buffer
    (insert-file-contents file)
    (let ((vars nil))
      (condition-case nil
          (while t
            (let ((form (read (current-buffer))))
              (when (and (eq (car-safe form) 'defvar) (cddr form))
                (push (cadr form) vars))))
        (end-of-file nil))
      vars)))

(defun boot--unbind (vars)
  "Make the default values of VARS void and return the old ones.
The result is an alist of (VAR . VALUE) for the VARS that were bound."
  (let ((old nil))
    (with-temp-buffer               ; no buffer-local bindings here
      (dolist (var vars)
        (when (default-boundp var)
          (push (cons var (default-value var)) old)
          (makunbound var))))
    old))

(defun boot--record (module function)
  "Call FUNCTION to load MODULE; record its time and error in `boot-log'.
An error is shown as a warning and does not stop the boot."
  (let ((start (float-time))
        (err nil))
    (condition-case e
        (boot--track module function)
      (error
       (setq err e)
       (display-warning 'boot (format "Module %s failed: %S" module e) :error)))
    (setq boot-log (append boot-log
                           (list (list module (- (float-time) start) err))))))

(defun boot-wanted-p (module)
  "Return t if `boot' should load MODULE.
A module in `boot-disabled-modules' is not wanted, nor one in
`boot-optional-modules' that is missing from `boot-enabled-modules'."
  (and (not (memq module boot-disabled-modules))
       (or (not (memq module boot-optional-modules))
           (memq module boot-enabled-modules))
       t))

(defun boot-loaded-p (module)
  "Return t if MODULE was loaded by `boot' without an error."
  (let ((entry (assq module boot-log)))
    (and entry (null (nth 2 entry)))))

(defun boot--requires (module)
  "Return the modules MODULE needs, from `boot-module-requires' and its file.
The file names them on a header line \";; Requires: MODULE...\"."
  (let ((file (concat (boot--file module) ".el")))
    (append (alist-get module boot-module-requires)
            (when (file-readable-p file)
              (with-temp-buffer
                (insert-file-contents file nil 0 4000)
                (when (re-search-forward "^;; Requires: \\(.*\\)$" nil t)
                  (mapcar #'intern (split-string (match-string 1)))))))))

(defun boot--load (module)
  "Load MODULE, recording it in `boot-log', unless it is not wanted.
A module that is not wanted (see `boot-wanted-p'), or that needs one
that did not load (see `boot-module-requires'), goes to `boot-skipped'."
  (let ((missing (and (boot-wanted-p module)
                      (seq-remove #'boot-loaded-p (boot--requires module)))))
    (when missing
      (display-warning
       'boot (format "Module %s is skipped: it needs %s, which did not load"
                     module (mapconcat #'symbol-name missing ", "))))
    (if (and (boot-wanted-p module) (not missing))
        (boot--record module (lambda () (require module (boot--file module))))
      (setq boot-skipped (append boot-skipped (list module))))))

(defun boot-package-disabled-p (name)
  "Return t if the `use-package' form for NAME being read is to do nothing.
That is when NAME is in `boot-disabled-packages' and the form is a
module's: the user's own forms, in `boot-lisp-directory', always run."
  (and (memq name boot-disabled-packages)
       (not boot--lisp-d-flag)))

(defun boot--package-wanted (name _args)
  "Return the `:if' that skips NAME's form when NAME is disabled.
For `use-package-defaults': see `boot-disabled-packages'."
  `(not (memq ',name boot-disabled-packages)))

(defun boot--no-if-p (_name args)
  "Return t if a module's `use-package' keyword list ARGS has no `:if'.
A form of `boot-lisp-directory' gets none: it is the user's own."
  (and (not boot--lisp-d-flag)
       (not (plist-member args :if))))

(defun boot-disable-packages ()
  "Make `use-package' honor `boot-disabled-packages'.
Each form without its own `:if' gets one that tests the list."
  (require 'use-package)
  (add-to-list 'use-package-defaults
               (list :if #'boot--package-wanted #'boot--no-if-p)
               t))

(defun boot-personal ()
  "Load `boot-personal-file' when it exists, logged as `personal'.
It loads before Elpaca, so it only sets variables and hooks: no
`use-package' with `:ensure'.  The modules leave its variables alone."
  (when (file-exists-p boot-personal-file)
    (boot--record 'personal
                  (lambda () (load (boot--file 'personal) nil t)))))

(defun boot--user-file-ensure ()
  "Create `boot-lisp-directory' and `boot-user-file' when missing.
The user file starts as a copy of `boot-user-template'."
  (make-directory boot-lisp-directory t)
  (unless (or (file-exists-p boot-user-file)
              (not (file-exists-p boot-user-template)))
    (copy-file boot-user-template boot-user-file)
    (message "Wrote %s from %s" boot-user-file
             (file-name-nondirectory boot-user-template))))

(defvar boot-project-packages nil
  "The packages queued before lisp.d loaded, a list of symbols.
Those of the modules and their dependencies: what lisp.d adds after
them is the user's own, which EaaLM's pins leave out.")

(defun boot-lisp ()
  "Load every .el file of `boot-lisp-directory', after the modules.
Each is logged in `boot-log' as lisp.d/NAME and can be reloaded with
\[boot-reload].  `boot-user-file' is created first when missing."
  (when (fboundp 'elpaca--queued)
    (setq boot-project-packages (mapcar #'car (elpaca--queued))))
  (boot--user-file-ensure)
  (dolist (file (directory-files boot-lisp-directory nil "\\`[^.].*\\.el\\'"))
    (let ((module (intern (concat "lisp.d/" (file-name-sans-extension file)))))
      (boot--record module
                    (lambda ()
                      (let ((boot--lisp-d-flag t))
                        (load (boot--file module) nil t)))))))

(defun boot-user-file-edit ()
  "Visit `boot-user-file', creating it from the template when missing."
  (interactive)
  (boot--user-file-ensure)
  (find-file boot-user-file))

(defun boot-user-file-diff ()
  "Compare `boot-user-file' with `boot-user-template' in ediff.
Do it after updating the configuration, to take what is new."
  (interactive)
  (boot--user-file-ensure)
  (ediff-files boot-user-file boot-user-template))

(defmacro boot (&rest modules)
  "Load MODULES, symbols naming modules/MODULE.el, in order.
Each module's queued Elpaca forms run before the next module loads."
  `(progn ,@(mapcar (lambda (m) `(boot--load ',m)) modules)))

(defun boot--enabled-modules ()
  "Return `boot-enabled-modules' with each group named in it expanded.
A name of `boot-module-groups' is replaced by its modules; a module
named twice is kept where it comes first."
  (delete-dups
   (mapcan (lambda (module)
             (copy-sequence (or (alist-get module boot-module-groups)
                                (list module))))
           boot-enabled-modules)))

(defun boot-contrib ()
  "Load the contrib modules in `boot-enabled-modules', in that order.
A group name there stands for its modules (`boot-module-groups').  Say
so when a name is no module at all: it may be misspelled."
  (dolist (module (boot--enabled-modules))
    (cond ((boot--contrib-p module)
           (boot--load module))
          ((not (file-exists-p (concat (boot--file module) ".el")))
           (display-warning
            'boot (format "No module %s in contrib/ or `boot-contrib-directories' (`boot-enabled-modules')"
                          module))))))

(defun boot-reload (module)
  "Evaluate MODULE, a symbol naming modules/MODULE.el, again.
A contrib module is contrib/MODULE.el, MODULE `personal' is
`boot-personal-file', and lisp.d/NAME is a file of `boot-lisp-directory'.  What happens, tested in the
running Emacs:

- The file is loaded, so its top-level forms run again, in order.
- A top-level `defvar' with a value is reset to it, as \\[eval-defun]
  does.  A `defvar' inside another form, and a `defcustom', keep their
  current values.
- Elpaca queues each `use-package' form with `:ensure', `:init'
  included.  `boot-reload' waits for Elpaca to run them, whether it is
  called with \\[execute-extended-command] or from Lisp, so they are
  done when it returns.
- `:init', `:bind', `:hook' and `:custom' apply again at once.
- `:config' runs again at once when its package is loaded.  When the
  package is not loaded yet, the new `:config' replaces the one MODULE
  queued before and runs once, when the package loads.
- Only MODULE's forms run; the packages' own code is not reloaded.
- Reloading adds and changes, it never removes: a key binding, hook or
  mode deleted from MODULE stays in effect until Emacs restarts."
  (interactive
   (list (intern (completing-read "Reload module: "
                                  (mapcar (lambda (entry) (symbol-name (car entry)))
                                          boot-log)
                                  nil t))))
  (let* ((file (boot--file module))
         (old (boot--unbind (boot--defvars (concat file ".el")))))
    (boot--forget module)
    (unwind-protect
        (let ((boot--lisp-d-flag (string-prefix-p "lisp.d/" (symbol-name module))))
          (boot--track module (lambda () (load file nil nil nil t))))
      ;; A failed load must not leave a variable void.
      (dolist (cell old)
        (unless (default-boundp (car cell))
          (set-default (car cell) (cdr cell)))))
    (message "Reloaded module %s" module)))

;;;; Contrib hints

(defun boot--module-handles (module)
  "Return the file name regexps MODULE handles, from its file's header.
The file names each on a header line of its own, \";; Handles: REGEXP\",
read as it is written there (\\. for a dot), above its Commentary."
  (let ((file (concat (boot--file module) ".el")))
    (when (file-readable-p file)
      (with-temp-buffer
        (insert-file-contents file nil 0 4000)
        (let ((end (save-excursion
                     (re-search-forward "^;;; Commentary:" nil 'move)))
              regexps)
          (while (re-search-forward "^;; Handles: \\(.+\\)$" end t)
            (push (string-trim (match-string 1)) regexps))
          (nreverse regexps))))))

(defun boot--contrib-modules ()
  "Return the contrib modules there are, in contrib/ and the others.
Those are `boot-contrib-directory' and `boot-contrib-directories'."
  (delete-dups
   (mapcan (lambda (directory)
             (and (file-directory-p directory)
                  (mapcar (lambda (file) (intern (file-name-base file)))
                          (directory-files directory nil "\\`init-.*\\.el\\'"))))
           (cons boot-contrib-directory boot-contrib-directories))))

(defvar boot--handles 'unread
  "The contrib modules' headers, as (REGEXP . MODULE), or `unread'.
Read by `boot--handles' the first time a file opens, not at startup.")

(defun boot--handles ()
  "Return (REGEXP . MODULE) for each file name a contrib module handles."
  (when (eq boot--handles 'unread)
    (setq boot--handles
          (mapcan (lambda (module)
                    (mapcar (lambda (regexp) (cons regexp module))
                            (boot--module-handles module)))
                  (boot--contrib-modules))))
  boot--handles)

(defvar boot--hinted nil
  "The contrib modules `boot-contrib-hint' has named already.")

(defun boot--hint-for (file)
  "Return the contrib module to name for FILE, or nil.
That is the first one whose header says it handles FILE, unless it is
enabled, loaded or named already."
  (let ((enabled (boot--enabled-modules)))
    (seq-some (pcase-lambda (`(,regexp . ,module))
                (and (string-match-p regexp file)
                     (not (memq module enabled))
                     (not (boot-loaded-p module))
                     (not (memq module boot--hinted))
                     module))
              (boot--handles))))

(defun boot-contrib-hint ()
  "Say which contrib module handles this buffer's file, when it is off.
Once a module, for the session.  For `find-file-hook'."
  (when-let* ((file buffer-file-name)
              (module (boot--hint-for file)))
    (push module boot--hinted)
    (message "%s handles %s: add it to boot-enabled-modules"
             module (if-let* ((extension (file-name-extension file)))
                        (format ".%s files" extension)
                      (format "files like %s" (file-name-nondirectory file))))))

;;;; Startup time

(defvar boot-ready nil
  "How long the last start took, as (SECONDS GCS GC-SECONDS), or nil.
SECONDS runs from Emacs's start to a ready frame, at the end of
`window-setup-hook'; GCS is the number of garbage collections by then
and GC-SECONDS their time.  \\[boot-time] shows it.")

(defun boot--ready ()
  "Record in `boot-ready' how long the start took.
For `window-setup-hook', last.  `emacs-init-time' stops sooner, before
`after-init-hook', where Elpaca loads the packages."
  (setq boot-ready (list (float-time (time-subtract nil before-init-time))
                         gcs-done gc-elapsed)))

(defun boot-time ()
  "Say how long the last start took, from Emacs's start to a ready frame."
  (interactive)
  (if (not boot-ready)
      (message "Emacs has not finished starting")
    (pcase-let ((`(,seconds ,gcs ,gc-seconds) boot-ready))
      (message "Ready in %.2f seconds (init %s), %d garbage collections (%.2f seconds)"
               seconds (emacs-init-time "%.2f seconds") gcs gc-seconds))))

(add-hook 'window-setup-hook #'boot--ready 100)

;;;; Old names

(defconst boot-old-names
  '((my/projects . eaalm-projects)
    (my/theme-dark . eaalm-theme-dark)
    (my/theme-light . eaalm-theme-light)
    (my/breadcrumbs-depth . eaalm-breadcrumbs-depth)
    (my/leader-map . eaalm-leader-map)
    (my/env . eaalm-env)
    (my/path-insert . eaalm-path-insert)
    (my/path-append . eaalm-path-append)
    (eaalm-sandbox-mail-store . eaalm-mail-store)
    (eaalm-sandbox-fetch-flag . eaalm-mail-fetch-flag))
  "Variables a user may have set by a former name: (OLD . NEW).")

;; Before the personal file, which may set them.
(pcase-dolist (`(,old . ,new) boot-old-names)
  (define-obsolete-variable-alias old new "1.0"))
(define-obsolete-function-alias 'my/theme-load #'eaalm-theme-load "1.0")
(define-obsolete-function-alias 'eaalm-readme #'eaalm-manual "1.0")
(define-obsolete-function-alias
  'my/apply-env-and-path #'eaalm-apply-env-and-path "1.0")

;;;; Modules

(boot-personal)
(boot-disable-packages)

(boot init-defaults
      init-elpaca
      init-look
      init-env
      init-completion
      init-review
      init-code
      init-web
      init-langs
      init-lsp
      init-dap
      init-lisp
      init-comms
      init-ai
      ;; optional: `boot-enabled-modules'
      init-evil
      init-leader)

(boot-contrib)

;;;; Your Lisp, last

(boot-lisp)

;;; init.el ends here
