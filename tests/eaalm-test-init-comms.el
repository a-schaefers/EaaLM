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

;;; eaalm-test-init-comms.el ends here
