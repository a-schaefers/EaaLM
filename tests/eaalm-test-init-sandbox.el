;;; eaalm-test-init-sandbox.el --- What is in a sandboxed Emacs  -*- lexical-binding: t; -*-

;;; Commentary:

;; A profile is an Emacs in a sandbox, for an agent that must not have
;; the user's account.  Its init is public code in profiles/NAME/, and
;; the launcher binds it in read-only.

;;; Code:

(require 'eaalm-helper)

(defvar emacs-os-mcp-profiles)

(defvar eaalm-mail-store)
(defvar outbox-review-directory)
(defvar eaalm-sandbox-graphical-profiles)

(ert-deftest init-sandbox-your-profiles-win ()
  "The module sets up what needs nothing personal, and no more.
browse needs nothing.  mail needs two directories, and is there once the
personal file names both.  A profile of the personal file stays as it
is, also one called browse."
  (let ((emacs-os-mcp-profiles '(("work" :network none)))
        (eaalm-mail-store nil)
        (outbox-review-directory nil))
    (eaalm-test-configure 'init-sandbox 'emacs-os-mcp-profile)
    (should (equal '("work" "browse") (mapcar #'car emacs-os-mcp-profiles)))
    (should (eq 'open (plist-get (cdr (assoc "browse" emacs-os-mcp-profiles))
                                 :network))))
  (let ((emacs-os-mcp-profiles '(("browse" :init-directory "~/mine/")))
        (eaalm-mail-store "~/Mail-sandbox/")
        (outbox-review-directory "~/Mail-outbox/"))
    (eaalm-test-configure 'init-sandbox 'emacs-os-mcp-profile)
    (should (equal '("browse" :init-directory "~/mine/")
                   (assoc "browse" emacs-os-mcp-profiles)))
    (let ((mail (cdr (assoc "mail" emacs-os-mcp-profiles))))
      ;; What holds your mail has no network, and may write the outbox only.
      (should (eq 'none (plist-get mail :network)))
      (should (equal '(("~/Mail-sandbox/" . "~/Mail/")) (plist-get mail :read-only)))
      (should (equal '(("~/Mail-outbox/" . "~/outbox/")) (plist-get mail :writable))))))

(ert-deftest init-sandbox-a-window-only-where-you-ask-for-one ()
  "A profile is a terminal unless the personal file names it graphical.
The graphical window is an X server of its own, so asking for it is the
user's choice, profile by profile."
  (let ((emacs-os-mcp-profiles nil)
        (eaalm-mail-store "~/Mail-sandbox/")
        (outbox-review-directory "~/Mail-outbox/")
        (eaalm-sandbox-graphical-profiles '("browse")))
    (eaalm-test-configure 'init-sandbox 'emacs-os-mcp-profile)
    (should (eq 'graphical (plist-get (cdr (assoc "browse" emacs-os-mcp-profiles))
                                      :frame)))
    (should-not (plist-member (cdr (assoc "mail" emacs-os-mcp-profiles)) :frame))))

(defun eaalm-test--profile-after-init (profile home &optional form)
  "Load PROFILE's init in an Emacs whose home is HOME; return what it left.
The value is a plist: `:instructions', `:server', `:directory' (its
`user-emacs-directory') and `:loaded', the files it loaded.  FORM, if
given, is evaluated in that Emacs after the init."
  (let ((directory (expand-file-name (concat "profiles/" profile "/")
                                     eaalm-test-root))
        (process-environment (cons (concat "HOME=" home) process-environment)))
    (with-temp-buffer
      (call-process
       (expand-file-name invocation-name invocation-directory) nil '(t nil) nil
       "-Q" "--batch" (concat "--init-directory=" directory)
       "-l" (expand-file-name "early-init.el" directory)
       "-l" (expand-file-name "init.el" directory)
       "--eval"
       (prin1-to-string
        `(progn
           ,form
           (prin1 (list :instructions (bound-and-true-p
                                       emacs-os-mcp-profile-instructions)
                        :server (or (featurep 'server)
                                    (bound-and-true-p server-process))
                        :directory user-emacs-directory
                        :loaded (delq nil (mapcar #'car load-history)))))))
      (goto-char (point-min))
      (read (current-buffer)))))

(ert-deftest init-sandbox-a-profile-brings-nothing-of-yours ()
  "The launcher starts the server, after the init, so an init starts none.
It loads no file of the user's: the sandbox has none, and an init that
asked for one would break there.  It tells the agent where it is.  And
it writes nowhere in its own directory, which is bound in read-only."
  (dolist (profile (directory-files (expand-file-name "profiles" eaalm-test-root)
                                    nil "\\`[^.]"))
    (ert-info (profile)
      (eaalm-test-with-directory home
        ;; If the init went looking, it would find these.
        (write-region "(error \"loaded\")" nil
                      (expand-file-name ".personal.el" home) nil 'silent)
        (let* ((left (eaalm-test--profile-after-init profile home))
               (directory (expand-file-name (concat "profiles/" profile "/")
                                            eaalm-test-root)))
          (should (stringp (plist-get left :instructions)))
          (should (string-search "sandbox" (plist-get left :instructions)))
          (should-not (plist-get left :server))
          (should-not (file-in-directory-p (plist-get left :directory)
                                           directory))
          ;; Its own files, and Emacs's and the system's: none from the
          ;; home, and none of EaaLM's own.
          (dolist (file (plist-get left :loaded))
            (ert-info (file)
              (should-not (file-in-directory-p file home))
              (should (or (file-in-directory-p file directory)
                          (not (file-in-directory-p file eaalm-test-root)))))))))))

(ert-deftest init-sandbox-a-draft-is-what-the-review-takes ()
  "The mail profile's send key writes a draft, and the review reads it.
The two are written apart and meet at a file: recipients as plain
addresses, whatever names the mail program put before them, the subject,
the one mail it answers, an empty line and the text.  It is written
whole beside the outbox's drafts and renamed there: in the sandbox, /tmp
is another filesystem, and a rename from there is a copy that the review
could take half done."
  (require 'outbox-review)
  (eaalm-test-with-directory home
    (make-directory (expand-file-name "outbox" home))
    (eaalm-test--profile-after-init
     "mail" home
     '(with-temp-buffer
        (setq temporary-file-directory "/nonexistent-tmp/")
        (message-mode)
        (insert "To: Ann Example <ann@example.org>, \"Doe, John\" <john@example.org>\n"
                "Subject: Re: Lunch\n"
                "In-Reply-To: <m1@example.org>\n"
                "Fcc: ~/sent\n"
                mail-header-separator "\n"
                "Yes, Thursday.\n")
        (eaalm-profile-mail-draft)))
    (let* ((files (directory-files (expand-file-name "outbox" home) t "\\.draft\\'"))
           (draft (outbox-review--parse
                   (with-temp-buffer
                     (set-buffer-multibyte nil)
                     (insert-file-contents-literally (car files))
                     (buffer-string))
                   (car files))))
      (should (length= files 1))
      (should (equal '("ann@example.org" "john@example.org")
                     (outbox-review-draft-to draft)))
      (should (equal "Re: Lunch" (outbox-review-draft-subject draft)))
      (should (equal "m1@example.org" (outbox-review-draft-answers draft)))
      (should (equal "Yes, Thursday.\n" (outbox-review-draft-body draft)))
      (should-not (outbox-review-draft-dropped draft))
      (should-not (outbox-review-draft-problems draft)))))

(ert-deftest init-sandbox-the-agents-draft-tool-writes-the-same-draft ()
  "The mail profile's `mail_draft' tool writes what its send key writes.
An agent that drafts in one call must leave the review the same file,
names stripped from the recipients, the mail it answers taken whichever
way the agent spells its id (bare, id:, or in angle brackets)."
  (require 'outbox-review)
  (dolist (answers '("m1@example.org" "id:m1@example.org" "<m1@example.org>"))
    (ert-info (answers)
      (eaalm-test-with-directory home
        (make-directory (expand-file-name "outbox" home))
        (eaalm-test--profile-after-init
         "mail" home
         `(eaalm-profile-mail-draft-tool
           "Ann Example <ann@example.org>, \"Doe, John\" <john@example.org>"
           "Re: Lunch" "Yes, Thursday.\n" nil ,answers))
        (let* ((files (directory-files (expand-file-name "outbox" home) t
                                       "\\.draft\\'"))
               (draft (outbox-review--parse
                       (with-temp-buffer
                         (set-buffer-multibyte nil)
                         (insert-file-contents-literally (car files))
                         (buffer-string))
                       (car files))))
          (should (length= files 1))
          (should (equal '("ann@example.org" "john@example.org")
                         (outbox-review-draft-to draft)))
          (should (equal "Re: Lunch" (outbox-review-draft-subject draft)))
          (should (equal "m1@example.org" (outbox-review-draft-answers draft)))
          (should (equal "Yes, Thursday.\n" (outbox-review-draft-body draft)))
          (should-not (outbox-review-draft-problems draft)))))))

(ert-deftest init-sandbox-a-mail-is-read-from-its-start ()
  "`mail_read' gives the start of a mail, more on request, never all.
A small model holds few whole mails, and the start is enough to sort
one; the note at the cut says how much is left and how to ask for it."
  (eaalm-test-with-directory home
    (let ((read (eaalm-test--profile-after-init
                 "mail" home
                 '(prin1 (mapcar (lambda (max)
                                   (length (eaalm-profile-mail--clip
                                            (make-string 30000 ?x) max)))
                                 '(nil 0 100 25000))))))
      (pcase-let ((`(,default ,zero ,asked ,most) read))
        (should (< 4000 default 4200))
        (should (= zero default))
        (should (< 100 asked 300))
        (should (< 20000 most 20200))))
    (should (equal "short"
                   (eaalm-test--profile-after-init
                    "mail" home
                    '(prin1 (eaalm-profile-mail--clip "short" nil)))))))

;;; eaalm-test-init-sandbox.el ends here
