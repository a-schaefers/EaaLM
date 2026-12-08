;;; eaalm-manual.el --- The manual, docs/, read in Emacs  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: convenience
;; URL: https://github.com/emacs-os/EaaLM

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

;; EaaLM's manual is a directory of Org files, docs/, one per chapter,
;; with docs/index.org as its first page.  GitHub shows them, CI builds
;; the website from them (docs/publish.el), and here `eaalm-manual' (F1)
;; opens them read-only; `eaalm-manual-search' searches them all.
;;
;; Their links are written so that GitHub follows them: [[#anchor][...]]
;; within a page and [[./page.org#anchor][...]] to another, where the
;; anchor is the one GitHub gives a heading (`eaalm-manual-anchor').  Org
;; does not know these anchors, so in a page of the manual
;; `eaalm-manual-follow-link' follows them, from
;; `org-open-at-point-functions'.
;;
;; README.org is written from docs/index.org: `eaalm-manual-write-readme'.
;; A #+BEGIN_EXPORT html block of the index is the website's alone, and a
;; #+BEGIN_COMMENT readme block is README.org's alone.
;;
;; Loading this file changes nothing.

;;; Code:

(require 'org)
(require 'org-element)

(defvar eaalm-manual-directory (locate-user-emacs-file "docs/")
  "The directory of the manual's pages, an Org file per chapter.")

(defun eaalm-manual-anchor (heading)
  "Return the anchor GitHub gives HEADING, a heading's text.
A link in it counts as its description, and markup and punctuation are
dropped."
  (let ((text (replace-regexp-in-string
               "\\[\\[\\(?:[^]]*\\]\\[\\)?\\([^]]*\\)\\]\\]" "\\1" heading)))
    (string-replace " " "-" (replace-regexp-in-string
                             "[^[:alnum:]_ -]" "" (downcase text)))))

(defun eaalm-manual-anchors ()
  "Return the anchors of the current Org buffer's headings, in order.
Each is (ANCHOR . POSITION).  A heading whose anchor was taken gets -1,
-2 and so on after it, as on GitHub."
  (let ((seen (make-hash-table :test #'equal))
        (anchors nil)
        (case-fold-search nil))
    (org-with-wide-buffer
     (goto-char (point-min))
     (while (re-search-forward org-heading-regexp nil t)
       (let* ((base (eaalm-manual-anchor
                     (org-get-heading t t t t)))
              (count (gethash base seen 0)))
         (puthash base (1+ count) seen)
         (push (cons (if (zerop count) base (format "%s-%d" base count))
                     (line-beginning-position))
               anchors))))
    (nreverse anchors)))

(defun eaalm-manual--goto (anchor)
  "Go to the heading of ANCHOR in the current buffer and show it.
Return non-nil when there is one."
  (when-let* ((position (alist-get anchor (eaalm-manual-anchors)
                                   nil nil #'equal)))
    (push-mark)
    (goto-char position)
    (org-fold-show-context 'link-search)
    (org-fold-show-entry)
    (recenter 0)
    t))

(defun eaalm-manual-page-p (file)
  "Return t if FILE is a page of the manual, or the README."
  (and file
       (or (file-in-directory-p file eaalm-manual-directory)
           (file-equal-p file (locate-user-emacs-file "README.org")))
       t))

(defun eaalm-manual-visit (file &optional anchor)
  "Show FILE, a page of the manual, read-only; go to ANCHOR if given."
  (find-file-read-only file)
  (when anchor
    (unless (eaalm-manual--goto anchor)
      (message "No heading %s in %s" anchor (file-name-nondirectory file)))))

(defun eaalm-manual-follow-link ()
  "Follow the link at point if it is one of the manual's.
That is [[#anchor]] within a page, or [[./page.org#anchor]] or
[[./page.org]] to another, which opens in the same window, read-only.
For `org-open-at-point-functions': return non-nil when it followed one."
  (let ((link (org-element-lineage (org-element-context) '(link) t)))
    (when link
      (let ((type (org-element-property :type link))
            (path (org-element-property :path link)))
        (cond
         ((equal type "custom-id")
          (or (eaalm-manual--goto path)
              (user-error "No heading %s here" path)))
         ((and (equal type "file")
               (string-match "\\`\\(.*\\.org\\)\\(?:#\\(.+\\)\\)?\\'" path))
          (let ((page (expand-file-name (match-string 1 path)))
                (anchor (match-string 2 path)))
            (when (eaalm-manual-page-p page)
              (eaalm-manual-visit page anchor)
              (unless anchor
                (goto-char (point-min)))  ; its top, as on GitHub
              t))))))))

(defun eaalm-manual-setup ()
  "Make RET follow links in a page of the manual, the manual's way.
For `org-mode-hook': it does nothing in other Org files."
  (when (eaalm-manual-page-p buffer-file-name)
    (setq-local org-return-follows-link t)
    (add-hook 'org-open-at-point-functions #'eaalm-manual-follow-link nil t)))

;;;###autoload
(defun eaalm-manual ()
  "Show the manual's first page, read-only; in the manual, put it away.
RET follows a link, to another page too, and \\[eaalm-manual] in a page
puts back the buffer it was called from, however many pages ago."
  (interactive)
  (if (eaalm-manual-page-p buffer-file-name)
      ;; Every page the links led to in this window, at once.  A few
      ;; dozen at most: the window may have known nothing else.
      (let ((pages 0))
        (while (and (< pages 50)
                    (eaalm-manual-page-p (buffer-file-name (window-buffer))))
          (quit-window)
          (setq pages (1+ pages))))
    (eaalm-manual-visit (expand-file-name "index.org" eaalm-manual-directory))))

;;;###autoload
(defun eaalm-manual-search (regexp)
  "Search every page of the manual for REGEXP, in a list of the lines.
RET on a line of the list shows it."
  (interactive (list (read-regexp "Search the manual for")))
  (let ((pages (directory-files eaalm-manual-directory t "\\.org\\'")))
    (multi-occur (mapcar (lambda (page)
                           (with-current-buffer (find-file-noselect page)
                             (setq buffer-read-only t)
                             (current-buffer)))
                         pages)
                 regexp)))

;;;; README.org

(defun eaalm-manual-readme (index)
  "Return README.org's text, from INDEX, the text of docs/index.org.
The website's blocks go, README's own blocks stay without their
markers, and the links point into docs/ from the top directory."
  (with-temp-buffer
    (insert index)
    (goto-char (point-min))
    (while (re-search-forward
            "^#\\+BEGIN_EXPORT html\n\\(?:.*\n\\)*?#\\+END_EXPORT\n" nil t)
      (replace-match ""))
    (goto-char (point-min))
    (while (re-search-forward
            "^#\\+BEGIN_COMMENT readme\n\\(\\(?:.*\n\\)*?\\)#\\+END_COMMENT\n" nil t)
      (replace-match "\\1" t))
    (goto-char (point-min))
    (while (re-search-forward
            "^# The website shows the hero above; README.org shows this instead.\n"
            nil t)
      (replace-match ""))
    (goto-char (point-min))
    ;; From docs/ to the top: ../X is X, and ./page.org is ./docs/page.org.
    (while (re-search-forward "\\[\\[\\(file:\\)?\\(\\.\\./\\|\\./\\)" nil t)
      (replace-match (if (equal (match-string 2) "../") "[[\\1" "[[\\1./docs/")
                     t))
    (goto-char (point-min))
    (when (re-search-forward "^#\\+OPTIONS: .*\n" nil t)
      (replace-match
       "# Written from docs/index.org by M-x eaalm-manual-write-readme: edit that.\n"
       t t))
    (goto-char (point-min))
    (while (re-search-forward "\n\n\n+" nil t)
      (replace-match "\n\n"))
    (buffer-string)))

;;;###autoload
(defun eaalm-manual-write-readme ()
  "Write README.org from docs/index.org, after a change to the index."
  (interactive)
  (let ((index (expand-file-name "index.org" eaalm-manual-directory))
        (readme (expand-file-name "README.org"
                                  (file-name-directory
                                   (directory-file-name eaalm-manual-directory)))))
    (with-temp-file readme
      (insert (eaalm-manual-readme
               (with-temp-buffer
                 (insert-file-contents index)
                 (buffer-string)))))
    (message "Wrote %s" (abbreviate-file-name readme))))

(provide 'eaalm-manual)
;;; eaalm-manual.el ends here
