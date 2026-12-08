;;; init-reading.el --- PDF and EPUB: DocView, pdf-tools, nov -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.epub\'

;;; Commentary:
;;
;; Read PDFs and EPUB books in Emacs.  Open the file; n and p turn pages,
;; SPC scrolls, + - and 0 zoom, q closes.
;;
;; A PDF opens in DocView, which is built in: it turns each page into a
;; picture with mutool or Ghostscript.  pdf-tools is the better reader
;; (sharp at any size, text to select, links, annotations, SyncTeX), and
;; needs a program that is compiled on your machine.  M-x
;; pdf-tools-install does that when you ask for it; from then on PDFs open
;; in pdf-tools.  Nothing is compiled or asked before.  An update of the
;; package removes the program: PDFs are in DocView again until you run
;; the command once more.
;;
;;   In both:       C-s search, M-g g go to a page, W H P fit the page
;;   In pdf-tools:  o outline, mouse to select, M-w copy, f follow a link,
;;                  C-c C-a h highlight, C-c C-r m dark pages
;;   In a book:     n p chapter, SPC the next screen, t contents
;;
;; In a book, pictures from the network stay off.  A book remembers your
;; place.
;;
;; Needed on the system: mutool (from MuPDF) or Ghostscript for DocView,
;; pdftotext (from Poppler) to search there; unzip for EPUB; a C++
;; compiler, make, automake and Poppler's development files (poppler-glib)
;; to build pdf-tools.  Nothing here is personal.

;;; Code:

(use-package doc-view
  :ensure nil
  :defer t
  :custom
  (doc-view-continuous t)               ; scroll on into the next page
  (doc-view-resolution 200))            ; Ghostscript's pages, sharp

(use-package pdf-tools
  :ensure t
  :defer t
  :init
  ;; Only where its program is built: without it, opening a PDF would ask
  ;; to compile it.
  (when (or (executable-find "epdfinfo")
            (when-let* ((library (locate-library "pdf-info")))
              (file-executable-p
               (expand-file-name "epdfinfo" (file-name-directory library)))))
    (pdf-loader-install)))

(use-package pdf-view
  :ensure nil
  :defer t
  ;; The text is on the page, not in the buffer, where C-s would look.
  :bind (:map pdf-view-mode-map
         ("C-s" . isearch-forward)
         ("C-r" . isearch-backward)))

;; EPUB.  What is in the book is shown; what it points at is not fetched.
(use-package nov
  :ensure t
  :mode ("\\.epub\\'" . nov-mode)
  :preface
  (defun eaalm-nov-render-html ()
    "Draw a chapter without asking the network for anything.
A picture with a web address tells its server who reads, and one named
/ssh:HOST:/x.png would make Tramp connect to HOST."
    (let ((shr-blocked-images ".")      ; the book's own are files
          (non-essential t))            ; Tramp opens no connection
      (nov-render-html)))
  :custom
  (nov-render-html-function #'eaalm-nov-render-html))

(provide 'init-reading)
;;; init-reading.el ends here
