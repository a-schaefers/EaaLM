;;; eaalm-test-init-mail-gnus.el --- Gnus, for new and old users  -*- lexical-binding: t; -*-

;;; Commentary:

;; The contrib module init-mail-gnus: whose files and accounts Gnus takes,
;; and what it never fetches.

;;; Code:

(require 'eaalm-helper)

(defvar gnus-home-directory)
(defvar gnus-newsgroup-name)
(defvar gnus-select-method)
(declare-function gnus-blocked-images "gnus-art" ())

(defun eaalm-test--gnus-home (home)
  "Return the directory Gnus gets when HOME is the home directory."
  (let ((process-environment (cons (concat "HOME=" home) process-environment)))
    (makunbound 'gnus-home-directory)
    (eaalm-test-configure 'init-mail-gnus 'gnus)
    (expand-file-name gnus-home-directory)))

(ert-deftest eaalm-test-gnus-keeps-the-files-of-who-used-it-before ()
  "~/.newsrc.eld says what was read and subscribed to.
With Gnus looking elsewhere, years of it would seem to be gone.  Without
that file nothing of Gnus's needs to be in the home directory."
  (eaalm-test-with-directory home
    (should (equal (eaalm-test--gnus-home home)
                   (expand-file-name "gnus/" user-emacs-directory)))
    (write-region "" nil (expand-file-name ".newsrc.eld" home) nil 'silent)
    (should (equal (eaalm-test--gnus-home home) home))))

(ert-deftest eaalm-test-gnus-takes-the-account-of-the-personal-file ()
  "~/.personal.el loads before the module, which must not override it."
  (setq gnus-select-method '(nnimap "home"))
  (eaalm-test-configure 'init-mail-gnus 'gnus)
  (should (equal gnus-select-method '(nnimap "home"))))

(defvar eaalm-mail-store)

(ert-deftest eaalm-test-gnus-reads-the-store-and-files-sent-mail-there ()
  "With your mail on disk, Gnus reads the store, and a sent copy goes to
its Sent folder, where the other mail programs and the server see it.
An account of the personal file still wins."
  (let* ((eaalm-mail-store "~/Mail/")
         (variables '(gnus-select-method gnus-message-archive-method
                                         gnus-message-archive-group))
         ;; Another test may have loaded Gnus, which set them.
         (saved (mapcar (lambda (variable)
                          (and (boundp variable) (list (symbol-value variable))))
                        variables)))
    (unwind-protect
        (progn
          (mapc #'makunbound variables)
          (eaalm-test-configure 'init-mail-gnus 'gnus)
          (should (equal '(nnmaildir "" (directory "~/Mail/")) gnus-select-method))
          ;; The same server as the select method: Gcc is plain "Sent".
          (should (equal gnus-select-method
                         (symbol-value 'gnus-message-archive-method)))
          (should (equal "Sent" (symbol-value 'gnus-message-archive-group)))
          (mapc #'makunbound variables)
          (setq gnus-select-method '(nnimap "home"))
          (eaalm-test-configure 'init-mail-gnus 'gnus)
          (should (equal '(nnimap "home") gnus-select-method)))
      (cl-mapc (lambda (variable value)
                 (if value (set variable (car value)) (makunbound variable)))
               variables saved))))

(ert-deftest eaalm-test-gnus-blocks-remote-images-in-newsgroups ()
  "An image fetched from its sender says who read the message, and when.
Gnus itself blocks them in mail only."
  (eaalm-test-configure 'init-mail-gnus 'gnus-art)
  (require 'gnus-art)
  (let ((gnus-newsgroup-name "gmane.emacs.devel"))
    (should (string-match-p (or (gnus-blocked-images) "\\`\\'")
                            "https://example.org/pixel.png"))))

(defvar eaalm-mail-store)
(defvar gnus-summary-mode-map)

(ert-deftest eaalm-test-gnus-d-is-trash-as-in-the-other-mail-programs ()
  "With your mail on disk, d moves a message to Trash, as in Wanderlust
and notmuch, where the other programs and the server see it; in Trash it
deletes for good, as Wanderlust's does."
  (let ((eaalm-mail-store "/nonexistent"))
    (eaalm-test-configure 'init-mail-gnus 'gnus-sum)
    (require 'gnus-sum)
    (should (eq (keymap-lookup gnus-summary-mode-map "d") #'eaalm-gnus-delete))
    (let (done)
      (cl-letf (((symbol-function 'gnus-summary-move-article)
                 (lambda (_n group) (push (list 'move group) done)))
                ((symbol-function 'gnus-summary-delete-article)
                 (lambda (_n) (push 'delete done))))
        (let ((gnus-newsgroup-name "INBOX")) (eaalm-gnus-delete))
        (let ((gnus-newsgroup-name "Trash")) (eaalm-gnus-delete)))
      (should (equal (nreverse done) '((move "Trash") delete))))))

;;; eaalm-test-init-mail-gnus.el ends here
