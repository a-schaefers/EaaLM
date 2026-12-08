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
;;
;; Each page also gets what a link to it shows when it is shared: its
;; title, its #+DESCRIPTION, and a card, cards/page.jpg, drawn here with
;; ImageMagick from the page's artwork in the site's colors and type
;; (P052, the Palatino of fonts-urw-base35).  The artwork itself is only
;; read, never changed.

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

(defconst eaalm-site-url "https://emacs-os.github.io/EaaLM/"
  "Where the website is served: links shared elsewhere start here.")

(defconst eaalm-site-pages
  '(("index" "Home" 2)
    ("quick-start" "Quick start" 1)
    ("first-week" "First week" 2)
    ("beginners-tutorial" "Tutorial" 1)
    ("documentation" "Documentation" 4)
    ("security" "Security" 3)
    ("modules" "Modules" 3)
    ("contrib-modules" "Contrib" 3)
    ("modules-tutorial" "Writing modules" 2)
    ("conventions" "Conventions" 3)
    ("contributing" "Contributing" 2)
    ("vim-users" "Vim users" 1)
    ("thank-you" "Thank you" 4))
  "The pages, (NAME LABEL ART), in reading order.
Each page's foot links the one before and after it.  ART is the number
of the picture, images/promo/eaalm-ART.jpg, on the page's card.")

(defconst eaalm-site-menu
  '("quick-start" "first-week" "beginners-tutorial" "documentation" "security"
    "modules" "contrib-modules" "vim-users" "contributing")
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
                          (car (alist-get name eaalm-site-pages nil nil #'equal))))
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
                 (car before) (cadr before))
       "<span></span>")
     (if-let* ((after (cadr neighbors)))
         (format "<a class=\"after\" href=\"%s.html\"><span>Next</span>%s</a>"
                 (car after) (cadr after))
       "<span></span>")
     "</nav><footer class=\"site-foot\"><p class=\"all-pages\">"
     (mapconcat (lambda (entry)
                  (format "<a href=\"%s.html\">%s</a>" (car entry) (cadr entry)))
                eaalm-site-pages " &middot; ")
     "</p><p>"
     "<em>The Lisp machine reborn.</em> "
     (format "<a href=\"%s/blob/master/docs/%s.org\">This page in Org</a> &middot; "
             eaalm-site-source page)
     (format "<a href=\"%s\">EaaLM on GitHub</a> &middot; " eaalm-site-source)
     "<a href=\"https://github.com/emacs-os\">emacs-os</a> &middot; "
     "<a href=\"https://github.com/sponsors/a-schaefers\">Sponsor</a>"
     "</p></footer>")))

;;;; What a shared link shows

(defconst eaalm-site-art
  '((1 . "a smiling computer with a lambda face, holding a pair of parentheses and saying (eval 'joy)")
    (2 . "a wizard with a lambda staff, a small robot and a smiling computer at a keyboard, over the word EaaLM")
    (3 . "a round seal reading Emacs as a Lisp Machine, around a lambda and gears")
    (4 . "a robot and a pilot flying a lambda spaceship through the stars"))
  "What each picture, images/promo/eaalm-N.jpg, shows, for its card's alt text.")

(defun eaalm-site--keyword (page keyword)
  "Return the value of KEYWORD, as \"TITLE\", in PAGE's file."
  (with-temp-buffer
    (insert-file-contents (expand-file-name (concat "docs/" page ".org") eaalm-site-root))
    (let ((case-fold-search t))
      (when (re-search-forward (format "^#\\+%s: *\\(.*\\)$" keyword) nil t)
        (string-trim (match-string 1))))))

(defun eaalm-site--title (page)
  "Return the title a link to PAGE shows."
  (if (equal page "index")
      "EaaLM: the Lisp machine reborn"
    (concat (eaalm-site--keyword page "TITLE") " \u00b7 EaaLM")))

(defun eaalm-site--attribute (text)
  "Return TEXT quoted for an HTML attribute."
  (replace-regexp-in-string
   "[&<>\"]" (lambda (c) (pcase c ("&" "&amp;") ("<" "&lt;") (">" "&gt;") (_ "&quot;")))
   text t t))

(defun eaalm-site--meta (html _backend info)
  "Give HTML, a whole page, the title and tags a shared link shows.
For Open Graph (most sites and chat programs) and X: the page's title,
its description, its address and its card."
  (let* ((page (eaalm-site--page info))
         (title (eaalm-site--attribute (eaalm-site--title page)))
         (description (eaalm-site--attribute
                       (or (eaalm-site--keyword page "DESCRIPTION")
                           (error "No #+DESCRIPTION in docs/%s.org" page))))
         (url (concat eaalm-site-url (if (equal page "index") "" (concat page ".html"))))
         (card (concat eaalm-site-url "cards/" page ".jpg"))
         (art (nth 1 (alist-get page eaalm-site-pages nil nil #'equal)))
         (alt (eaalm-site--attribute
               (format "%s, beside a watercolor of %s"
                       (eaalm-site--title page) (alist-get art eaalm-site-art)))))
    (replace-regexp-in-string
     "<title>.*?</title>"
     (lambda (_)
       (concat
        (format "<title>%s</title>\n" title)
        (format "<link rel=\"canonical\" href=\"%s\">\n" url)
        "<meta name=\"theme-color\" content=\"#fefaf0\" media=\"(prefers-color-scheme: light)\">\n"
        "<meta name=\"theme-color\" content=\"#1b1a2c\" media=\"(prefers-color-scheme: dark)\">\n"
        "<meta property=\"og:site_name\" content=\"EaaLM\">\n"
        "<meta property=\"og:type\" content=\"website\">\n"
        "<meta property=\"og:locale\" content=\"en_US\">\n"
        (format "<meta property=\"og:title\" content=\"%s\">\n" title)
        (format "<meta property=\"og:description\" content=\"%s\">\n" description)
        (format "<meta property=\"og:url\" content=\"%s\">\n" url)
        (format "<meta property=\"og:image\" content=\"%s\">\n" card)
        "<meta property=\"og:image:type\" content=\"image/jpeg\">\n"
        "<meta property=\"og:image:width\" content=\"1200\">\n"
        "<meta property=\"og:image:height\" content=\"630\">\n"
        (format "<meta property=\"og:image:alt\" content=\"%s\">\n" alt)
        "<meta name=\"twitter:card\" content=\"summary_large_image\">\n"
        (format "<meta name=\"twitter:title\" content=\"%s\">\n" title)
        (format "<meta name=\"twitter:description\" content=\"%s\">\n" description)
        (format "<meta name=\"twitter:image\" content=\"%s\">\n" card)
        (format "<meta name=\"twitter:image:alt\" content=\"%s\">" alt)))
     html t t)))

;;;; The cards

(defconst eaalm-site-card-colors
  '((paper . "#fefaf0") (ink . "#2a2733") (ink-soft . "#5e5869")
    (lavender . "#6f4aa8") (teal . "#3d7c77") (gold . "#b9822a"))
  "The site's light colors, as in docs/site.css.")

(defun eaalm-site--color (name)
  "Return the color NAME of `eaalm-site-card-colors'."
  (alist-get name eaalm-site-card-colors))

(defvar eaalm-site--magick nil
  "The ImageMagick program: magick (version 7) or convert (6).")

(defun eaalm-site--run (&rest arguments)
  "Run ImageMagick with ARGUMENTS and return what it printed."
  (with-temp-buffer
    (unless (zerop (apply #'call-process eaalm-site--magick nil t nil arguments))
      (error "ImageMagick failed: %s" (string-trim (buffer-string))))
    (buffer-string)))

(defconst eaalm-site-font-directories
  '("/usr/share/fonts" "/usr/local/share/fonts" "~/.local/share/fonts"
    "/opt/homebrew/share/fonts")
  "Where to look for P052, the cards' type.")

(defun eaalm-site--font (style)
  "Return the file of P052 in STYLE, \"Bold\" or \"Roman\"."
  (or (seq-some (lambda (directory)
                  (setq directory (expand-file-name directory))
                  (and (file-directory-p directory)
                       (car (directory-files-recursively
                             directory (format "\\`P052-%s\\.\\(?:otf\\|ttf\\|t1\\)\\'" style)))))
                eaalm-site-font-directories)
      (error "No P052 font for the cards: install fonts-urw-base35 (or gsfonts)")))

(defun eaalm-site--height (file)
  "Return the height in pixels of the picture FILE."
  (string-to-number (eaalm-site--run file "-format" "%h" "info:")))

(defun eaalm-site--text (file text font size color width &optional kerning spacing)
  "Write TEXT to FILE, wrapped to WIDTH, in FONT at SIZE and COLOR.
KERNING spreads the letters, for small capitals; SPACING adds room
between the lines."
  (apply #'eaalm-site--run
         `("-background" "none" "-fill" ,color "-font" ,font
           "-pointsize" ,(number-to-string size)
           ,@(and kerning (list "-kerning" (number-to-string kerning)))
           ,@(and spacing (list "-interline-spacing" (number-to-string spacing)))
           "-size" ,(format "%dx" width)
           ,(concat "caption:" (string-replace "%" "%%" text))
           ,file)))

(defun eaalm-site--framed-art (art directory)
  "Return a file in DIRECTORY of picture ART framed as on the website.
Rounded corners, a soft shadow and a slight tilt, as the hero's."
  (let* ((source (expand-file-name (format "images/promo/eaalm-%d.jpg" art) eaalm-site-root))
         (resized (expand-file-name "art.png" directory))
         (mask (expand-file-name "mask.png" directory))
         (framed (expand-file-name "framed.png" directory)))
    (eaalm-site--run source "-resize" "500x" resized)
    (let ((width 500) (height (eaalm-site--height resized)))
      (eaalm-site--run "-size" (format "%dx%d" width height) "xc:black"
                       "-fill" "white" "-draw"
                       (format "roundrectangle 0,0 %d,%d 22,22" (1- width) (1- height))
                       mask))
    (eaalm-site--run resized mask "-alpha" "off" "-compose" "CopyOpacity"
                     "-composite" resized)
    (eaalm-site--run resized "(" "+clone" "-background" "#3c2d14" "-shadow" "22x14+0+10" ")"
                     "+swap" "-background" "none" "-layers" "merge" "+repage"
                     "-rotate" "-1.2" framed)
    framed))

(defun eaalm-site--gradient (width height)
  "Return ImageMagick arguments for the site's gradient, WIDTH by HEIGHT."
  (let ((half (format "%dx%d" (/ width 2) height)))
    `("(" "-size" ,half "-define" "gradient:direction=east"
      ,(format "gradient:%s-%s" (eaalm-site--color 'lavender) (eaalm-site--color 'teal))
      "-size" ,half "-define" "gradient:direction=east"
      ,(format "gradient:%s-%s" (eaalm-site--color 'teal) (eaalm-site--color 'gold))
      "+append" ")")))

(defun eaalm-site--card (entry number directory)
  "Draw the card of page ENTRY, the NUMBERth, in `eaalm-site-output'.
DIRECTORY holds the drawing's parts."
  (pcase-let* ((`(,page ,_label ,art) entry)
               (index (equal page "index"))
               (bold (eaalm-site--font "Bold"))
               (roman (eaalm-site--font "Roman"))
               (eyebrow (expand-file-name "eyebrow.png" directory))
               (title (expand-file-name "title.png" directory))
               (description (expand-file-name "description.png" directory))
               (footer (expand-file-name "footer.png" directory))
               ;; The text's column, its right edge 60 pixels in, as the art's left.
               (left 620) (column (- 1200 left 60)) (gap 22))
    (eaalm-site--text eyebrow
                      (if index "EAALM"
                        (format "EAALM MANUAL \u00b7 CHAPTER %d OF %d"
                                number (1- (length eaalm-site-pages))))
                      bold 22 (eaalm-site--color 'lavender) column 3)
    (eaalm-site--text title (if index "The Lisp machine reborn."
                              (eaalm-site--keyword page "TITLE"))
                      bold 64 (eaalm-site--color 'ink) column nil -6)
    (eaalm-site--text description (eaalm-site--keyword page "DESCRIPTION")
                      roman 28 (eaalm-site--color 'ink-soft) column nil 7)
    (eaalm-site--text footer
                      (concat (string-remove-prefix "https://" eaalm-site-url)
                              (if index "" (concat page ".html")))
                      bold 21 (eaalm-site--color 'teal) column)
    (let* ((heights (mapcar #'eaalm-site--height (list eyebrow title description)))
           (block (+ (nth 0 heights) gap (nth 1 heights) 18 7 28 (nth 2 heights)))
           (top (max 40 (/ (- 630 block) 2)))
           (title-top (+ top (nth 0 heights) gap))
           (bar-top (+ title-top (nth 1 heights) 18))
           (description-top (+ bar-top 7 28)))
      (apply #'eaalm-site--run
             `("-size" "1200x630" ,(concat "xc:" (eaalm-site--color 'paper))
               ,(eaalm-site--framed-art art directory)
               "-geometry" "+44+105" "-composite"
               ,eyebrow "-geometry" ,(format "+%d+%d" left top) "-composite"
               ,title "-geometry" ,(format "+%d+%d" (- left 3) title-top) "-composite"
               ,@(eaalm-site--gradient 120 7)
               "-geometry" ,(format "+%d+%d" left bar-top) "-composite"
               ,description "-geometry" ,(format "+%d+%d" left description-top) "-composite"
               ,footer "-geometry" ,(format "+%d+%d" left 566) "-composite"
               ,@(eaalm-site--gradient 1200 8)
               "-geometry" "+0+622" "-composite"
               "-strip" "-quality" "88"
               ,(expand-file-name (concat "cards/" page ".jpg") eaalm-site-output))))))

(defun eaalm-site--cards ()
  "Draw a card for every page in `eaalm-site-output', cards/."
  (setq eaalm-site--magick (or (executable-find "magick") (executable-find "convert")
                               (error "ImageMagick is needed for the cards")))
  (make-directory (expand-file-name "cards" eaalm-site-output) t)
  (let ((directory (make-temp-file "eaalm-card" t))
        (number 0))
    (unwind-protect
        (dolist (entry eaalm-site-pages)
          (eaalm-site--card entry number directory)
          (setq number (1+ number)))
      (delete-directory directory t))))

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
         (append (list #'eaalm-site--links #'eaalm-site--chapters #'eaalm-site--meta)
                 org-export-filter-final-output-functions))
        (org-html-htmlize-output-type nil)
        (make-backup-files nil))
    (when (file-directory-p eaalm-site-output)
      (delete-directory eaalm-site-output t))
    (org-publish "eaalm" t)
    (eaalm-site--cards)
    (delete-directory org-publish-timestamp-directory t)
    (message "Wrote the website to %s" eaalm-site-output)))

(when noninteractive
  (eaalm-site-publish))

;;; publish.el ends here
