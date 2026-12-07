;;; eaalm-test-init-passwords.el --- Where a password may go  -*- lexical-binding: t; -*-

;;; Commentary:

;; The contrib module init-passwords: what is asked first, and that a
;; password typed in Emacs does not end up in a file of Emacs's.

;;; Code:

(require 'eaalm-helper)
(require 'auth-source)
(require 'auth-source-pass)
(require 'savehist)

(ert-deftest eaalm-test-passwords-typed-one-is-not-in-the-history-file ()
  "A command's arguments stay in `command-history', passwords too.
savehist saves that list as soon as \\[repeat-complex-command] was used."
  (eaalm-test-with-directory directory
    (let ((savehist-file (expand-file-name "history" directory))
          (savehist-ignored-variables nil)
          (savehist-minibuffer-history-variables '(command-history))
          (command-history '((password-store-insert "web/example.org" "s3cret"))))
      (eaalm-test-configure 'init-passwords 'savehist)
      (savehist-save)
      (with-temp-buffer
        (insert-file-contents savehist-file)
        (should-not (search-forward "s3cret" nil t))))))

(ert-deftest eaalm-test-passwords-authinfo-comes-before-the-store ()
  "The store is asked only for what ~/.authinfo does not have.
Reading an entry may ask for a passphrase, so a background job that
finds its token in the file must not open one of the same name."
  (eaalm-test-with-directory directory
    (let* ((file (expand-file-name "authinfo" directory))
           (auth-source-pass-filename directory)
           (auth-sources (list file))
           (auth-source-do-cache nil)
           (opened nil))
      (write-region "machine both.example.org login me password in-file\n"
                    nil file nil 'silent)
      (eaalm-test-configure 'init-passwords 'auth-source-pass)
      (cl-letf (((symbol-function 'auth-source-pass-entries)
                 (lambda () '("both.example.org" "store.example.org")))
                ((symbol-function 'auth-source-pass--read-entry)
                 (lambda (entry) (push entry opened) "in-store\n")))
        (should (equal (auth-source-pick-first-password :host "both.example.org")
                       "in-file"))
        (should-not opened)
        (should (equal (auth-source-pick-first-password :host "store.example.org")
                       "in-store"))))))

(provide 'eaalm-test-init-passwords)
;;; eaalm-test-init-passwords.el ends here
