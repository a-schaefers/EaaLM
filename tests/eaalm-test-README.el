;;; eaalm-test-README.el --- The manual agrees with itself and the code  -*- lexical-binding: t; -*-

;;; Commentary:

;; README.org is the whole manual.  Its table of contents and its links
;; are kept by hand, and GitHub says nothing when one leads nowhere.

;;; Code:

(require 'eaalm-helper)

(defun eaalm-test--anchor (heading)
  "Return the anchor GitHub gives HEADING."
  (string-replace " " "-" (replace-regexp-in-string "[^[:alnum:]_ -]" ""
                                                    (downcase heading))))

(defun eaalm-test--matches (regexp group)
  "Return what GROUP of REGEXP matched, for each match in README.org."
  (with-temp-buffer
    (insert-file-contents (expand-file-name "README.org" eaalm-test-root))
    (let ((found nil)
          (case-fold-search nil))
      (while (re-search-forward regexp nil t)
        (push (match-string group) found))
      (nreverse found))))

(defun eaalm-test--headings (depth)
  "Return the anchors of the headings up to DEPTH stars."
  (mapcar #'eaalm-test--anchor
          (eaalm-test--matches
           (format "^\\*\\{1,%d\\} +\\(.+?\\)\\(?: +:[[:alnum:]_:]+:\\)?$" depth)
           1)))

(ert-deftest readme-every-link-has-a-heading ()
  (should-not (seq-difference
               (eaalm-test--matches "\\[\\[#\\([^]]+\\)\\]\\[" 1)
               ;; The one that explains how to write a link.
               (cons "heading-name" (eaalm-test--headings 8)))))

(ert-deftest readme-the-table-of-contents-is-the-headings ()
  "All of them, down to the fourth level, in the manual's order.
The other lists of links are not in the form of a table of contents."
  (let ((contents (member "quick-start"
                          (eaalm-test--matches
                           "^ *- \\[\\[#\\([^]]+\\)\\]\\[[^]]+\\]\\]$" 1))))
    (should (equal (remove "table-of-contents" (eaalm-test--headings 4))
                   contents))))

(ert-deftest readme-every-module-and-library-is-described ()
  "A new one gets an entry in the same commit."
  (let ((text (with-temp-buffer
                (insert-file-contents (expand-file-name "README.org" eaalm-test-root))
                (buffer-string))))
    (dolist (module (directory-files (expand-file-name "modules" eaalm-test-root)
                                     nil "\\.el\\'"))
      (ert-info (module)
        (should (string-search (format "[[file:modules/%s]" module) text))))
    (dolist (library (directory-files (expand-file-name "lib" eaalm-test-root)
                                      nil "\\.el\\'"))
      (ert-info (library)
        (should (string-search (format "| =%s=" library) text))))))

;;; eaalm-test-README.el ends here
