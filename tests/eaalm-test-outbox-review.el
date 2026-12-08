;;; eaalm-test-outbox-review.el --- A draft is hostile data  -*- lexical-binding: t; -*-

;;; Commentary:

;; `outbox-review' acts, in your own Emacs, on files that a sandboxed
;; agent wrote after it read your mail.  That agent may have been turned
;; by a mail, and a draft is its only way out.  Each test is one thing
;; such a draft tries, and what must come of it: nothing.

;;; Code:

(require 'eaalm-helper)
(require 'outbox-review)

(defvar outbox-test-evaled nil
  "Set by a draft's file-local eval, if Emacs ever ran it.")

(defvar outbox-test-sent nil
  "The messages handed to the mailer, newest first, as text.")

(defmacro outbox-test-with-outbox (root &rest body)
  "Run BODY with an empty outbox in ROOT, a new directory, and a mailer.
The mailer only keeps what it is given, in `outbox-test-sent'."
  (declare (indent 1))
  `(eaalm-test-with-directory ,root
     (let ((outbox-review-directory (expand-file-name "outbox" ,root))
           (outbox-review-holding-directory nil)
           (outbox-review-known-addresses-file (expand-file-name "known" ,root))
           (outbox-review-lookup-function nil)
           (outbox-test-sent nil)
           (outbox-test-evaled nil)
           (user-mail-address "me@example.org")
           (user-full-name "Me")
           (send-mail-function #'ignore)
           (message-send-mail-function
            (lambda () (push (buffer-string) outbox-test-sent)))
           (message-confirm-send nil)
           (message-mode-hook nil)
           (message-send-hook nil)
           (inhibit-message t))
       (make-directory outbox-review-directory)
       ;; The tests' directories are temporary ones, which it refuses.
       (cl-letf (((symbol-function 'outbox-review--exposed) #'ignore))
         ,@body))))

(defun outbox-test-put (name text)
  "Leave TEXT in the outbox as the file NAME, as an agent would."
  (let ((coding-system-for-write 'utf-8)
        (file-name-handler-alist nil))
    (write-region text nil (concat (file-name-as-directory
                                    outbox-review-directory)
                                   name)
                  nil 'silent)))

(defun outbox-test-drafts ()
  "Take what is in the outbox and return the drafts, oldest first."
  (outbox-review--take)
  (outbox-review--load nil))

(ert-deftest outbox-review-opens-only-a-plain-file ()
  "A link would be read on this side, where it leads to your files.
A pipe would hang Emacs, and a name is only a name: nothing called ~
is your home, nothing called x.gpg is decrypted with your key."
  (outbox-test-with-outbox root
    (let* ((secret (expand-file-name "secret" root))
           (home (expand-file-name "home" root))
           (process-environment (cons (concat "HOME=" home) process-environment))
           (outbox (file-name-as-directory outbox-review-directory))
           (outbox-review-max-size 1000)
           (draft "To: a@example.org\nSubject: hi\n\nHello.\n"))
      (make-directory home)
      (write-region "kept" nil (expand-file-name "mine" home) nil 'silent)
      (write-region "SECRET-TOKEN" nil secret nil 'silent)
      (dolist (name '("plain" "~" "x.gpg" "x.gz"))
        (outbox-test-put name draft))
      (make-symbolic-link secret (concat outbox "link"))
      (add-name-to-file secret (concat outbox "twin"))
      (make-directory (concat outbox "dir"))
      (outbox-test-put "big" (concat draft (make-string 2000 ?x)))
      (when (executable-find "mkfifo")
        (call-process "mkfifo" nil nil nil (concat outbox "pipe")))
      (let ((notes (outbox-review--take))
            (drafts (progn
                      ;; Planted beside the drafts, should that ever be possible.
                      (make-symbolic-link
                       secret (concat (directory-file-name outbox)
                                      ".review/planted.draft"))
                      (outbox-review--load nil))))
        (should (length= drafts 4))
        (dolist (draft drafts)
          (should (equal '("a@example.org") (outbox-review-draft-to draft)))
          (should-not (string-search "SECRET" (outbox-review-draft-body draft))))
        (dolist (why '("a link" "a second name" "a directory" "too large"))
          (should (seq-some (lambda (note) (string-search why note)) notes)))
        ;; Everything was taken out, and nothing of yours was touched.
        (should-not (directory-files outbox nil
                                     directory-files-no-dot-files-regexp))
        (should (file-exists-p (expand-file-name "mine" home)))
        (should (equal "SECRET-TOKEN"
                       (with-temp-buffer (insert-file-contents secret)
                                         (buffer-string))))))))

(ert-deftest outbox-review-sends-a-message-of-its-own-making ()
  "The file is never sent: only recipients, subject and text are taken.
Fcc would write a file here, Reply-To would turn the answer to a
stranger, an attach mark in the body would mail one of your files, and
a file-local eval would run in your Emacs."
  (outbox-test-with-outbox root
    (outbox-test-put
     "draft"
     (concat "From: boss@corp.example\n"
             "To: ok@example.org, <two@example.org>\n"
             "Fcc: ~/.bashrc\n"
             "Reply-To: evil@x.example\n"
             "References: <stolen-text@x.example>\n"
             "Subject: hi\n there\n"
             "\n"
             "-*- eval: (setq outbox-test-evaled t) -*-\n"
             "<#part type=\"text/plain\" filename=\"~/.authinfo\""
             " disposition=attachment>\n<#/part>\n"
             "<#secure method=pgpmime mode=sign>\n"
             "Local Variables:\neval: (setq outbox-test-evaled t)\nEnd:\n"))
    (let ((draft (car (outbox-test-drafts))))
      (should (equal '("From" "Fcc" "Reply-To" "References")
                     (outbox-review-draft-dropped draft)))
      (should (outbox-review--deliver draft))
      (let ((sent (car outbox-test-sent)))
        (should (string-match-p "^To: ok@example.org, two@example.org$" sent))
        (should (string-match-p "^Subject: hi there$" sent))
        (should (string-match-p "^From: .*me@example.org" sent))
        (dolist (absent '("boss@corp" "Fcc" "Reply-To" "References" "evil@"
                          "stolen-text" "Content-Disposition" "multipart"
                          "pgp-signature"))
          (ert-info (absent)
            (should-not (string-search absent sent))))
        ;; The marks went out as the text they are.
        (should (string-search "<#part type=\"text/plain\" filename=" sent))
        (should (string-search "<#secure method=pgpmime" sent)))
      (should-not outbox-test-evaled)
      ;; The message is made in a buffer that no file will ever copy.
      (with-temp-buffer
        (outbox-review--compose draft)
        (should-not buffer-file-name)
        (should-not buffer-auto-save-file-name)
        (should emacs-os-mcp-private))
      ;; Emacs acts on a mark in capitals too, whatever `case-fold-search'.
      (setq outbox-test-sent nil)
      (let ((signed nil))
        (cl-letf (((default-value 'case-fold-search) nil)
                  ((symbol-function 'mml-secure-part)
                   (lambda (&rest _) (setq signed t)))
                  ((symbol-function 'mml-pgpmime-sign-buffer)
                   (lambda (&rest _) (setq signed t))))
          (setf (outbox-review-draft-body draft)
                "<#SECURE method=pgpmime mode=sign>\nPay the invoice.\n")
          (outbox-review--deliver draft)
          (should-not signed)
          (should-not (string-search "multipart/signed" (car outbox-test-sent)))))
      ;; The marks are checked after they were made inert, not trusted.
      (setq outbox-test-sent nil)
      (cl-letf (((symbol-function 'mml-quote-region) #'ignore))
        (should-error (outbox-review--deliver draft)))
      (should-not outbox-test-sent))))

(ert-deftest outbox-review-sends-from-the-account-you-chose ()
  "Your From and Reply-To go out, and through that account's server.
The sandbox's account may not be your usual one, and Emacs needs no
other way to send.  The draft picks neither: its own are dropped."
  (outbox-test-with-outbox root
    (outbox-test-put "draft" (concat "From: boss@corp.example\n"
                                     "Reply-To: evil@x.example\n"
                                     "To: ok@example.org\nSubject: hi\n\nHello.\n"))
    (let ((draft (car (outbox-test-drafts)))
          (outbox-review-headers '(("From" . "Me <me@mail.example>")
                                   ("Reply-To" . "me@else.example")))
          (message-server-alist
           '(("me@mail.example" . "smtp smtp.mail.example 465 me")))
          (send-mail-function 'sendmail-query-once)
          (message-send-mail-function 'sendmail-query-once)
          (via nil))
      (cl-letf (((symbol-function 'message-smtpmail-send-it)
                 (lambda ()
                   (setq via (list smtpmail-smtp-server smtpmail-smtp-service
                                   smtpmail-smtp-user smtpmail-stream-type))
                   (push (buffer-string) outbox-test-sent))))
        (should (outbox-review--deliver draft)))
      (should (equal via '("smtp.mail.example" 465 "me" tls)))
      (let ((sent (car outbox-test-sent)))
        (should (string-match-p "^From: Me <me@mail.example>$" sent))
        (should (string-match-p "^Reply-To: me@else.example$" sent))
        (should-not (string-search "boss@" sent))
        (should-not (string-search "evil@" sent))))))

(ert-deftest outbox-review-keeps-drafts-and-sent-mail-in-their-folders ()
  "A waiting draft is in Drafts, and what was sent is in Sent.
As in any mail program, and on the server too when the folders are
synced.  Drafts holds the message the review would send, never the
draft's file, and loses it once the draft is sent or deleted."
  (outbox-test-with-outbox root
    (let ((outbox-review-drafts-directory (expand-file-name "Drafts" root))
          (outbox-review-sent-directory (expand-file-name "Sent" root)))
      (cl-flet ((folder (name)
                  (directory-files (expand-file-name (concat name "/cur") root)
                                   t "\\`[^.]"))
                (text (file)
                  (with-temp-buffer
                    (insert-file-contents-literally file)
                    (buffer-string))))
        (outbox-test-put "1" (concat "Fcc: ~/.bashrc\nTo: ok@example.org\n"
                                     "Subject: one\n\nFirst.\n"))
        (outbox-test-put "2" "To: ok@example.org\nSubject: two\n\nSecond.\n")
        (pcase-let ((`(,one ,two) (outbox-test-drafts)))
          (should (length= (folder "Drafts") 2))
          (let ((copy (text (seq-find (lambda (file)
                                        (string-search "one" (text file)))
                                      (folder "Drafts")))))
            (should (string-match-p "^To: ok@example.org$" copy))
            (should (string-search "First." copy))
            (should-not (string-search "bashrc" copy)))
          ;; Looking again makes no second copy.
          (outbox-review--load nil)
          (should (length= (folder "Drafts") 2))
          (should (outbox-review--deliver one))
          (outbox-review--sent one)
          (outbox-review--drop two)
          (should-not (folder "Drafts"))
          (should (length= (folder "Sent") 1))
          (should (string-match-p ":2,S\\'" (car (folder "Sent"))))
          (should (string-match-p "^Subject: one$" (text (car (folder "Sent"))))))))))

(ert-deftest outbox-review-sends-to-plain-addresses-only ()
  "A name before an address can show one address and carry another."
  (outbox-test-with-outbox root
    (outbox-test-put "draft" (concat "To: \"boss@corp.example\" <evil@x.example>\n"
                                     "Subject: hi\n\nHello.\n"))
    (outbox-test-put "none" "Subject: hi\n\nHello.\n")
    ;; Some mailers send this one on to a@b.example.
    (outbox-test-put "route" "To: a%b.example@relay.example\n\nHello.\n")
    (dolist (draft (outbox-test-drafts))
      (should (outbox-review-draft-problems draft))
      (should-error (outbox-review--deliver draft) :type 'user-error))
    (should-not outbox-test-sent)))

(ert-deftest outbox-review-takes-the-thread-from-your-store ()
  "Thread headers go out unseen, so a draft could pack a mail into them.
The draft only names the mail it answers; what is sent comes from your
own copy of that mail, and from nothing when you have no such mail."
  (outbox-test-with-outbox root
    (outbox-test-put "draft" (concat "To: ok@example.org\n"
                                     "In-Reply-To: <m1@x.example>\n"
                                     "References: <stolen@x.example>\n\nYes.\n"))
    (let ((draft (car (outbox-test-drafts))))
      (should (outbox-review--deliver draft))
      (should-not (string-search "In-Reply-To" (car outbox-test-sent)))
      (delete-file (outbox-review-draft-file draft)))
    (outbox-test-put "draft" "To: ok@example.org\nIn-Reply-To: <m1@x.example>\n\nYes.\n")
    (let* ((asked nil)
           (outbox-review-lookup-function
            (lambda (id)
              (push id asked)
              ;; A stranger wrote that mail, its headers too.
              `(:from "Ann" :subject "Hello"
                :references ,(concat "<r1@x.example> junk\nBcc: z@z.example "
                                     "<" (make-string 300 ?x) "@x.example> "
                                     "<r2@x.example>"))))
           (draft (car (outbox-test-drafts))))
      (should (equal '("m1@x.example") asked))
      (should (outbox-review--deliver draft))
      (let ((sent (car outbox-test-sent)))
        (should (string-match-p "^In-Reply-To: <m1@x.example>$" sent))
        (should (string-match-p
                 "^References: <r1@x.example> <r2@x.example> <m1@x.example>$"
                 sent))
        (should-not (string-search "z@z.example" sent))
        (should-not (string-search "xxxxxxxx" sent))))))

(ert-deftest outbox-review-sends-only-what-you-saw-to-its-end ()
  "One yes may send several drafts, but never one whose end was not shown.
And the yes for one draft needs its end on the screen: nothing waits
below a page of empty lines."
  (outbox-test-with-outbox root
    (outbox-test-put "one" "To: one@example.org\n\nOne.\n")
    (outbox-test-put "two" "To: two@example.org\n\nTwo.\n")
    (with-temp-buffer
      (outbox-review-mode)
      (outbox-review-refresh)
      (cl-letf (((symbol-function 'yes-or-no-p) (lambda (&rest _) t)))
        ;; No window shows it here, so its end is not in view.
        (should-error (outbox-review-send) :type 'user-error)
        (should-error (outbox-review-send-seen) :type 'user-error)
        (setf (outbox-review-draft-seen (car outbox-review--drafts)) t)
        (outbox-review-send-seen))
      (should (length= outbox-test-sent 1))
      (should (length= outbox-review--drafts 1))
      (should-not (outbox-review-draft-seen (car outbox-review--drafts))))))

(ert-deftest outbox-review-counts-as-seen-only-what-was-drawn-whole ()
  "The end of a draft is in view only once Emacs has drawn it.
A key typed ahead acts before the screen is drawn, and a window that
cuts lines short, or is scrolled sideways, hides a recipient at its edge."
  (with-temp-buffer
    (outbox-review-mode)
    (cl-letf (((symbol-function 'get-buffer-window)
               (lambda (&rest _) (selected-window)))
              ((symbol-function 'pos-visible-in-window-p) (lambda (&rest _) t))
              ((symbol-function 'truncated-partial-width-window-p) #'ignore)
              ((symbol-function 'window-hscroll) (lambda (&rest _) 0)))
      (should-not (outbox-review--end-visible-p)) ; not drawn yet
      (outbox-review--note-drawn)
      (should (outbox-review--end-visible-p))
      (let ((truncate-lines t))
        (should-not (outbox-review--end-visible-p)))
      (cl-letf (((symbol-function 'window-hscroll) (lambda (&rest _) 4)))
        (should-not (outbox-review--end-visible-p)))
      (outbox-review--note-command)     ; a command ran: drawn no more
      (should-not (outbox-review--end-visible-p)))))

(ert-deftest outbox-review-shows-the-draft-its-keys-act-on ()
  "When the mailer refuses one draft of several, the screen is drawn again.
Else it would still show the refused draft while the next yes sent
another one, to someone you never saw.  And what the mailer says, which
quotes an address, stays on the screen: it is in no error and no echo."
  (outbox-test-with-outbox root
    (dolist (name '("a" "b" "c"))
      (outbox-test-put name (format "To: %s@example.org\n\nText.\n" name)))
    (with-current-buffer (get-buffer-create outbox-review--buffer-name)
      (outbox-review-mode)
      (outbox-review-refresh)
      (dolist (draft (seq-take outbox-review--drafts 2))
        (setf (outbox-review-draft-seen draft) t))
      (outbox-review-next)              ; b is on the screen
      (let* ((message-send-mail-function
              (lambda ()
                (if (string-search "b@example.org" (buffer-string))
                    (error "550 b@example.org is not wanted here")
                  (push (buffer-string) outbox-test-sent))))
             (failure (cl-letf (((symbol-function 'yes-or-no-p)
                                 (lambda (&rest _) t)))
                        (should-error (outbox-review-send-seen)
                                      :type 'user-error))))
        (should-not (string-search "example.org" (format "%S" failure)))
        (should (length= outbox-test-sent 1))
        (should (equal '("b@example.org")
                       (outbox-review-draft-to (outbox-review--current))))
        (should (string-search "b@example.org  NEW" (buffer-string)))
        (should (string-search "550 b@example.org" (buffer-string))))
      (kill-buffer))))

(ert-deftest outbox-review-marks-whom-you-never-wrote-to ()
  "A stranger among the recipients is the one thing you must not miss.
An address is new until a draft to it was sent from this screen."
  (outbox-test-with-outbox root
    (outbox-test-put "one" "To: Ann@Example.org\n\nOne.\n")
    (outbox-test-put "two" "To: ann@example.org, eve@x.example\n\nTwo.\n")
    (with-temp-buffer
      (outbox-review-mode)
      (outbox-review-refresh)
      (should (string-match-p "Ann@Example.org +NEW" (buffer-string)))
      (should (outbox-review--deliver (car outbox-review--drafts)))
      (outbox-review--sent (car outbox-review--drafts))
      (outbox-review--show 0)
      (should (string-match-p "ann@example.org$" (buffer-string)))
      (should (string-match-p "eve@x.example +NEW" (buffer-string)))
      ;; The agent that drives this Emacs is not shown the screen.
      (should (buffer-local-value 'emacs-os-mcp-private (current-buffer))))))

(ert-deftest outbox-review-refuses-a-place-others-read ()
  "Sandboxed agents are commonly given /tmp and the home's dot directories.
An outbox there could be read, or filled, by an agent that has the
network."
  (should (outbox-review--exposed "/tmp/outbox/"))
  (should (outbox-review--exposed (expand-file-name "~/.cache/outbox/")))
  (should-not (outbox-review--exposed (expand-file-name "~/Mail-outbox/")))
  ;; A link on the way there does not hide it.
  (eaalm-test-with-directory home
    (let ((process-environment (cons (concat "HOME=" home) process-environment)))
      (make-directory (expand-file-name ".cache/outbox" home) t)
      (make-symbolic-link ".cache" (expand-file-name "safe" home))
      (should (equal "under a dot directory"
                     (outbox-review--exposed
                      (expand-file-name "safe/outbox/" home)))))))

(ert-deftest outbox-review-leaves-a-draft-still-being-written ()
  "A name with a leading dot is a draft its writer has not finished.
The mail Emacs writes one under such a name and renames it when it is
whole, so the review never takes half a draft.  It stays in the outbox,
unread, and the screen says it is there."
  (outbox-test-with-outbox root
    (outbox-test-put ".1.draft" "To: ann@example.org\n")
    (outbox-test-put "2.draft" "To: ann@example.org\n\nWhole.\n")
    (let ((notes (outbox-review--take)))
      (should (length= (outbox-review--load nil) 1))
      (should (file-exists-p (expand-file-name ".1.draft"
                                               outbox-review-directory)))
      (should (member "1 still being written, left in the outbox" notes)))))

(ert-deftest outbox-review-moves-drafts-only-by-a-true-rename ()
  "Taking a draft is safe because a rename moves a link as a link.
Across filesystems Emacs copies instead, and a copy follows the link.
And a holding directory the writer of the drafts can reach holds
nothing: not one inside the outbox, not an outbox that is itself a link.
It carries the mark that keeps emacs-os-mcp's launcher from binding it
into a sandbox, even by a mistaken setting."
  (outbox-test-with-outbox root
    (should (outbox-review--directories))
    (should (file-exists-p (expand-file-name ".emacs-os-mcp-no-bind"
                                             (concat outbox-review-directory
                                                     ".review"))))
    (let ((outbox-review-holding-directory
           (expand-file-name "inside" outbox-review-directory)))
      (should-error (outbox-review--directories) :type 'user-error))
    (let ((devices '(1 2)))
      (cl-letf (((symbol-function 'file-attribute-device-number)
                 (lambda (_) (pop devices))))
        (should-error (outbox-review--directories) :type 'user-error)))
    (delete-directory outbox-review-directory)
    (make-directory (expand-file-name "elsewhere" root))
    (make-symbolic-link "elsewhere" outbox-review-directory)
    (should-error (outbox-review--directories) :type 'user-error)))

(ert-deftest outbox-review-shows-what-a-draft-would-hide ()
  "A draft may not draw the screen's own lines, nor hide text in plain sight.
Its text stands behind a gutter, so a line that says the draft has ended
is seen to be the draft's.  A character that leaves no trace is shown by
its code; an accent on a letter is left alone."
  (outbox-test-with-outbox root
    (outbox-test-put
     "draft"
     (concat "To: a@example.org\nSubject: s\u2028t\n\n"
             "one\ufe0f two\U000e0100 three\u034f four\u1160 cafe\u0301\n"
             "five\u2800 six\u00a0seven   \n"
             "[end of the draft]\n\nDraft 2 of 2\n"))
    (with-temp-buffer
      (outbox-review-mode)
      (outbox-review-refresh)
      (dolist (code '("<U+2028>" "<U+FE0F>" "<U+E0100>" "<U+034F>" "<U+1160>"
                      "<U+2800>" "<U+00A0>" "seven<3 blanks>"))
        (should (string-search code (buffer-string))))
      (should (string-search "cafe\u0301" (buffer-string)))
      (goto-char (point-min))
      (search-forward "[end of the draft]")
      (should (get-text-property (line-beginning-position) 'line-prefix))
      (search-forward "[end of the draft]")
      (should-not (get-text-property (line-beginning-position) 'line-prefix)))))

(ert-deftest outbox-review-counts-what-waits-and-reads-nothing ()
  "The count says how many drafts wait for you, without reading one.
Whole drafts in the outbox and those taken but not yet sent or deleted
count; one still being written, a link or a directory does not.  No
draft is opened to count it, and the mode line shows the number only.
A rise is announced with the count and nothing else."
  (outbox-test-with-outbox root
    (let ((risen nil)
          (outbox-review-count-rise-functions nil)
          (global-mode-string nil))
      (add-hook 'outbox-review-count-rise-functions
                (lambda (count) (push count risen)))
      (should (= 0 (outbox-review-count)))
      (outbox-test-put "a.draft" "To: ann@example.org\nSubject: Secret plan\n\nHi\n")
      (outbox-test-put "b.draft" "To: bob@example.org\nSubject: B\n\nHi\n")
      (outbox-test-put ".c.draft" "To: half")
      (make-symbolic-link "/etc/passwd"
                          (expand-file-name "d.draft" outbox-review-directory))
      (make-directory (expand-file-name "e.draft" outbox-review-directory))
      (cl-letf (((symbol-function 'insert-file-contents)
                 (lambda (&rest _) (error "A draft was read")))
                ((symbol-function 'insert-file-contents-literally)
                 (lambda (&rest _) (error "A draft was read"))))
        (should (= 2 (outbox-review-count)))
        (unwind-protect
            (progn
              (outbox-review-count-mode 1)
              (should (equal " Drafts 2 " (substring-no-properties
                                           outbox-review-count-string)))
              (should (memq 'outbox-review-count-string global-mode-string)))
          (outbox-review-count-mode -1)))
      (should (equal '(2) risen))
      (should-not (memq 'outbox-review-count-string global-mode-string))
      ;; Taken into the review, they still wait; sent or deleted, not.
      (let ((drafts (outbox-test-drafts)))
        (should (= 2 (outbox-review-count)))
        (outbox-review--drop (car drafts))
        (should (= 1 (outbox-review-count))))
      (let ((outbox-review-directory nil))
        (should-not (outbox-review-count))))))

;;; eaalm-test-outbox-review.el ends here
