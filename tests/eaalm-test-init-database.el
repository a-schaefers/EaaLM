;;; eaalm-test-init-database.el --- Who is told the database's password  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'auth-source)
(require 'sql)

(defconst eaalm-test-psql
  "#!/bin/sh
printf 'Password for user you: '; read -r one
printf 'Enter new password: '; read -r two
printf 'told %s, %s\\nshop=# ' \"$one\" \"$two\"; read -r quit
"
  "A stand-in for psql that asks for two passwords and says what it got.")

(defun eaalm-test-psql-told (line)
  "Return what psql gets when LINE is in ~/.authinfo.
A question that Emacs asks is answered with \"typed\"."
  (eaalm-test-with-directory directory
    (let* ((file (expand-file-name "authinfo" directory))
           (sql-password-wallet (list file))
           (sql-postgres-program (expand-file-name "psql" directory))
           (auth-source-do-cache nil)
           (kill-buffer-query-functions nil)
           (sql-connection-alist
            '(("shop" (sql-product 'postgres) (sql-server "db.example.com")
               (sql-database "shop") (sql-user "you")))))
      (write-region line nil file nil 'silent)
      (write-region eaalm-test-psql nil sql-postgres-program nil 'silent)
      (set-file-modes sql-postgres-program #o700)
      (cl-letf (((symbol-function 'read-passwd) (lambda (&rest _) "typed")))
        (with-current-buffer (sql-connect "shop")
          (goto-char (point-min))
          (re-search-forward "told \\(.*\\)")
          (prog1 (match-string-no-properties 1)
            (kill-buffer)))))))

(ert-deftest init-database-psql-gets-the-saved-password-once ()
  "psql asks for the password, so what is in ~/.authinfo answers.
A second question is about a new password (\\password): answered too, it
would set one that nobody chose.  And another database on the same
server is another account."
  (eaalm-test-configure 'init-database 'sql)
  (should (equal "saved, typed"
                 (eaalm-test-psql-told
                  "machine db.example.com/shop login you password saved\n")))
  (should (equal "typed, typed"
                 (eaalm-test-psql-told
                  "machine db.example.com/stock login you password saved\n"))))

;;; eaalm-test-init-database.el ends here
