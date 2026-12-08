;;; first-start.el --- What is wrong with an Emacs that just started  -*- lexical-binding: t; -*-

;;; Commentary:

;; Loaded by tests/first-start into a running EaaLM.  Here is what only a
;; real start shows: that the packages at their pins work with the
;; modules, and that the keys name commands that exist.  With every contrib
;; module on, each of their packages is loaded as well: they wait until
;; they are used, so a start alone says little about them.

;;; Code:

(require 'cl-lib)

(defvar boot-log)
(defvar boot-contrib-directory)
(defvar personal-keybindings)
(defvar boot-skipped)
(defvar eaalm-code-keys)
;; Holy has no leader until init-leader is enabled; its keys are checked anyway.
(require 'leader-keys (locate-user-emacs-file "lib/leader-keys"))
(declare-function boot-loaded-p "init" (module))
(declare-function eaalm-channel--git "eaalm-channel" (directory &rest args))
(declare-function eaalm-channel--source "eaalm-channel" (pin))
(declare-function boot--contrib-p "init" (module))
(declare-function boot--file "init" (module))
(declare-function eaalm-test-typing-differs "eaalm-helper" (sample))
(declare-function eaalm-channel--pending "eaalm-channel" (pins))
(declare-function eaalm-channel--pins "eaalm-channel" ())
(declare-function elpaca--queued "elpaca" (&optional n))
(declare-function evil-local-mode "evil-core" (&optional arg))
(declare-function evil-normalize-keymaps "evil-core" (&optional state))

(defun eaalm-first-start--failed-modules ()
  "Return a line for each module that failed to load."
  (mapcar (lambda (entry) (format "%s: %S" (car entry) (nth 2 entry)))
          (seq-filter (lambda (entry) (nth 2 entry)) boot-log)))

(defun eaalm-first-start--errors ()
  "Return the errors in *Warnings*.
`use-package' catches what a form signals and only warns, so a module
can be in `boot-log' as loaded with a package in it that is not."
  (when-let* ((buffer (get-buffer "*Warnings*")))
    (with-current-buffer buffer
      (save-excursion
        (goto-char (point-min))
        (let ((lines nil))
          (while (re-search-forward "^.*\\_<Error (.*$" nil t)
            (push (string-trim (match-string-no-properties 0)) lines))
          (nreverse lines))))))

(defun eaalm-first-start--not-commands (commands)
  "Return a line for each of COMMANDS, a list of symbols, that is not one."
  (mapcar (lambda (command) (format "a key runs %s, which is no command" command))
          (seq-remove #'commandp commands)))

;;;; Loading and keys

(defun eaalm-first-start--on-p (form)
  "Return t if FORM, a `use-package' form, is not turned off by itself."
  (cl-loop for (key value) on (cddr form)
           never (pcase key
                   (:disabled t)
                   ((or :if :when) (not (eval value t)))
                   (:unless (eval value t)))))

(defun eaalm-first-start--packages (module)
  "Return the packages that MODULE, a contrib module, configures."
  (with-temp-buffer
    (insert-file-contents (concat (boot--file module) ".el"))
    (let ((packages nil))
      (condition-case nil
          (while t
            (let ((form (read (current-buffer))))
              (when (and (eq (car-safe form) 'use-package)
                         (eaalm-first-start--on-p form))
                (push (cadr form) packages))))
        (end-of-file (nreverse packages))))))

(defun eaalm-first-start--try (what function)
  "Call FUNCTION; return nil, or a line that says WHAT failed and how.
A question is a failure: nobody is there to answer."
  (cl-letf* ((ask (lambda (&rest args) (error "It asks: %s" (car args))))
             ((symbol-function 'y-or-n-p) ask)
             ((symbol-function 'yes-or-no-p) ask)
             ((symbol-function 'read-from-minibuffer) ask)
             ((symbol-function 'read-string) ask)
             ((symbol-function 'completing-read) ask))
    (condition-case err
        (progn (funcall function) nil)
      (error (format "%s: %s" what (error-message-string err))))))

(defun eaalm-first-start--load-contrib ()
  "Load each package of the contrib modules; return what went wrong."
  (cl-loop for (module) in boot-log
           when (boot--contrib-p module)
           append (cl-loop
                   for package in (eaalm-first-start--packages module)
                   for problem = (eaalm-first-start--try
                                  (format "%s, loading %s" module package)
                                  (lambda () (require package)))
                   when problem collect problem)))

(defun eaalm-first-start--dead-keys ()
  "Return a line for each key bound by a `:bind' to no command.
`use-package' makes an autoload of any name, so each one is loaded."
  (cl-loop for (key command) in personal-keybindings
           for problem = (and (symbolp command) command
                              (eaalm-first-start--try
                               (format "%s" (car key))
                               (lambda ()
                                 (autoload-do-load (symbol-function command)
                                                   command)
                                 (unless (commandp command)
                                   (error "%s is no command" command)))))
           when problem collect problem))

(defun eaalm-first-start--typing ()
  "Type the files in tests/typed/contrib/; return what came out different.
Their modes are packages, so this is not done in tests/run."
  (require 'eaalm-helper (locate-user-emacs-file "tests/eaalm-helper"))
  (let ((directory (locate-user-emacs-file "tests/typed/contrib/")))
    (cl-loop for file in (and (file-directory-p directory)
                              (directory-files directory nil "\\`[^.]"))
             for sample = (concat "contrib/" file)
             for problem = (eaalm-first-start--try
                            (format "typing %s" sample)
                            (lambda ()
                              (when-let* ((wrong (eaalm-test-typing-differs sample)))
                                (error "Line %d should be %S, not %S"
                                       (nth 1 wrong) (nth 2 wrong) (nth 3 wrong)))))
             when problem collect problem)))

(defun eaalm-first-start--contrib-problems ()
  "Return what is wrong with the contrib modules, all of them on."
  (let ((missing (seq-remove
                  (lambda (file)
                    (assq (intern (file-name-sans-extension file)) boot-log))
                  (directory-files boot-contrib-directory nil "\\.el\\'"))))
    (append (and missing (list (format "did not load: %s" missing)))
            (eaalm-first-start--load-contrib)
            (eaalm-first-start--typing)
            ;; What a `:config' signaled just now is only a warning, too.
            (eaalm-first-start--errors))))

;;;; Evil

(defun eaalm-first-start--leader-everywhere ()
  "Return a line for each mode where SPC is not the leader, with Evil.
evil-collection gives SPC a key of Magit's and Dired's; the leader's
keymap must come before theirs."
  (cl-loop for (mode feature) in '((magit-status-mode magit) (dired-mode dired))
           for problem = (eaalm-first-start--try
                          (format "SPC in %s" mode)
                          (lambda ()
                            (require feature)
                            (with-temp-buffer
                              (if (eq mode 'dired-mode)
                                  (dired-mode default-directory)
                                (funcall mode))
                              (evil-local-mode 1)
                              (evil-normalize-keymaps)
                              (unless (eq (key-binding (kbd "SPC f f")) #'find-file)
                                (error "It runs %S, not the leader"
                                       (key-binding (kbd "SPC")))))))
           when problem collect problem))

(defun eaalm-first-start--evil-p (name)
  "Return t if NAME, a symbol or a string, is Evil's or of its family."
  (and (string-match-p "\\`evil\\(?:-\\|\\'\\)"
                       (if (symbolp name) (symbol-name name) name))
       t))

(defun eaalm-first-start--evil-left-out ()
  "Return a line for each part of Evil that a holy start has.
Nothing done for Evil may reach a holy user's Emacs: no package of
its family queued, and so built, on the load path or loaded."
  (append
   (cl-loop for (id) in (elpaca--queued)
            when (eaalm-first-start--evil-p id)
            collect (format "holy, but %s is queued" id))
   (cl-loop for directory in load-path
            when (eaalm-first-start--evil-p
                  (file-name-nondirectory (directory-file-name directory)))
            collect (format "holy, but %s is on the load path" directory))
   (cl-loop for feature in features
            when (eaalm-first-start--evil-p feature)
            collect (format "holy, but %s is loaded" feature))))

;;;; The check

(defun eaalm-first-start-check (start file)
  "Write to FILE what is wrong in this Emacs, START of tests/first-start.
One thing a line; an empty file means that nothing is."
  (let ((problems (append (eaalm-first-start--problems
                           (if (eq start 'evil) 'evil 'holy))
                          (and (eq start 'contrib)
                               (eaalm-first-start--contrib-problems)))))
    (with-temp-file file
      (dolist (problem (delete-dups problems))
        (insert (string-replace "\n" " " problem) "\n")))))

(defun eaalm-first-start--fat-clones ()
  "Return a line for each package cloned with the files of all its commits.
`eaalm-channel--lean-clone' prevents it, by the name of a function that is
private to Elpaca.  The installer clones Elpaca itself."
  (cl-loop for pin in (eaalm-channel--pins)
           for source = (eaalm-channel--source pin)
           when (and (file-directory-p source)
                     (not (equal "elpaca" (plist-get (cdr pin) :directory)))
                     (not (eaalm-channel--git source "config"
                                              "remote.origin.partialclonefilter")))
           collect (format "cloned with its whole history: %s" (car pin))))

(defun eaalm-first-start--problems (keys)
  "Return what is wrong in this Emacs, started with KEYS, as strings.
KEYS is `holy' or `evil'."
  (append
   (eaalm-first-start--failed-modules)
   (eaalm-first-start--errors)
   (mapcar (lambda (pin) (format "not at its pin: %s" (car pin)))
           (eaalm-channel--pending (eaalm-channel--pins)))
   (eaalm-first-start--fat-clones)
   (unless (eq (eq keys 'evil) (boot-loaded-p 'init-evil))
     (list (format "asked for %s, but skipped %S" keys boot-skipped)))
   (eaalm-first-start--dead-keys)
   (if (eq keys 'evil)
       (eaalm-first-start--leader-everywhere)
     (eaalm-first-start--evil-left-out))
   (eaalm-first-start--not-commands (mapcar #'cdr eaalm-code-keys))
   (eaalm-first-start--not-commands
    (seq-remove #'stringp (mapcar #'cadr leader-keys)))))

(provide 'first-start)
;;; first-start.el ends here
