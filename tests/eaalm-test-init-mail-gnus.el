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

(ert-deftest eaalm-test-gnus-blocks-remote-images-in-newsgroups ()
  "An image fetched from its sender says who read the message, and when.
Gnus itself blocks them in mail only."
  (eaalm-test-configure 'init-mail-gnus 'gnus-art)
  (require 'gnus-art)
  (let ((gnus-newsgroup-name "gmane.emacs.devel"))
    (should (string-match-p (or (gnus-blocked-images) "\\`\\'")
                            "https://example.org/pixel.png"))))

;;; eaalm-test-init-mail-gnus.el ends here
