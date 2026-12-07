;;; eaalm-test-init-defaults.el --- Holy or evil  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'eaalm-setup)

(defvar eaalm-keys)
(defvar boot-enabled-modules)

(ert-deftest init-defaults-who-decides-the-keys ()
  "The personal file first, then the saved answer; with neither, holy.
A personal file from before there was a question, which turns on the
module itself, has answered it."
  (pcase-dolist
      (`(,personal ,modules ,saved ,evil ,asked)
       '((nil  ()          nil  nil t)
         (nil  ()          holy nil nil)
         (nil  ()          evil t   nil)
         (holy ()          evil nil nil)
         (evil ()          holy t   nil)
         (nil  (init-evil) nil  t   nil)
         (nil  (init-evil) holy t   nil)))
    (ert-info ((format "personal file: %s %s, saved: %s" personal modules saved))
      (eaalm-test-with-directory directory
        (let ((eaalm-setup-file (expand-file-name "setup.eld" directory))
              (eaalm-setup-questions nil)
              (emacs-startup-hook nil)
              (eaalm-keys personal)
              (boot-enabled-modules modules))
          (when saved
            (with-temp-file eaalm-setup-file
              (prin1 `((eaalm-keys . ,saved)) (current-buffer))))
          (eaalm-test-configure 'init-defaults 'eaalm-setup)
          (should (eq evil (and (memq 'init-evil boot-enabled-modules) t)))
          (should (eq asked (and (eaalm-setup--unanswered) t))))))))

(ert-deftest init-defaults-a-secret-in-memory-is-not-backed-up ()
  "\"pass edit\" is safe because the decrypted file is only in memory.
Backups go to one directory on the disk, and the first save of the entry
would put the old password there."
  (eaalm-test-with-directory backups
    (let ((backup-directory-alist nil)
          (user-emacs-directory (file-name-as-directory backups)))
      (eaalm-test-configure 'init-defaults 'better-defaults)
      (should (string-prefix-p
               "/dev/shm/pass.x/"
               (make-backup-file-name "/dev/shm/pass.x/y-mail.txt")))
      (should (string-prefix-p backups
                               (make-backup-file-name "/home/me/notes.txt"))))))

;;; eaalm-test-init-defaults.el ends here
