;;; init-notes.el --- Linked notes in plain files -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Notes that link to each other.  A note is a file of its own, and its
;; name says when it was made, what it is called and what it is about:
;; 20261206T190000--a-title__keyword_another.org
;;
;;   C-c n n   new note: a title, then keywords with commas between them
;;             (M-RET for none: RET takes the first one listed)
;;   C-c n f   find a note by any part of its name, or make it
;;   C-c n g   search the text of all notes
;;   C-c n d   list the notes whose name matches, in dired
;;   C-c n l   link to another note here
;;   C-c n o   open a note that this one links to, in any kind of file
;;             (in an Org note, C-c C-o on the link does)
;;   C-c n b   the notes that link to this one
;;   C-c n r   rename this note: its title and keywords, its file with them
;;
;; Nothing has to be installed on the system.
;;
;; Personal, in ~/.personal.el: `denote-directory', where the notes are
;; (~/Documents/notes/ by default; made with the first note), and
;; `denote-file-type' for Markdown or plain text instead of Org.

;;; Code:

;; denote and not org-roam: the files are all there is, with no database to
;; build, and a note can be Markdown or plain text as well.
(use-package denote
  :ensure t
  :bind (("C-c n n" . denote)
         ("C-c n f" . denote-open-or-create)
         ("C-c n g" . denote-grep)
         ("C-c n d" . denote-dired)
         ("C-c n l" . denote-link)
         ("C-c n o" . denote-find-link)
         ("C-c n b" . denote-backlinks)
         ("C-c n r" . denote-rename-file))
  :hook (dired-mode . denote-dired-mode-in-directories)
  :config
  (denote-rename-buffer-mode 1))     ; buffers named by title; notes only

(provide 'init-notes)
;;; init-notes.el ends here
