;;; eaalm-test-init-comms.el --- What goes to NickServ  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'auth-source)
(require 'rcirc)

(ert-deftest init-comms-no-password-means-no-identification ()
  "An account without one in ~/.authinfo would be identified with the
password \"nil\", sent to the server in the user's name."
  (eaalm-test-with-directory directory
    (let* ((file (expand-file-name "authinfo" directory))
           (auth-sources (list file))
           (auth-source-do-cache nil)
           (rcirc-authinfo nil))
      (with-temp-file file
        (insert "machine irc.libera.chat login me port 6697\n"))
      (eaalm-test-configure 'init-comms 'rcirc)
      (should-not rcirc-authinfo)
      (with-temp-file file
        (insert "machine irc.libera.chat login me port 6697 password p\n"))
      (eaalm-test-configure 'init-comms 'rcirc)
      (should (equal '(("libera\\.chat" nickserv "me" "p")) rcirc-authinfo)))))

(defvar eaalm-mail-store)
(defvar wl-draft-folder)

(ert-deftest init-comms-the-mail-program-finds-your-store ()
  "With your mail on disk, Wanderlust takes its folders from the store.
A folder that the personal file names stays as it is."
  (let ((eaalm-mail-store "~/Mail/")
        (wl-draft-folder "%Drafts"))
    (unwind-protect
        (progn
          (eaalm-test-configure 'init-comms 'wl)
          (should (equal ".~/Mail/INBOX" (symbol-value 'wl-default-folder)))
          (should (equal ".~/Mail/Sent" (symbol-value 'wl-fcc)))
          (should (equal "%Drafts" wl-draft-folder)))
      (mapc #'makunbound '(wl-default-folder wl-fcc wl-trash-folder)))))

(require 'eaalm-setup)
(defvar eaalm-mail-program)
(defvar boot-enabled-modules)

(ert-deftest init-comms-who-decides-the-mail-program ()
  "The personal file first, then the saved answer; with neither,
Wanderlust, and the question is asked.  notmuch and Gnus turn on their
contrib modules.  A personal file from before there was a question,
which turns on a module itself, has answered it."
  (pcase-dolist
      (`(,personal ,modules ,saved ,loaded ,asked)
       '((nil        ()               nil     ()                 t)
         (nil        ()               notmuch (init-mail-notmuch) nil)
         (nil        ()               gnus    (init-mail-gnus)    nil)
         (wanderlust ()               gnus    ()                 nil)
         (gnus       ()               notmuch (init-mail-gnus)    nil)
         (nil        (init-mail-gnus) nil     (init-mail-gnus)    nil)))
    (ert-info ((format "personal file: %s %s, saved: %s" personal modules saved))
      (eaalm-test-with-directory directory
        (let ((eaalm-setup-file (expand-file-name "setup.eld" directory))
              (eaalm-setup-questions nil)
              (emacs-startup-hook nil)
              (eaalm-mail-program personal)
              (boot-enabled-modules (copy-sequence modules)))
          (when saved
            (with-temp-file eaalm-setup-file
              (prin1 `((eaalm-mail-program . ,saved)) (current-buffer))))
          (eaalm-test-configure 'init-comms 'eaalm-setup)
          (should (equal loaded boot-enabled-modules))
          (should (eq asked (and (eaalm-setup--unanswered) t))))))))

;;; eaalm-test-init-comms.el ends here
