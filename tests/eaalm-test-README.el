;;; eaalm-test-README.el --- The manual agrees with itself and the code  -*- lexical-binding: t; -*-

;;; Commentary:

;; The manual is docs/, a page per chapter, and README.org, which is
;; written from docs/index.org.  The tables of contents and the links are
;; kept by hand, and GitHub says nothing when one leads nowhere.

;;; Code:

(require 'eaalm-helper)
(require 'eaalm-manual)

(defun eaalm-test--pages ()
  "Return the pages of the manual and README.org, as file names."
  (cons (expand-file-name "README.org" eaalm-test-root)
        (directory-files (expand-file-name "docs" eaalm-test-root) t "\\.org\\'")))

(defun eaalm-test--text (file)
  "Return the text of FILE."
  (with-temp-buffer
    (insert-file-contents file)
    (buffer-string)))

(defun eaalm-test--matches (regexp text)
  "Return the first group of each match of REGEXP in TEXT."
  (let ((start 0)
        (found nil)
        (case-fold-search nil))
    (while (string-match regexp text start)
      (push (match-string 1 text) found)
      (setq start (match-end 0)))
    (nreverse found)))

(defun eaalm-test--headings (file depth)
  "Return the anchors of FILE's headings up to DEPTH stars, in order."
  (mapcar #'eaalm-manual-anchor
          (eaalm-test--matches
           (format "^\\*\\{1,%d\\} +\\(.+?\\)\\(?: +:[[:alnum:]_:]+:\\)?$" depth)
           (eaalm-test--text file))))

(ert-deftest readme-every-link-leads-to-a-heading ()
  "On its own page, [[#anchor]]; on another, [[./page.org#anchor]]."
  (dolist (file (eaalm-test--pages))
    (ert-info ((file-name-nondirectory file))
      (should-not (seq-difference
                   (eaalm-test--matches "\\[\\[#\\([^]]+\\)\\]\\[" (eaalm-test--text file))
                   ;; The one that explains how to write a link.
                   (cons "heading-name" (eaalm-test--headings file 8))))
      (dolist (link (eaalm-test--matches "\\[\\[\\(\\./[^]]+\\.org\\(?:#[^]]+\\)?\\)\\]"
                                         (eaalm-test--text file)))
        ;; The ones that explain how to write a link to another page.
        (unless (string-prefix-p "./page.org" link)
          (ert-info (link)
            (string-match "\\`\\(.*\\.org\\)\\(?:#\\(.+\\)\\)?\\'" link)
            (let ((page (expand-file-name (match-string 1 link) (file-name-directory file)))
                  (anchor (match-string 2 link)))
              (should (file-exists-p page))
              (when anchor
                (should (member anchor (eaalm-test--headings page 8)))))))))))

(ert-deftest readme-each-table-of-contents-is-its-headings ()
  "All of a page's headings, down to the fourth level, in its order."
  (dolist (file (cdr (eaalm-test--pages)))
    (ert-info ((file-name-nondirectory file))
      (let* ((text (eaalm-test--text file))
             (start (string-match "^\\* Table of Contents +:TOC" text)))
        (when start
          (let ((contents (eaalm-test--matches
                           "^ *- \\[\\[#\\([^]]+\\)\\]\\[[^]]+\\]\\]$"
                           ;; The block of links under its heading.
                           (car (split-string (substring text start) "\n\n")))))
            (should (equal (remove "table-of-contents"
                                   (eaalm-test--headings file 4))
                           contents))))))))

(ert-deftest readme-every-module-and-library-is-described ()
  "A new one gets an entry in the manual in the same commit."
  (let ((text (mapconcat #'eaalm-test--text (eaalm-test--pages) "\n")))
    (dolist (module (directory-files (expand-file-name "modules" eaalm-test-root)
                                     nil "\\.el\\'"))
      (ert-info (module)
        (should (string-search (format "[[file:../modules/%s]" module) text))))
    (dolist (library (directory-files (expand-file-name "lib" eaalm-test-root)
                                      nil "\\.el\\'"))
      (ert-info (library)
        (should (string-search (format "| =%s=" library) text))))))

(ert-deftest readme-is-written-from-the-index ()
  "README.org is docs/index.org for GitHub's front page: edit the index,
then \\[eaalm-manual-write-readme].  Edited by hand, it would drift."
  (should (equal (eaalm-test--text (expand-file-name "README.org" eaalm-test-root))
                 (eaalm-manual-readme
                  (eaalm-test--text (expand-file-name "docs/index.org"
                                                      eaalm-test-root))))))

;;; eaalm-test-README.el ends here
