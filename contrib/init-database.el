;;; init-database.el --- SQL, with saved connections -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Databases from Emacs, with the built-in sql.el: SQLite, PostgreSQL,
;; MySQL, MariaDB and the others it knows.  It runs the database's own
;; program (sqlite3, psql, mysql) in a buffer, and SQL files are sent to
;; it.
;;
;;   M-x sql-connect            open one of `sql-connection-alist'
;;   M-x sql-postgres           (sql-sqlite, sql-mysql, sql-mariadb) open
;;                              one that is not saved, and be asked
;;   C-c C-c                    in a SQL file: send the paragraph
;;   C-c C-r, C-c C-b           send the region, the buffer
;;   C-c C-l a, C-c C-l t       list the tables, describe one
;;   M-x sqlite-mode-open-file  browse an SQLite file, without sqlite3
;;
;; The programs are not installed by this module; a missing one is named
;; when you connect.
;;
;; The connections are personal: `sql-connection-alist' in ~/.personal.el,
;; without passwords.  Those are in ~/.authinfo (any of `auth-sources'),
;; a line each, where the machine is SERVER/DATABASE:
;;
;;   machine db.example.com/shop port 5432 login you password ...
;;
;; A file says which SQL it is written in on its first line:
;;
;;   -- -*- sql-product: postgres -*-

;;; Code:

(use-package sql
  :ensure nil
  :defer t
  :preface
  (defun eaalm-sql-password (_prompt)
    "Return the saved password of this buffer's connection, or nil.
For `comint-password-function': psql asks for the password once it
runs, where the other programs get it when they start.  Only the first
question is answered; any later one is for a new password."
    (setq comint-password-function nil)
    (let ((password (funcall sql-password-search-wallet-function
                             sql-password-wallet sql-product
                             sql-user sql-server sql-database sql-port)))
      (if (functionp password) (funcall password) password)))
  (defun eaalm-sql-interactive-setup ()
    "Keep each row of a table on one line, and know the password, here."
    (setq truncate-lines t
          comint-password-function #'eaalm-sql-password))
  :custom
  ;; The prompts sql.el waits for; newer versions of sqlite3 have others.
  (sql-sqlite-options '("-cmd" ".prompt 'sqlite> ' '   ...> '"))
  :hook (sql-interactive-mode . eaalm-sql-interactive-setup)
  :init
  ;; Unless the personal file set it, nil included: sql.el is not loaded.
  (unless (boundp 'sql-password-wallet)
    (setq sql-password-wallet auth-sources)))

;; Indentation, which sql.el does not have.  It turns this on by itself
;; (`sql-use-indent-support').
(use-package sql-indent
  :ensure t
  :defer t)

(provide 'init-database)
;;; init-database.el ends here
