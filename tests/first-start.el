;;; first-start.el --- What is wrong with an Emacs that just started  -*- lexical-binding: t; -*-

;;; Commentary:

;; Loaded by tests/first-start into a running EaaLM.  Here is what only a
;; real start shows: that the packages at their pins work with the
;; modules, and that the keys name commands that exist.

;;; Code:

(require 'cl-lib)

(defvar boot-log)
(defvar boot-skipped)
(defvar eaalm-code-keys)
;; Holy has no leader until init-leader is enabled; its keys are checked anyway.
(require 'leader-keys (locate-user-emacs-file "lib/leader-keys"))
(declare-function boot-loaded-p "init" (module))
(declare-function eaalm-channel--git "eaalm-channel" (directory &rest args))
(declare-function eaalm-channel--source "eaalm-channel" (pin))
(declare-function eaalm-channel--pending "eaalm-channel" (pins))
(declare-function eaalm-channel--pins "eaalm-channel" ())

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

(defun eaalm-first-start-check (keys file)
  "Write to FILE what is wrong in this Emacs, started with KEYS.
One thing a line; an empty file means that nothing is."
  (with-temp-file file
    (dolist (problem (eaalm-first-start--problems keys))
      (insert (string-replace "\n" " " problem) "\n"))))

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
   (eaalm-first-start--not-commands (mapcar #'cdr eaalm-code-keys))
   (eaalm-first-start--not-commands
    (seq-remove #'stringp (mapcar #'cadr leader-keys)))))

(provide 'first-start)
;;; first-start.el ends here
