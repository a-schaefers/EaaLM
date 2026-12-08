;;; outbox-review.el --- Review and send drafts left in a directory  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: mail, tools
;; URL: https://github.com/a-schaefers/EaaLM

;; This file is not part of GNU Emacs.

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;; `M-x outbox-review' shows the mail drafts that something else left in
;; a directory, the outbox, one at a time, and sends one when you say
;; yes.  It is made for drafts written by an agent in a sandbox: the
;; agent has read your mail and has no network, so a draft is its only
;; way out, and this screen is where you look at what goes.
;;
;; A draft is therefore hostile data.  Whoever wrote it may want your
;; Emacs to read a file, write a file, sign with your key or mail a
;; stranger, and can put any bytes in the outbox.  So:
;;
;;   - A name that starts with a dot is a draft still being written,
;;     and is left in the outbox until it has its own name.
;;   - A draft is first moved out of the outbox, by a rename, into a
;;     directory its writer cannot reach, and only then looked at.  Only
;;     a regular file with one name and of a modest size is opened.  It
;;     is read once, as bytes, with Emacs's file name handlers off (a
;;     draft called x.gpg is not decrypted), and never visited: no
;;     file-local variables, no mode.  What was read is written to a new
;;     file of our own, since a file that was moved can still be written
;;     through a descriptor its writer kept.
;;   - What is sent is a NEW message, built from To, Cc, Bcc and Subject.
;;     Every other header is dropped (Fcc would write a file here,
;;     Reply-To would turn the answer to someone else).  An address is a
;;     plain one or the draft is not sent.  The body is text: the marks
;;     that make Emacs's mail composer attach a file or sign (MML) are
;;     made inert.
;;   - A reply's thread headers are not taken from the draft, where they
;;     would go out unseen.  The draft names the one mail it answers, in
;;     In-Reply-To; `outbox-review-lookup-function' finds that mail in
;;     your own store, and the headers are built from the store's copy.
;;   - You see the recipients first, each one that you never approved
;;     marked NEW, then the mail it answers, the subject and the body.
;;     The body stands behind a gutter, so it cannot draw the screen's
;;     own lines, and a character that leaves no trace is shown by its
;;     code.  Yes works only once Emacs has drawn the end of the body:
;;     a key typed ahead acts on nothing that was not shown.
;;
;; A draft is one file: header lines, an empty line, the body in UTF-8.
;; There are no attachments.
;;
;; Its buffers set `emacs-os-mcp-private', so emacs-os-mcp's tools do not
;; hand their text to an agent that drives this Emacs, and no word of a
;; draft goes to the echo area or into a question.
;;
;; Set `outbox-review-directory'.  Sending is `message-send', with your
;; `send-mail-function'.
;;
;; `outbox-review-count-mode' shows in the mode line how many drafts
;; wait, " Drafts 2 ", and a click opens the review.  It counts files
;; and reads none: no name and no word of a draft is shown.  The
;; outbox is watched (file-notify), so the count follows as drafts come
;; in.  `outbox-review-count' returns the number.

;;; Code:

(require 'cl-lib)
(require 'subr-x)
(require 'message)
(require 'mml)
(require 'filenotify)

(defvar textsec-check)

(defvar emacs-os-mcp-private)           ; emacs-os-mcp's; see the Commentary

(defgroup outbox-review nil
  "Review and send drafts left in a directory."
  :group 'mail
  :prefix "outbox-review-")

(defcustom outbox-review-directory nil
  "Directory where drafts arrive, the outbox; nil means none is set.
Whatever writes the drafts can write anything there.  Keep it out of
directories that other programs read."
  :type '(choice (const :tag "None" nil) directory))

(defcustom outbox-review-holding-directory nil
  "Directory the drafts are moved into before they are looked at.
It must be on the outbox's filesystem and out of reach of whatever
writes the drafts.  nil means the outbox's name with \".review\" added."
  :type '(choice (const :tag "Beside the outbox" nil) directory))

(defcustom outbox-review-lookup-function nil
  "Function that finds the mail a draft answers, in your own mail store.
It is called with a message id, without its angle brackets.  It returns
nil when the store has no such mail, and otherwise a plist with the
mail's :from and :subject, which are shown, and its :references, a
string of message ids.  nil means that there is no store to ask: a reply
is then sent as a new thread, and the screen says so."
  :type '(choice (const :tag "No store" nil)
                 (function-item outbox-review-notmuch-lookup)
                 function))

(defcustom outbox-review-known-addresses-file
  (locate-user-emacs-file "outbox-review-known-addresses")
  "File of the addresses you have sent a reviewed draft to, one a line.
An address that is not in it is marked NEW."
  :type 'file)

(defcustom outbox-review-headers nil
  "Headers of yours that every message sent from the review carries.
An alist of (NAME . VALUE), such as ((\"From\" . \"Me <me@example.org>\")
(\"Reply-To\" . \"me@example.net\")).  A From here is sent instead of the
one your config makes, for an account that is not your usual one; with
`message-server-alist' it is also sent through that account's server.
These are your own words, never the draft's: a draft's headers are
dropped, whatever this says."
  :type '(alist :key-type string :value-type string))

(defcustom outbox-review-sent-directory nil
  "Maildir folder that keeps a copy of every message sent, or nil for none.
Such as your Sent folder, which a program like mbsync can put on the
server.  The copy is the message as sent, marked as seen."
  :type '(choice (const :tag "None" nil) directory))

(defcustom outbox-review-drafts-directory nil
  "Maildir folder that shows the drafts waiting for you, or nil for none.
Such as your Drafts folder, which a program like mbsync can put on the
server.  A draft's copy there is the message the review would send, and
it goes away when the draft is sent or deleted."
  :type '(choice (const :tag "None" nil) directory))

(defcustom outbox-review-max-size (* 256 1024)
  "Size in bytes above which a draft is refused."
  :type 'natnum)

(defcustom outbox-review-max-drafts 50
  "How many entries of the outbox one look takes; the rest wait there."
  :type 'natnum)

(defface outbox-review-heading '((t :inherit bold))
  "Face of the headings of the review screen.")

(defface outbox-review-new '((t :inherit warning))
  "Face of what marks an address you never approved.")

(defface outbox-review-problem '((t :inherit error))
  "Face of what keeps a draft from being sent.")

(defface outbox-review-escape '((t :inherit escape-glyph))
  "Face of a character shown by its code, because it cannot be seen.")

(cl-defstruct (outbox-review-draft (:constructor outbox-review-draft--make)
                                   (:copier nil))
  "A draft as read, once, from its file."
  file to cc bcc subject body
  answers                               ; id of the mail it answers, or nil
  answered                              ; that mail, from the store: a plist
  dropped                               ; names of headers that do not count
  problems                              ; why it cannot be sent, strings
  seen)                                 ; non-nil once its end was on screen

(defconst outbox-review--buffer-name "*outbox-review*"
  "Name of the review buffer.")

(defconst outbox-review--gutter (propertize "| " 'face 'shadow)
  "What stands before every line of a draft's text, and of a wrapped line.
The screen's own lines start at the edge, so a draft cannot draw one.")

(defvar-local outbox-review--drawn nil
  "Non-nil when Emacs has drawn this buffer since the last command.
Typed ahead, a key acts on what was computed and never shown.")

(defvar-local outbox-review--drafts nil
  "The drafts under review, a list of `outbox-review-draft'.")

(defvar-local outbox-review--index 0
  "Position in `outbox-review--drafts' of the draft on the screen.")

(defvar-local outbox-review--notes nil
  "Lines about the last look into the outbox: what was refused, what waits.")

;;;; Taking drafts out of the outbox

(defun outbox-review--names (name)
  "Return NAME as a directory name, as given and with its links resolved."
  (delete-dups (list (file-name-as-directory (expand-file-name name))
                     (file-name-as-directory (file-truename name)))))

(defun outbox-review--exposed (directory)
  "Return why DIRECTORY is where other programs read or write, or nil.
That is a directory under a dot directory of your home, or one for
temporary files: agents in a sandbox are commonly given both.  A link
on the way there does not hide it."
  (let ((names (outbox-review--names directory))
        (homes (outbox-review--names "~"))
        (temporaries (mapcan #'outbox-review--names
                             (list temporary-file-directory "/tmp" "/var/tmp"
                                   "/dev/shm"))))
    (cond ((seq-some
            (lambda (name)
              (seq-some (lambda (home)
                          (let ((relative (file-relative-name name home)))
                            (and (not (string-prefix-p ".." relative))
                                 (string-match-p "\\(?:\\`\\|/\\)\\.[^/]"
                                                 relative))))
                        homes))
            names)
           "under a dot directory")
          ((seq-some (lambda (name)
                       (seq-some (lambda (temporary)
                                   (string-prefix-p temporary name))
                                 temporaries))
                     names)
           "a directory for temporary files"))))

(defconst outbox-review--no-bind-file ".emacs-os-mcp-no-bind"
  "File that marks a directory as one never to bind into a sandbox.")

(defun outbox-review--directories ()
  "Return (OUTBOX . HOLDING) as directory names, the second one made.
Signal an error when a draft could not be moved between them safely."
  (unless outbox-review-directory
    (user-error "Set `outbox-review-directory' first"))
  (let* ((outbox (file-name-as-directory
                  (expand-file-name outbox-review-directory)))
         (holding (file-name-as-directory
                   (expand-file-name
                    (or outbox-review-holding-directory
                        (concat (directory-file-name outbox) ".review"))))))
    (when (or (file-symlink-p (directory-file-name outbox))
              (not (file-directory-p outbox)))
      (user-error "The outbox is not a directory"))
    (when (or (string-prefix-p outbox holding) (string-prefix-p holding outbox))
      (user-error "The holding directory and the outbox are inside one another"))
    (dolist (directory (list outbox holding))
      (when-let* ((why (outbox-review--exposed directory)))
        (user-error "%s is %s, where other programs read and write"
                    (abbreviate-file-name directory) why)))
    (unless (file-directory-p holding)
      (with-file-modes #o700 (make-directory holding t)))
    ;; emacs-os-mcp's launcher refuses to bind a directory so marked into
    ;; a sandbox, whatever a setting says: a draft's writer never sees it.
    (let ((mark (expand-file-name outbox-review--no-bind-file holding)))
      (unless (file-exists-p mark)
        (with-file-modes #o600 (write-region "" nil mark nil 'silent))))
    ;; A rename to another filesystem is a copy, which follows links.
    (unless (equal (file-attribute-device-number (file-attributes outbox))
                   (file-attribute-device-number (file-attributes holding)))
      (user-error "The holding directory is not on the outbox's filesystem"))
    (cons outbox holding)))

(defun outbox-review--kind (file)
  "Return what FILE is, without following a link: a symbol, or nil if gone.
The symbol is `regular', `linked' (a regular file with a second name),
`symlink', `directory' or `special'."
  (when-let* ((attributes (let ((file-name-handler-alist nil))
                            (file-attributes file))))
    (let ((type (file-attribute-type attributes)))
      (cond ((stringp type) 'symlink)
            (type 'directory)
            ((not (eq ?- (aref (file-attribute-modes attributes) 0))) 'special)
            ((> (file-attribute-link-number attributes) 1) 'linked)
            (t 'regular)))))

(defun outbox-review--read (file)
  "Return the bytes of FILE, or nil when it is over the size limit.
FILE is read once and literally, by its name as it is: nothing in it
and nothing about its name is acted on."
  (with-temp-buffer
    (set-buffer-multibyte nil)
    (let ((file-name-handler-alist nil))
      (insert-file-contents-literally file nil 0 (1+ outbox-review-max-size)))
    (unless (> (buffer-size) outbox-review-max-size)
      (buffer-string))))

(defun outbox-review--shown-name (name)
  "Return NAME, a file name someone else chose, fit to be shown."
  (truncate-string-to-width
   (replace-regexp-in-string "[^[:alnum:]._ -]" "?" name) 40 nil nil t))

(defun outbox-review--keep (bytes holding)
  "Write BYTES to a new draft file of our own in HOLDING."
  (let ((coding-system-for-write 'no-conversion)
        (stamp (format-time-string "%Y%m%dT%H%M%S"))
        (number 0)
        (done nil))
    (with-file-modes #o600
      (while (not done)
        (condition-case nil
            (progn (write-region bytes nil
                                 (format "%s%s-%04d.draft" holding stamp number)
                                 nil 'silent nil 'excl)
                   (setq done t))
          (file-already-exists (setq number (1+ number))))))))

;;;; How many wait

(defcustom outbox-review-count-rise-functions nil
  "Functions called with the new count when more drafts wait than before.
For a notice of your own: nothing of a draft but the count is passed."
  :type 'hook)

(defvar outbox-review-count-string ""
  "What the mode line says of the drafts that wait, or the empty string.")
(put 'outbox-review-count-string 'risky-local-variable t)

(defvar outbox-review--count-watch nil
  "The file-notify watch on the outbox, or nil.")

(defvar outbox-review--count-timer nil
  "The timer that counts again shortly after the outbox changed, or nil.")

(defun outbox-review--count-in (directory match)
  "Return how many regular files in DIRECTORY have names matching MATCH.
At most `outbox-review-max-drafts' are looked at.  No file is opened."
  (let ((file-name-handler-alist nil))
    (if (file-directory-p directory)
        (seq-count (lambda (file) (eq 'regular (outbox-review--kind file)))
                   (directory-files directory t match t
                                    outbox-review-max-drafts))
      0)))

(defun outbox-review-count ()
  "Return how many drafts wait for review, or nil when there is no outbox.
Those in the outbox, whole ones only (a name with a dot in front is a
draft still being written), and those the review took and you have not
yet sent or deleted.  Only regular files are counted, and none is read."
  (when-let* ((outbox (and outbox-review-directory
                           (file-name-as-directory
                            (expand-file-name outbox-review-directory))))
              ((file-directory-p outbox)))
    (+ (outbox-review--count-in outbox "\\`[^.]")
       (outbox-review--count-in
        (or outbox-review-holding-directory
            (concat (directory-file-name outbox) ".review"))
        "\\.draft\\'"))))

(defun outbox-review-count-update ()
  "Count the drafts that wait again, and show the count in the mode line."
  (setq outbox-review--count-timer nil)
  (let ((count (or (outbox-review-count) 0))
        (before (get 'outbox-review-count-string 'count)))
    (put 'outbox-review-count-string 'count count)
    (setq outbox-review-count-string
          (if (zerop count)
              ""
            (propertize (format " Drafts %d " count)
                        'help-echo "Drafts to review: mouse-1 opens them"
                        'mouse-face 'mode-line-highlight
                        'local-map (make-mode-line-mouse-map
                                    'mouse-1 #'outbox-review))))
    (force-mode-line-update t)
    (when (> count (or before 0))
      (run-hook-with-args 'outbox-review-count-rise-functions count))))

(defun outbox-review--count-soon (&rest _)
  "Count again in a moment, once for a burst of changes in the outbox."
  (unless outbox-review--count-timer
    (setq outbox-review--count-timer
          (run-with-timer 1 nil #'outbox-review-count-update))))

(define-minor-mode outbox-review-count-mode
  "Show in the mode line how many drafts wait for review.
A click on it runs `outbox-review'.  The outbox is watched, so the
count follows as drafts come in; where it cannot be watched, it is
counted again whenever the review screen changes it."
  :global t
  :group 'outbox-review
  (when outbox-review--count-watch
    (ignore-errors (file-notify-rm-watch outbox-review--count-watch))
    (setq outbox-review--count-watch nil))
  (setq global-mode-string
        (delq 'outbox-review-count-string global-mode-string))
  (when outbox-review-count-mode
    (setq global-mode-string
          (append global-mode-string '(outbox-review-count-string)))
    (when outbox-review-directory
      (setq outbox-review--count-watch
            (ignore-errors
              (file-notify-add-watch
               (expand-file-name outbox-review-directory) '(change)
               #'outbox-review--count-soon))))
    (outbox-review-count-update)))

(defun outbox-review--count-changed ()
  "Count again, when the count is shown: the review changed the drafts."
  (when outbox-review-count-mode
    (outbox-review-count-update)))

(defun outbox-review--take ()
  "Move what is in the outbox to the holding directory, keeping drafts.
Each entry is moved by a rename before it is looked at, so its writer
cannot put something else in its place.  A regular file within the size
limit is copied into a file of our own, which its writer cannot reach
even through a descriptor it kept; the rest is deleted.  Return the
notes for the screen, a list of strings."
  (pcase-let* ((`(,outbox . ,holding) (outbox-review--directories))
               ;; A name is only a name: no handler decrypts x.gpg.
               (file-name-handler-alist nil)
               ;; In the order of their names, so the screen's order is
               ;; the same every time.
               (all (directory-files outbox nil
                                     directory-files-no-dot-files-regexp))
               ;; A dot name is a draft still being written: its writer
               ;; renames it once it is whole.
               (names (seq-remove (lambda (name) (string-prefix-p "." name))
                                  all))
               (unfinished (- (length all) (length names)))
               (notes nil)
               (count 0))
    (dolist (name (seq-take names outbox-review-max-drafts))
      (let ((moved (format "%sincoming-%d-%d" holding (emacs-pid) count)))
        (setq count (1+ count))
        (when (condition-case nil
                  (progn (rename-file (concat outbox name) moved) t)
                (file-error nil))
          (let* ((kind (outbox-review--kind moved))
                 (bytes (and (eq kind 'regular) (outbox-review--read moved))))
            (if bytes
                (outbox-review--keep bytes holding)
              (push (format "Refused %s: %s"
                            (outbox-review--shown-name name)
                            (pcase kind
                              ('symlink "a link, which may lead to a file of yours")
                              ('linked "a file with a second name")
                              ('directory "a directory")
                              ('special "not a file")
                              (_ "too large")))
                    notes))
            (if (eq kind 'directory)
                (delete-directory moved t)
              (delete-file moved))))))
    (when (> unfinished 0)
      (push (format "%d still being written, left in the outbox" unfinished)
            notes))
    (when (> (length names) outbox-review-max-drafts)
      (push (format "%d more wait in the outbox"
                    (- (length names) outbox-review-max-drafts))
            notes))
    (nreverse notes)))

;;;; Reading a draft

(defconst outbox-review--address-regexp
  (concat "\\`[[:alnum:]][[:alnum:]._+-]*@"
          "\\(?:[[:alnum:]]\\(?:[[:alnum:]-]*[[:alnum:]]\\)?\\.\\)+"
          "[[:alpha:]]\\(?:[[:alnum:]-]*[[:alnum:]]\\)?\\'")
  "What a plain mail address looks like, once known to be ASCII.
No percent sign, with which some mailers route a mail elsewhere, and a
host with a name, not a number.")

(defun outbox-review--text (bytes)
  "Return BYTES as text: UTF-8, Unix line ends, no control characters.
A byte that is not UTF-8 becomes the replacement character."
  (let ((text (decode-coding-string bytes 'utf-8 t)))
    (setq text (replace-regexp-in-string "\r\n?" "\n" text))
    (apply #'string
           (delq nil
                 (mapcar (lambda (char)
                           (cond ((>= char #x3fff80) #xfffd) ; a raw byte
                                 ((memq char '(?\n ?\t)) char)
                                 ((or (< char 32) (<= 127 char 159)) nil)
                                 (t char)))
                         text)))))

(defun outbox-review--addresses (value)
  "Return (ADDRESSES . BAD) for VALUE, the text of a recipients field.
An address is plain, as in a@example.org or <a@example.org>.  BAD lists
the pieces that are anything else: a name, a group, a comment."
  (let ((addresses nil)
        (bad nil))
    (dolist (piece (split-string value "," t "[ \t]+"))
      (let ((address (if (string-match "\\`<\\(.*\\)>\\'" piece)
                         (match-string 1 piece)
                       piece)))
        (if (and (not (string-match-p "[^[:ascii:]]" address))
                 (<= (length address) 254)
                 (string-match-p outbox-review--address-regexp address))
            (push address addresses)
          (push piece bad))))
    (cons (nreverse addresses) (nreverse bad))))

(defconst outbox-review--id-regexp
  (let ((atom "[[:alnum:]!#$%&'*+/=?^_`{|}~.-]+"))
    (concat "<\\(" atom "@" atom "\\)>"))
  "What a plain message id looks like; the first group is the id.")

(defun outbox-review--message-ids (value)
  "Return the plain message ids in VALUE, without their angle brackets."
  (let ((ids nil)
        (start 0))
    (while (and (not (string-match-p "[^[:ascii:]]" value))
                (string-match outbox-review--id-regexp value start))
      ;; A longer one is no id but a load.
      (when (<= (length (match-string 1 value)) 200)
        (push (match-string 1 value) ids))
      (setq start (match-end 0)))
    (nreverse ids)))

(defun outbox-review--headers (text)
  "Return the headers of TEXT, a draft's header part, as (NAME . VALUE)s.
NAME is in lower case.  A line that is no header gives (nil . LINE)."
  (mapcar (lambda (line)
            (if (string-match "\\`\\([!-9;-~]+\\):[ \t]*\\(.*\\)\\'" line)
                (cons (downcase (match-string 1 line))
                      (string-trim (match-string 2 line)))
              (cons nil line)))
          (split-string (replace-regexp-in-string "\n[ \t]+" " " text)
                        "\n" t)))

(defun outbox-review--parse (bytes file)
  "Return the draft that BYTES, the content of FILE, describes."
  (let* ((text (outbox-review--text bytes))
         (end (if (string-prefix-p "\n" text) 0 (string-search "\n\n" text)))
         (headers (outbox-review--headers (substring text 0 end)))
         (draft (outbox-review-draft--make
                 :file file
                 :body (if end
                           (string-trim-left (substring text end) "\n+")
                         "")))
         (problems nil))
    (pcase-dolist (`(,name . ,value) headers)
      (pcase name
        ((or "to" "cc" "bcc")
         (pcase-let ((`(,addresses . ,bad) (outbox-review--addresses value))
                     (slot (intern name)))
           (setf (cl-struct-slot-value 'outbox-review-draft slot draft)
                 (append (cl-struct-slot-value 'outbox-review-draft slot draft)
                         addresses))
           (dolist (piece bad)
             (push (format "Not a plain address in %s: %s"
                           (capitalize name) piece)
                   problems))))
        ("subject" (if (outbox-review-draft-subject draft)
                       (push "Subject (a second one)"
                             (outbox-review-draft-dropped draft))
                     (setf (outbox-review-draft-subject draft) value)))
        ("in-reply-to"
         (let ((ids (outbox-review--message-ids value)))
           (if (and (length= ids 1) (not (outbox-review-draft-answers draft)))
               (setf (outbox-review-draft-answers draft) (car ids))
             (push "In-Reply-To (not one plain message id)"
                   (outbox-review-draft-dropped draft)))))
        ('nil (push "A line among the headers is no header" problems))
        (_ (push (capitalize name) (outbox-review-draft-dropped draft)))))
    (unless (or (outbox-review-draft-to draft) (outbox-review-draft-cc draft)
                (outbox-review-draft-bcc draft))
      (push "No recipient" problems))
    (setf (outbox-review-draft-problems draft) (delete-dups (nreverse problems))
          (outbox-review-draft-dropped draft)
          (delete-dups (nreverse (outbox-review-draft-dropped draft))))
    draft))

(defun outbox-review--line (text)
  "Return TEXT, which a stranger wrote, as one short line fit to be shown."
  (truncate-string-to-width
   (string-trim (replace-regexp-in-string
                 "[ \t\n]+" " "
                 (outbox-review--text (encode-coding-string (or text "") 'utf-8))))
   120 nil nil t))

(defun outbox-review--look-up (draft)
  "Find the mail DRAFT answers in your store; return DRAFT.
What the store says is a stranger's text: only message ids are kept of
its references, and the rest is cut down to a line."
  (when-let* ((id (outbox-review-draft-answers draft))
              (outbox-review-lookup-function)
              (found (ignore-errors
                       (funcall outbox-review-lookup-function id))))
    (setf (outbox-review-draft-answered draft)
          (list :from (outbox-review--line (plist-get found :from))
                :subject (outbox-review--line (plist-get found :subject))
                :references (last (outbox-review--message-ids
                                   (or (plist-get found :references) ""))
                                  20))))
  draft)

(defun outbox-review-notmuch-lookup (id)
  "Return the mail with the message id ID from your notmuch store, or nil.
For `outbox-review-lookup-function'.  The mail's own Message-ID must be
ID: what notmuch makes of a query is not taken on trust."
  (when-let* ((notmuch (executable-find "notmuch"))
              (file (with-temp-buffer
                      (and (eql 0 (call-process notmuch nil '(t nil) nil
                                                "search" "--output=files"
                                                "--limit=1" (concat "id:" id)))
                           (goto-char (point-min))
                           (not (eobp))
                           (buffer-substring (point) (line-end-position)))))
              ((eq 'regular (outbox-review--kind file)))
              (text (let ((outbox-review-max-size (* 64 1024)))
                      (with-temp-buffer
                        (set-buffer-multibyte nil)
                        (let ((file-name-handler-alist nil))
                          (insert-file-contents-literally
                           file nil 0 outbox-review-max-size))
                        (outbox-review--text (buffer-string)))))
              (headers (outbox-review--headers
                        (substring text 0 (string-search "\n\n" text))))
              ((equal (list id) (outbox-review--message-ids
                                 (or (alist-get "message-id" headers
                                                nil nil #'equal)
                                     "")))))
    (list :from (alist-get "from" headers nil nil #'equal)
          :subject (alist-get "subject" headers nil nil #'equal)
          :references (alist-get "references" headers nil nil #'equal))))

(defun outbox-review--load (old)
  "Return the drafts in the holding directory, oldest first.
A draft that is in OLD, the drafts shown before, stays that object, so
what was seen stays seen."
  (let ((holding (cdr (outbox-review--directories))))
    (delq nil
          (mapcar
           (lambda (file)
             (or (seq-find (lambda (draft)
                             (equal file (outbox-review-draft-file draft)))
                           old)
                 ;; Ours are plain files: a link here is someone else's.
                 (when-let* (((eq 'regular (outbox-review--kind file)))
                             (bytes (outbox-review--read file)))
                   (let ((draft (outbox-review--look-up
                                 (outbox-review--parse bytes file))))
                     (outbox-review--shelve draft)
                     draft))))
           (directory-files holding t "\\.draft\\'")))))

;;;; The addresses you approved

(defun outbox-review--known ()
  "Return the addresses you have sent a reviewed draft to, in lower case."
  (when (file-readable-p outbox-review-known-addresses-file)
    (with-temp-buffer
      (insert-file-contents outbox-review-known-addresses-file)
      (split-string (downcase (buffer-string)) "\n" t))))

(defun outbox-review--remember (addresses)
  "Add ADDRESSES to the ones you have approved."
  (let ((known (outbox-review--known)))
    (dolist (address addresses)
      (cl-pushnew (downcase address) known :test #'equal))
    (with-file-modes #o600
      (write-region (concat (string-join (sort known #'string<) "\n") "\n")
                    nil outbox-review-known-addresses-file nil 'silent))))

;;;; The screen

(defun outbox-review--current ()
  "Return the draft on the screen, or nil."
  (nth outbox-review--index outbox-review--drafts))

(defconst outbox-review--unseen
  '((#x034f . #x034f) (#x115f . #x1160) (#x17b4 . #x17b5) (#x180b . #x180f)
    (#x2065 . #x2065) (#x2800 . #x2800) (#x3164 . #x3164) (#xfe00 . #xfe0f)
    (#xffa0 . #xffa0) (#xfff0 . #xfff8) (#xe0000 . #xe0fff))
  "Ranges of characters that leave no trace on the screen and are no format
characters: fillers, the braille blank, variation selectors, tags.")

(defun outbox-review--unseen-p (char)
  "Return t if CHAR leaves no trace on the screen, or breaks a line unasked.
Those are the format characters (direction marks, zero-width ones), the
line and paragraph separators, every space but the plain one, characters
with no meaning of their own, and the ones in `outbox-review--unseen'.
An accent that joins the letter before it is not one of them."
  (or (memq (get-char-code-property char 'general-category)
            '(Cf Zl Zp Zs Cn Co))
      (seq-some (lambda (range) (<= (car range) char (cdr range)))
                outbox-review--unseen)))

(defun outbox-review--visible (text)
  "Return TEXT with what cannot be seen in it shown.
A character that leaves no trace is shown by its code, and blanks at the
end of a line by their number: a text may carry another in either."
  (replace-regexp-in-string
   "[ \t]+$"
   (lambda (match)
     (propertize (format "<%d blank%s>" (length match)
                         (if (length= match 1) "" "s"))
                 'face 'outbox-review-escape))
   (replace-regexp-in-string
    "[[:nonascii:]]"
    (lambda (match)
      (if (outbox-review--unseen-p (aref match 0))
          (propertize (format "<U+%04X>" (aref match 0))
                      'face 'outbox-review-escape)
        match))
    text t t)
   t t))

(defun outbox-review--insert-recipients (label addresses known)
  "Insert ADDRESSES under LABEL, one a line, marking those not in KNOWN."
  (when addresses
    (insert (propertize (format "%s (%d)\n" label (length addresses))
                        'face 'outbox-review-heading))
    (dolist (address addresses)
      (insert "  " address)
      (unless (member (downcase address) known)
        (insert "  " (propertize "NEW" 'face 'outbox-review-new)))
      (when-let* (((fboundp 'textsec-suspicious-p))
                  (why (textsec-suspicious-p address 'email-address)))
        (insert "  " (propertize why 'face 'outbox-review-problem)))
      (insert "\n"))))

(defun outbox-review--render ()
  "Draw the draft at `outbox-review--index', or say that there is none."
  (let ((inhibit-read-only t)
        (draft (outbox-review--current))
        (known (outbox-review--known)))
    (setq outbox-review--drawn nil)
    (erase-buffer)
    (when (and (featurep 'emacs-os-mcp)
               (not (default-boundp 'emacs-os-mcp-private)))
      (insert (propertize "An agent that drives this Emacs can read this \
screen: its emacs-os-mcp does not know the private mark"
                          'face 'outbox-review-problem)
              "\n\n"))
    (dolist (note outbox-review--notes)
      (insert (propertize note 'face 'outbox-review-problem) "\n"))
    (when outbox-review--notes (insert "\n"))
    (if (not draft)
        (insert "No drafts.\n")
      (insert (propertize (format "Draft %d of %d\n\n"
                                  (1+ outbox-review--index)
                                  (length outbox-review--drafts))
                          'face 'outbox-review-heading))
      (outbox-review--insert-recipients "TO" (outbox-review-draft-to draft) known)
      (outbox-review--insert-recipients "CC" (outbox-review-draft-cc draft) known)
      (outbox-review--insert-recipients "BCC" (outbox-review-draft-bcc draft) known)
      (dolist (problem (outbox-review-draft-problems draft))
        (insert (propertize (concat "CANNOT BE SENT: "
                                    (outbox-review--visible problem))
                            'face 'outbox-review-problem)
                "\n"))
      (when-let* ((dropped (outbox-review-draft-dropped draft)))
        (insert "Dropped headers: "
                (outbox-review--visible (string-join dropped ", ")) "\n"))
      (when (outbox-review-draft-answers draft)
        (insert "\n" (propertize "ANSWERS " 'face 'outbox-review-heading)
                (if-let* ((mail (outbox-review-draft-answered draft)))
                    (outbox-review--visible
                     (format "a mail from %s: %s"
                             (plist-get mail :from) (plist-get mail :subject)))
                  "a mail that your store does not have, or no store is \
set: it goes as a new thread")
                "\n"))
      (insert "\n" (propertize "SUBJECT " 'face 'outbox-review-heading)
              (outbox-review--visible (or (outbox-review-draft-subject draft) ""))
              "\n\n"
              (propertize (outbox-review--visible
                           (outbox-review-draft-body draft))
                          'line-prefix outbox-review--gutter)
              "\n"
              (propertize "[end of the draft]" 'face 'outbox-review-heading)
              "\n"))
    (goto-char (point-min))))

(defun outbox-review--end-visible-p ()
  "Return t if the end of the draft is on the screen, and all of each line.
The buffer must have been drawn since the last command, in a window that
cuts no line short and is not scrolled sideways."
  (when-let* ((window (get-buffer-window (current-buffer))))
    (and outbox-review--drawn
         (not truncate-lines)
         (not (truncated-partial-width-window-p window))
         (zerop (window-hscroll window))
         (pos-visible-in-window-p (point-max) window)
         t)))

(defun outbox-review--note-drawn (&rest _)
  "Note that Emacs is drawing this buffer.  For `pre-redisplay-functions'."
  (setq outbox-review--drawn t))

(defun outbox-review--note-command ()
  "Note that a command ran: what it changed is not drawn yet.
For `post-command-hook'."
  (setq outbox-review--drawn nil))

(defun outbox-review--note-seen ()
  "Mark the draft on the screen as seen if its end is visible.
For `pre-command-hook': by the next key, the screen has been drawn, or
`outbox-review--drawn' says that it has not."
  (when-let* ((draft (outbox-review--current))
              ((outbox-review--end-visible-p)))
    (setf (outbox-review-draft-seen draft) t)))

(defvar-keymap outbox-review-mode-map
  :doc "Keymap of `outbox-review-mode'."
  "n" #'outbox-review-next
  "p" #'outbox-review-previous
  "y" #'outbox-review-send
  "Y" #'outbox-review-send-seen
  "d" #'outbox-review-delete
  "e" #'outbox-review-edit
  "g" #'outbox-review-refresh)

(define-derived-mode outbox-review-mode special-mode "Outbox"
  "Major mode of the screen where you review drafts before they are sent.
\\<outbox-review-mode-map>
\\[outbox-review-send] sends the draft on the screen, with its end in view.
\\[outbox-review-send-seen] sends every draft you have seen to its end.
\\[outbox-review-delete] deletes it, unsent.
\\[outbox-review-edit] opens it as a message of your own to edit.
\\[outbox-review-next] and \\[outbox-review-previous] show the next \
and the previous one.
\\[outbox-review-refresh] looks into the outbox again."
  (setq-local emacs-os-mcp-private t)
  (setq-local truncate-lines nil)
  (setq-local truncate-partial-width-windows nil)
  (setq-local word-wrap t)
  (setq-local wrap-prefix outbox-review--gutter)
  (setq-local bidi-paragraph-direction 'left-to-right)
  (setq-local header-line-format
              " y send   Y send all seen   d delete   e edit   n p move   g look again")
  (add-hook 'pre-redisplay-functions #'outbox-review--note-drawn nil t)
  (add-hook 'pre-command-hook #'outbox-review--note-seen nil t)
  (add-hook 'post-command-hook #'outbox-review--note-command nil t))

(defun outbox-review--show (index)
  "Show the draft at INDEX, or the nearest one there is."
  (setq outbox-review--index
        (max 0 (min index (1- (length outbox-review--drafts)))))
  (outbox-review--render))

;;;; Sending

(defun outbox-review--insert-header (name value)
  "Insert the header NAME with VALUE, unless VALUE is nil or empty."
  (when (and value (not (string-empty-p value)))
    (insert name ": " (replace-regexp-in-string "[\n\r]+" " " value) "\n")))

(defun outbox-review--compose (draft)
  "Fill the current buffer with a new message made from DRAFT.
Only its recipients, its subject and its body go in, the body as inert
text, and the thread headers of the mail it answers, from your store."
  ;; No copy of a draft in a file: `message-mode' would name one for
  ;; auto-save, in a directory that anyone can read.
  (let ((message-auto-save-directory nil))
    (message-mode))
  (setq-local emacs-os-mcp-private t)
  ;; Yours, never the draft's: `message-send' wants it there already.
  (outbox-review--insert-header
   "From" (or (cdr (assoc-string "From" outbox-review-headers t))
              (message-make-from)))
  (pcase-dolist (`(,name . ,value) outbox-review-headers)
    (unless (string-equal-ignore-case name "From")
      (outbox-review--insert-header name value)))
  (outbox-review--insert-header
   "To" (string-join (outbox-review-draft-to draft) ", "))
  (outbox-review--insert-header
   "Cc" (string-join (outbox-review-draft-cc draft) ", "))
  (outbox-review--insert-header
   "Bcc" (string-join (outbox-review-draft-bcc draft) ", "))
  (outbox-review--insert-header "Subject" (outbox-review-draft-subject draft))
  (when-let* ((mail (outbox-review-draft-answered draft))
              (id (format "<%s>" (outbox-review-draft-answers draft))))
    (outbox-review--insert-header "In-Reply-To" id)
    (outbox-review--insert-header
     "References"
     (concat (mapconcat (lambda (reference) (format "<%s> " reference))
                        (plist-get mail :references))
             id)))
  (insert mail-header-separator "\n")
  ;; Whatever your `case-fold-search': Emacs acts on <#SECURE> as well.
  (let ((start (point))
        (case-fold-search t))
    (insert (outbox-review-draft-body draft))
    (unless (bolp) (insert "\n"))
    (mml-quote-region start (point-max))
    (goto-char start)
    (when (re-search-forward
           "<#/?\\(?:multipart\\|part\\|external\\|mml\\|secure\\)" nil t)
      (error "The body still holds a mark that Emacs would act on"))))

(defun outbox-review--deliver (draft)
  "Send a new message made from DRAFT; return t if it went.
It goes through `message-send', so with your `send-mail-function'."
  (when (outbox-review-draft-problems draft)
    (user-error "This draft cannot be sent as it is"))
  (with-temp-buffer
    (outbox-review--compose draft)
    ;; A server for this From in `message-server-alist' is a way to send
    ;; too.  Without one, Emacs would ask how in the middle of sending.
    (message-update-smtp-method-header)
    (when outbox-review-sent-directory
      (save-excursion
        (goto-char (point-min))
        (insert "Fcc: " (expand-file-name outbox-review-sent-directory) "\n")))
    (when (and (eq send-mail-function 'sendmail-query-once)
               (memq message-send-mail-function '(nil sendmail-query-once))
               (not (message-fetch-field "X-Message-SMTP-Method")))
      (user-error "Set `send-mail-function' first"))
    ;; `message-send' would ask about an odd address, and an error of the
    ;; mailer's quotes one: both show the draft's words outside this
    ;; screen.  The screen has shown the addresses, textsec's verdict too.
    (let ((message-syntax-checks
           (if (listp message-syntax-checks)
               (cons '(bogus-recipient . disabled) message-syntax-checks)
             message-syntax-checks))
          (textsec-check nil)
          (message-fcc-handler-function #'outbox-review--fcc)
          (failure nil))
      (prog1 (condition-case err
                 (and (message-send) t)
               (error (setq failure (error-message-string err)) nil))
        (when failure
          (with-current-buffer (get-buffer-create outbox-review--buffer-name)
            (setq outbox-review--notes
                  (list (concat "Not sent, the mailer said: "
                                (outbox-review--line failure)))))
          (user-error "This draft was not sent; the screen says why"))))))

(defmacro outbox-review--sending (&rest body)
  "Run BODY, which sends drafts, and draw the screen again whatever happens.
The draft that was on the screen stays there if it is still a draft.
A draft that went is off the list, and the screen must never show one
draft while the keys act on another."
  (declare (indent 0) (debug t))
  (let ((shown (make-symbol "shown")))
    `(let ((,shown (outbox-review--current)))
       (unwind-protect (progn ,@body)
         (outbox-review--show
          (or (seq-position outbox-review--drafts ,shown #'eq)
              outbox-review--index))))))

(defun outbox-review--sent (draft)
  "Forget DRAFT, which was sent, and remember whom it went to."
  (outbox-review--remember (append (outbox-review-draft-to draft)
                                   (outbox-review-draft-cc draft)
                                   (outbox-review-draft-bcc draft)))
  (outbox-review--drop draft))

(defun outbox-review--drop (draft)
  "Delete DRAFT's file and its copy in Drafts, and take it off the list."
  (outbox-review--unshelve draft)
  (delete-file (outbox-review-draft-file draft))
  (setq outbox-review--drafts (delq draft outbox-review--drafts))
  (outbox-review--count-changed))

;;;; Drafts and Sent folders

(defun outbox-review--maildir-put (directory name flags)
  "Put the current buffer's bytes in the Maildir folder DIRECTORY.
NAME is the file's unique name and FLAGS its Maildir flags, such as
\"S\" for seen.  It is written whole, in tmp, then moved to cur."
  (let* ((directory (file-name-as-directory (expand-file-name directory)))
         (temporary (expand-file-name (concat "tmp/" name) directory))
         (coding-system-for-write 'binary)
         (file-name-handler-alist nil))
    (dolist (sub '("tmp" "new" "cur"))
      (with-file-modes #o700
        (make-directory (expand-file-name sub directory) t)))
    (with-file-modes #o600
      (write-region nil nil temporary nil 'silent nil 'excl))
    (rename-file temporary
                 (expand-file-name (format "cur/%s:2,%s" name flags)
                                   directory))))

(defun outbox-review--unique-name ()
  "Return a name for a new file in a Maildir folder."
  (format "%s.M%dP%d.%s"
          (format-time-string "%s") (random 1000000) (emacs-pid)
          (replace-regexp-in-string "[/:]" "_" (system-name))))

(defun outbox-review--fcc (directory)
  "Keep the message being sent in the Maildir folder DIRECTORY, as seen.
For `message-fcc-handler-function', while the review sends."
  (outbox-review--maildir-put directory (outbox-review--unique-name) "S"))

(defun outbox-review--shelf-name (draft)
  "Return the name that DRAFT's copy in Drafts starts with."
  (concat "outbox-review-"
          (file-name-base (outbox-review-draft-file draft)) "."))

(defun outbox-review--shelved (draft)
  "Return the files of DRAFT's copy in Drafts; a sync may rename them."
  (when outbox-review-drafts-directory
    (let ((file-name-handler-alist nil)
          (prefix (regexp-quote (outbox-review--shelf-name draft))))
      (mapcan (lambda (sub)
                (let ((directory (expand-file-name
                                  sub outbox-review-drafts-directory)))
                  (and (file-directory-p directory)
                       (directory-files directory t (concat "\\`" prefix)))))
              '("cur" "new")))))

(defun outbox-review--shelve (draft)
  "Put a copy of DRAFT in Drafts, unless it is there or cannot be sent.
The copy is the message the review would send, as text."
  (when (and outbox-review-drafts-directory
             (not (outbox-review-draft-problems draft))
             (not (outbox-review--shelved draft)))
    (with-temp-buffer
      (outbox-review--compose draft)
      (goto-char (point-min))
      (insert "Date: " (message-make-date) "\n")
      (re-search-forward (concat "^" (regexp-quote mail-header-separator) "\n"))
      (replace-match (concat "MIME-Version: 1.0\n"
                             "Content-Type: text/plain; charset=utf-8\n"
                             "Content-Transfer-Encoding: 8bit\n\n")
                     t t)
      (save-restriction
        (narrow-to-region (point-min) (match-beginning 0))
        (mail-encode-encoded-word-buffer))
      (let ((text (encode-coding-string (buffer-string) 'utf-8-unix)))
        (erase-buffer)
        (set-buffer-multibyte nil)
        (insert text))
      (outbox-review--maildir-put
       outbox-review-drafts-directory
       (concat (outbox-review--shelf-name draft)
               (replace-regexp-in-string "[/:]" "_" (system-name)))
       "D"))))

(defun outbox-review--unshelve (draft)
  "Take DRAFT's copy out of Drafts."
  (let ((file-name-handler-alist nil))
    (mapc #'delete-file (outbox-review--shelved draft))))

;;;; Commands

(defun outbox-review-next ()
  "Show the next draft."
  (interactive nil outbox-review-mode)
  (outbox-review--show (1+ outbox-review--index)))

(defun outbox-review-previous ()
  "Show the previous draft."
  (interactive nil outbox-review-mode)
  (outbox-review--show (1- outbox-review--index)))

(defun outbox-review-send ()
  "Send the draft on the screen, once its end is in view."
  (interactive nil outbox-review-mode)
  (let ((draft (or (outbox-review--current) (user-error "No draft"))))
    (unless (outbox-review--end-visible-p)
      (user-error "Read to the end of the draft first"))
    (when (yes-or-no-p "Send this draft? ")
      (outbox-review--sending
        (when (outbox-review--deliver draft)
          (outbox-review--sent draft)
          (message "Sent"))))))

(defun outbox-review-send-seen ()
  "Send every draft whose end you have had in view, after one question.
A draft you have not seen to its end stays, and so does one that cannot
be sent."
  (interactive nil outbox-review-mode)
  (let ((seen (seq-filter (lambda (draft)
                            (and (outbox-review-draft-seen draft)
                                 (not (outbox-review-draft-problems draft))))
                          outbox-review--drafts))
        (sent 0))
    (unless seen (user-error "No draft that you have seen to its end"))
    (when (yes-or-no-p (format "Send the %d drafts you have seen? "
                               (length seen)))
      (outbox-review--sending
        (dolist (draft seen)
          (when (outbox-review--deliver draft)
            (outbox-review--sent draft)
            (setq sent (1+ sent)))))
      (message "Sent %d" sent))))

(defun outbox-review-delete ()
  "Delete the draft on the screen, unsent."
  (interactive nil outbox-review-mode)
  (let ((draft (or (outbox-review--current) (user-error "No draft"))))
    (when (yes-or-no-p "Delete this draft, unsent? ")
      (outbox-review--drop draft)
      (outbox-review--show outbox-review--index))))

(defun outbox-review-edit ()
  "Open the draft on the screen as a message of your own, to edit and send.
The draft stays in the review until you delete it."
  (interactive nil outbox-review-mode)
  (let ((draft (or (outbox-review--current) (user-error "No draft"))))
    (pop-to-buffer (generate-new-buffer "*outbox-review: edit*"))
    (outbox-review--compose draft)
    (message-goto-body)))

(defun outbox-review-refresh ()
  "Look into the outbox again and show the drafts."
  (interactive nil outbox-review-mode)
  (setq outbox-review--notes (outbox-review--take)
        outbox-review--drafts (outbox-review--load outbox-review--drafts))
  (outbox-review--count-changed)
  (outbox-review--show outbox-review--index))

;;;###autoload
(defun outbox-review ()
  "Review the drafts in `outbox-review-directory', and send those you approve.
See `outbox-review-mode' for the keys."
  (interactive)
  (outbox-review--directories)          ; say what is missing, before a buffer
  (pop-to-buffer (get-buffer-create outbox-review--buffer-name))
  (unless (derived-mode-p 'outbox-review-mode)
    (outbox-review-mode))
  (outbox-review-refresh))

(provide 'outbox-review)
;;; outbox-review.el ends here
