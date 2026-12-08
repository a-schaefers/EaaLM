;;; eaalm-test-init-comms.el --- What goes to NickServ, which mail program  -*- lexical-binding: t; -*-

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

(require 'eaalm-setup)
(defvar eaalm-mail-program)
(defvar boot-enabled-modules)

(ert-deftest init-comms-who-decides-the-mail-program ()
  "The personal file first, then the saved answer; with neither,
Wanderlust, and the question is asked.  Each program turns on its
contrib module.  A personal file from before there was a question,
which turns on a module itself, has answered it."
  (pcase-dolist
      (`(,personal ,modules ,saved ,loaded ,asked)
       '((nil        ()               nil     (init-mail-wanderlust) t)
         (nil        ()               notmuch (init-mail-notmuch)    nil)
         (nil        ()               gnus    (init-mail-gnus)       nil)
         (wanderlust ()               gnus    (init-mail-wanderlust) nil)
         (gnus       ()               notmuch (init-mail-gnus)       nil)
         (nil        (init-mail-gnus) nil     (init-mail-gnus)       nil)
         (nil        ()               none    ()                     nil)
         (none       ()               nil     ()                     nil)))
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

(defun eaalm-test--installed (module)
  "Return the packages MODULE's forms install with Elpaca."
  (delq nil (mapcar (lambda (form)
                      (when (eq (car-safe form) 'use-package)
                        (let ((ensure (cadr (memq :ensure form))))
                          (cond ((eq ensure t) (cadr form))
                                ((and ensure (symbolp ensure)) ensure)
                                ((consp ensure) (car ensure))))))
                    (eaalm-test-read (eaalm-test-module-file module)))))

(ert-deftest init-comms-wanderlust-only-for-those-who-chose-it ()
  "Wanderlust, with the SEMI, FLIM and APEL it needs, is a download of its
own: notmuch's and Gnus's users do not get it.  No answer yet is
Wanderlust, as it always was."
  (pcase-dolist (`(,program ,installed) '((nil t) (wanderlust t)
                                         (notmuch nil) (gnus nil)))
    (ert-info ((format "%s" program))
      (eaalm-test-with-directory directory
        (let ((eaalm-setup-file (expand-file-name "setup.eld" directory))
              (eaalm-setup-questions nil)
              (emacs-startup-hook nil)
              (eaalm-mail-program program)
              (boot-enabled-modules nil))
          (eaalm-test-configure 'init-comms 'eaalm-setup)
          (should (eq installed
                      (and (memq 'wanderlust
                                 (mapcan #'eaalm-test--installed
                                         (cons 'init-comms boot-enabled-modules)))
                           t))))))))

(ert-deftest init-comms-none-installs-nothing-for-mail ()
  "A user who reads mail elsewhere answers None.  Then no mail module
comes on and no mail package is installed, so Emacs starts without a
mail program.  The question is not asked again."
  (eaalm-test-with-directory directory
    (let ((eaalm-setup-file (expand-file-name "setup.eld" directory))
          (eaalm-setup-questions nil)
          (emacs-startup-hook nil)
          (eaalm-mail-program nil)
          (boot-enabled-modules nil))
      (with-temp-file eaalm-setup-file
        (prin1 '((eaalm-mail-program . none)) (current-buffer)))
      (eaalm-test-configure 'init-comms 'eaalm-setup)
      (should (eq 'none eaalm-mail-program))
      (should-not boot-enabled-modules)
      (should-not (mapcan #'eaalm-test--installed
                          (cons 'init-comms boot-enabled-modules)))
      (should-not (eaalm-setup--unanswered)))))

(defvar mail-header-separator)

(ert-deftest init-comms-what-is-asked-before-a-mail-goes-out ()
  "A mail with no subject, or that says it has an attachment and has
none, is asked about; a quote or a signature that says \"attached\" is
not, and neither is a mail whose attachment is there, in either way
of writing one (MML, which notmuch and Gnus write, or SEMI's)."
  (eaalm-test-define 'init-comms 'message)
  (let ((mail-header-separator "--text follows this line--"))
    (pcase-dolist (`(,subject ,body ,asked)
                   '(("Hi" "See you." nil)
                     ("" "See you." t)
                     (nil "See you." t)
                     ("Hi" "The report is attached." t)
                     ("Hi" "Attachments: two." t)
                     ("Hi" "> I attached it.\nThanks." nil)
                     ("Hi" "See you.\n-- \nAttach nothing." nil)
                     ("Hi" "Attached.\n<#part type=\"application/pdf\" \
filename=\"r.pdf\" disposition=attachment>\n<#/part>" nil)
                     ("Hi" "Attached.\n--[[application/pdf\nContent-Disposition: \
attachment; filename=\"r.pdf\"][base64]]" nil)
                     ("Hi" "--[[text/plain; charset=UTF-8][7bit]]\nAttached." t)))
      (with-temp-buffer
        (insert "To: a@example.org\n"
                (if subject (format "Subject: %s\n" subject) "")
                mail-header-separator "\n" body "\n")
        (let (questions)
          (cl-letf (((symbol-function 'y-or-n-p)
                     (lambda (prompt) (push prompt questions) t)))
            (eaalm-mail-check-before-send))
          (should (eq asked (and questions t))))))))

(ert-deftest init-comms-a-mac-gets-its-own-mail-notice ()
  "A Mac has no D-Bus: the notice goes through osascript there, and
through D-Bus elsewhere, never silently nowhere."
  (eaalm-test-define 'init-comms 'mail-fetch)
  (pcase-dolist (`(,system ,via) '((darwin osascript) (gnu/linux dbus)))
    (let ((system-type system) used)
      (cl-letf (((symbol-function 'call-process)
                 (lambda (program &rest args)
                   (push (list program (car (last args))) used) 0))
                ((symbol-function 'require) (lambda (&rest _) t))
                ((symbol-function 'notifications-notify)
                 (lambda (&rest args) (push (list 'dbus (plist-get args :body)) used))))
        (eaalm-mail-notify "3 unread"))
      (should (equal (car (car used)) (if (eq via 'osascript) "osascript" 'dbus)))
      (should (string-search "3 unread" (format "%s" (cadr (car used))))))))

;;; eaalm-test-init-comms.el ends here
