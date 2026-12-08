;;; publish.el --- Build the EaaLM website from the manual  -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:

;; The manual's pages, docs/*.org, made into the website, with Emacs's
;; own Org export and nothing else:
;;
;;   emacs -Q --batch -l docs/publish.el
;;
;; writes _site/ at the top of the repository: a page.html for each
;; page.org, site.css, and the images.  CI runs it for every pull request,
;; so a link to a heading that is not there fails the build, and
;; .github/workflows/pages.yml publishes _site/ from master.
;;
;; The pages link the way GitHub follows: [[#anchor]] within a page and
;; [[./page.org#anchor]] to another (lib/eaalm-manual.el).  Here every
;; heading gets the anchor GitHub gives it as its id, and the links are
;; made into the website's: page.html, images/, and the source files on
;; GitHub.

;;; Code:

(require 'ox-publish)

(defconst eaalm-site-root
  (file-name-directory
   (directory-file-name (file-name-directory (or load-file-name buffer-file-name))))
  "The top of the repository.")

(add-to-list 'load-path (expand-file-name "lib" eaalm-site-root))
(require 'eaalm-manual)

(defconst eaalm-site-output (expand-file-name "_site/" eaalm-site-root)
  "Where the website is written.")

(defconst eaalm-site-source "https://github.com/emacs-os/EaaLM"
  "The repository, where the links to files that are not pages go.")

(defconst eaalm-site-pages
  '(("index" . "Home")
    ("quick-start" . "Quick start")
    ("beginners-tutorial" . "Tutorial")
    ("documentation" . "Documentation")
    ("modules" . "Modules")
    ("contrib-modules" . "Contrib")
    ("modules-tutorial" . "Writing modules")
    ("conventions" . "Conventions")
    ("contributing" . "Contributing")
    ("vim-users" . "Vim users")
    ("thank-you" . "Thank you"))
  "The pages, (NAME . LABEL), in reading order.
Each page's foot links the one before and after it.")

(defconst eaalm-site-menu
  '("quick-start" "beginners-tutorial" "documentation" "modules"
    "contrib-modules" "vim-users" "contributing")
  "The pages in the navigation bar; the foot of each page has them all.")

;;;; Anchors

(defun eaalm-site--ids (_backend)
  "Give each heading of the buffer the anchor GitHub gives it as its id.
For `org-export-before-parsing-functions': links to #anchor resolve, and
an anchor on the website is the one on GitHub."
  (pcase-dolist (`(,anchor . ,position) (nreverse (eaalm-manual-anchors)))
    (save-excursion
      (goto-char position)
      (unless (org-entry-get nil "CUSTOM_ID")
        (org-entry-put nil "CUSTOM_ID" anchor)))))

;;;; Links

(defun eaalm-site--url (url)
  "Return URL, a link of a page, as the website needs it."
  (cond
   ((string-match-p "\\`\\(?:[a-z]+:\\|#\\)" url) url)
   ((string-match "\\`\\(?:\\./\\)?\\([^/#]+\\)\\.\\(?:org\\|html\\)\\(#.*\\)?\\'" url)
    (concat (match-string 1 url) ".html" (or (match-string 2 url) "")))
   ((string-prefix-p "../images/" url) (substring url 3))
   ((string-prefix-p "../" url)
    (concat eaalm-site-source (if (string-suffix-p "/" url) "/tree/master/" "/blob/master/")
            (substring url 3)))
   (t url)))

(defun eaalm-site--links (html _backend _info)
  "Make each href and src of HTML, a whole page, the website's."
  (replace-regexp-in-string
   "\\(href\\|src\\)=\"\\([^\"]*\\)\""
   (lambda (match)
     (let ((attribute (match-string 1 match))
           (url (match-string 2 match)))
       (format "%s=\"%s\"" attribute
               (save-match-data (eaalm-site--url url)))))
   html t t))

(defun eaalm-site--chapters (html _backend _info)
  "Drop the dash between a chapter's name and its line in HTML's cards.
The table of contents is titled \"On this page\", which it is.
On GitHub the first page is a list, where it reads well; here each
chapter is a card with its name on a line of its own."
  (replace-regexp-in-string
   "\\(<li><a href=\"[^\"]*\">[^<]*</a>\\) &ndash; " "\\1 "
   (string-replace "<h2>Table of Contents</h2>" "<h2>On this page</h2>" html)
   t))

;;;; The frame of a page

(defun eaalm-site--page (info)
  "Return the name of the page INFO is about, as \"quick-start\"."
  (file-name-base (plist-get info :input-file)))

(defun eaalm-site--preamble (info)
  "Return the navigation bar for the page of INFO."
  (let ((page (eaalm-site--page info)))
    (concat
     "<nav class=\"site-nav\"><div class=\"site-nav-inner\">"
     "<a class=\"brand\" href=\"index.html\"><span class=\"logo\">"
     "<img src=\"images/promo/eaalm-3.jpg\" alt=\"\"></span>EaaLM</a>"
     "<input type=\"checkbox\" id=\"menu\" class=\"menu-toggle\">"
     "<label for=\"menu\" class=\"menu-button\" aria-label=\"Menu\">&#9776;</label>"
     "<ul class=\"pages\">"
     (mapconcat (lambda (name)
                  (format "<li><a href=\"%s.html\"%s>%s</a></li>"
                          name
                          (if (equal name page) " aria-current=\"page\"" "")
                          (alist-get name eaalm-site-pages nil nil #'equal)))
                eaalm-site-menu "")
     (format "<li><a class=\"github\" href=\"%s\">GitHub</a></li>" eaalm-site-source)
     "</ul></div></nav>")))

(defun eaalm-site--neighbors (page)
  "Return the pages before and after PAGE, as two entries or nil."
  (let ((tail (member (assoc page eaalm-site-pages) eaalm-site-pages))
        (before nil))
    (dolist (entry eaalm-site-pages)
      (when (equal (cadr (member entry eaalm-site-pages)) (car tail))
        (setq before entry)))
    (list before (cadr tail))))

(defun eaalm-site--postamble (info)
  "Return the foot of the page of INFO: the next pages, and its source."
  (let* ((page (eaalm-site--page info))
         (neighbors (eaalm-site--neighbors page)))
    (concat
     "<nav class=\"page-turn\">"
     (if-let* ((before (car neighbors)))
         (format "<a class=\"before\" href=\"%s.html\"><span>Back</span>%s</a>"
                 (car before) (cdr before))
       "<span></span>")
     (if-let* ((after (cadr neighbors)))
         (format "<a class=\"after\" href=\"%s.html\"><span>Next</span>%s</a>"
                 (car after) (cdr after))
       "<span></span>")
     "</nav><footer class=\"site-foot\"><p class=\"all-pages\">"
     (mapconcat (lambda (entry)
                  (format "<a href=\"%s.html\">%s</a>" (car entry) (cdr entry)))
                eaalm-site-pages " &middot; ")
     "</p><p>"
     "<em>The Lisp machine reborn.</em> "
     (format "<a href=\"%s/blob/master/docs/%s.org\">This page in Org</a> &middot; "
             eaalm-site-source page)
     (format "<a href=\"%s\">EaaLM on GitHub</a> &middot; " eaalm-site-source)
     "<a href=\"https://github.com/emacs-os\">emacs-os</a> &middot; "
     "<a href=\"https://github.com/sponsors/a-schaefers\">Sponsor</a>"
     "</p></footer>")))

;;;; The project

(setq org-publish-project-alist
      `(("eaalm-pages"
         :base-directory ,(expand-file-name "docs" eaalm-site-root)
         :base-extension "org"
         :publishing-directory ,eaalm-site-output
         :publishing-function org-html-publish-to-html
         :html-doctype "html5"
         :html-html5-fancy t
         :html-head-include-default-style nil
         :html-head-include-scripts nil
         :html-head ,(concat
                      "<link rel=\"stylesheet\" href=\"site.css\">\n"
                      "<link rel=\"icon\" href=\"images/promo/eaalm-3.jpg\">\n"
                      "<meta name=\"color-scheme\" content=\"light dark\">")
         :html-preamble eaalm-site--preamble
         :html-postamble eaalm-site--postamble
         :html-validation-link nil
         :html-link-home ""
         :html-link-up ""
         :with-toc 2
         :section-numbers nil
         :with-author nil
         :with-creator nil
         :with-date nil
         :time-stamp-file nil
         :with-sub-superscript nil
         :html-prefer-user-labels t)
        ("eaalm-files"
         :base-directory ,(expand-file-name "docs" eaalm-site-root)
         :base-extension "css"
         :publishing-directory ,eaalm-site-output
         :publishing-function org-publish-attachment)
        ("eaalm-images"
         :base-directory ,(expand-file-name "images" eaalm-site-root)
         :base-extension "jpg\\|png\\|svg"
         :recursive t
         :publishing-directory ,(expand-file-name "images" eaalm-site-output)
         :publishing-function org-publish-attachment)
        ("eaalm" :components ("eaalm-pages" "eaalm-files" "eaalm-images"))))

(defun eaalm-site-publish ()
  "Write the website to `eaalm-site-output', from nothing."
  (let ((org-publish-use-timestamps-flag nil)
        (org-publish-timestamp-directory (make-temp-file "eaalm-site" t))
        (org-html-text-markup-alist
         (cons '(code . "<kbd>%s</kbd>")
               (assq-delete-all 'code (copy-alist org-html-text-markup-alist))))
        ;; A link to a heading that is not there fails the build.
        (org-export-with-broken-links nil)
        (org-export-before-parsing-functions
         (cons #'eaalm-site--ids org-export-before-parsing-functions))
        (org-export-filter-final-output-functions
         (append (list #'eaalm-site--links #'eaalm-site--chapters)
                 org-export-filter-final-output-functions))
        (org-html-htmlize-output-type nil)
        (make-backup-files nil))
    (when (file-directory-p eaalm-site-output)
      (delete-directory eaalm-site-output t))
    (org-publish "eaalm" t)
    (delete-directory org-publish-timestamp-directory t)
    (message "Wrote the website to %s" eaalm-site-output)))

(when noninteractive
  (eaalm-site-publish))

;;; publish.el ends here
