;;; eaalm-test-better-shell-lite.el --- Which shell is reused  -*- lexical-binding: t; -*-

;;; Commentary:

;; Reusing a shell types a cd into it, so it must not be one where the
;; user was in the middle of something.

;;; Code:

(require 'eaalm-helper)
(require 'shell)
(require 'better-shell-lite)

(defun eaalm-test--shell-for (directory shells)
  "Return what `better-shell-for-dir' does for DIRECTORY, given SHELLS.
SHELLS is a list of (NAME DIRECTORY DRAFT), idle shells; DRAFT non-nil
means a command typed and not sent.  The result is (NAME SENT), with
SENT the line typed into it, or (new SENT) for a new shell."
  (let* ((buffers (let ((make (lambda (name directory)
                                      (with-current-buffer
                                          (generate-new-buffer name)
                                        (setq default-directory directory)
                                        (current-buffer)))))
                    (cons (cons (funcall make "new" directory) nil)
                          (mapcar (lambda (shell)
                                    (cons (funcall make (car shell) (nth 1 shell))
                                          (nth 2 shell)))
                                  shells))))
         (chosen nil))
    (unwind-protect
        (cl-letf (((symbol-function 'better-shell-idle-shells)
                   (lambda () (mapcar #'car (cdr buffers))))
                  ((symbol-function 'better-shell-draft-p)
                   (lambda (buffer) (cdr (assq buffer buffers))))
                  ((symbol-function 'shell) (lambda (_) (caar buffers)))
                  ((symbol-function 'comint-send-input) #'ignore)
                  ((symbol-function 'pop-to-buffer)
                   (lambda (buffer) (setq chosen buffer))))
          (better-shell-for-dir directory)
          (with-current-buffer chosen
            (list (buffer-name) (buffer-string))))
      (mapc (lambda (entry) (kill-buffer (car entry))) buffers))))

(ert-deftest better-shell-a-command-being-typed-is-never-overwritten ()
  (pcase-dolist
      (`(,shells ,chosen ,sent)
       '(((("there" "/other/" nil) ("here" "/here/" nil)) "here"  "")
         ((("here" "/here/" t))                           "here"  "")
         ((("there" "/other/" nil))                       "there" "cd /here/")
         ((("draft" "/other/" t) ("there" "/other/" nil)) "there" "cd /here/")
         ((("draft" "/other/" t))                         "new"   "")
         (()                                              "new"   "")))
    (ert-info ((format "%S" shells))
      (should (equal (list chosen sent)
                     (eaalm-test--shell-for "/here/" shells))))))

(ert-deftest better-shell-a-directorys-name-is-never-run ()
  "A cloned repository can have any name."
  (should (equal (list "there" "cd /\\$\\(reboot\\)/")
                 (eaalm-test--shell-for "/$(reboot)/"
                                        '(("there" "/other/" nil))))))

;;; eaalm-test-better-shell-lite.el ends here
