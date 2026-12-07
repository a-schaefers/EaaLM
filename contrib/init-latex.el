;;; init-latex.el --- LaTeX: AUCTeX, citations, the PDF in Emacs -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Write LaTeX with AUCTeX and see the PDF in another window.
;;
;;   C-c C-a  compile until it is done (LaTeX, BibTeX, LaTeX again), then
;;            show the PDF
;;   C-c C-c  one step, named first (LaTeX, BibTeX, LaTeXMk, View, Clean)
;;   C-c `    the next error, explained
;;   C-c C-v  the PDF, with pdf-tools at the place of point; there,
;;            C-mouse-1 comes back to the source
;;   C-c C-e  an environment    C-c C-s  a section    C-c RET  a macro
;;   C-c C-p C-b  formulas and headings as pictures in the text;
;;            C-c C-p C-c C-b  text again
;;   C-c [    a citation, from the document's .bib    C-M-i in \cite{}
;;   C-c (    a label           C-c )    a reference
;;   C-c =    the table of contents, to go somewhere
;;
;; The PDF opens in Emacs: in pdf-tools where init-reading and its program
;; are there, else in DocView, which is built in.  A terminal shows no
;; PDF, so there you are told where it is.  For a document that needs XeTeX
;; or LuaTeX, AUCTeX offers to switch, and to remember it in the file.
;;
;; A document you were sent runs nothing of its own: shell-escape stays
;; off, AUCTeX loads no Lisp from beside it, and outside `trusted-content'
;; latexmk reads no latexmkrc, not even yours.  Your own AUCTeX style files
;; go in ~/.emacs.d/auctex/style.
;;
;; Needed on the system: a TeX distribution; mutool or Ghostscript for
;; DocView, and Ghostscript for the pictures in the text.  Optional:
;; latexmk, and texlab, the language server.
;;
;; Nothing here is personal, except where your own .bib files are, when
;; a document does not name one (`reftex-default-bibliography').

;;; Code:

;; The repository is a mirror of GNU ELPA's package, with the files that
;; AUCTeX's own repository needs make and TeX to build.
(use-package tex
  :ensure (auctex :host github :repo "emacs-straight/auctex" :branch "master"
                  :files ("*" (:exclude ".git" ".github")))
  :defer t
  :preface
  (defun eaalm-latexmk-rc-option ()
    "Return the option that keeps latexmk off a stranger's latexmkrc.
That file is Perl, and latexmk runs the one beside the document, so
outside `trusted-content' it reads none.  For `TeX-expand-list'."
    (if (trusted-content-p) "" "-norc"))
  (defun eaalm-latex-view ()
    "Show the document's PDF in another window, or say where it is.
With SyncTeX, at point, when PDFs open in pdf-tools."
    (let ((file (TeX-active-master (TeX-output-extension))))
      (if (not (display-images-p))
          (message "A terminal shows no PDF; it is in %s"
                   (abbreviate-file-name (expand-file-name file)))
        (let ((buffer (find-file-noselect file t)))
          (if (with-current-buffer buffer (derived-mode-p 'pdf-view-mode))
              (TeX-pdf-tools-sync-view)
            (pop-to-buffer buffer))))))
  :custom
  ;; AUCTeX loads Lisp from directories named auto and style beside the
  ;; document, as soon as it opens: code that comes with a stranger's
  ;; paper.  With absolute names only yours, in ~/.emacs.d/auctex, is left.
  (TeX-auto-local (locate-user-emacs-file "auctex/auto"))
  (TeX-style-local (locate-user-emacs-file "auctex/style"))
  (TeX-parse-self t)                    ; know the document's own macros
  (TeX-source-correlate-start-server nil) ; init-defaults starts it
  :hook (LaTeX-mode . TeX-source-correlate-mode)
  :bind (:map TeX-mode-map
         ;; Its own command here knows the macros only, not what is cited.
         ("C-M-i" . completion-at-point))
  :config
  (add-to-list 'TeX-expand-list '("%(latexmk-rc)" eaalm-latexmk-rc-option))
  (let ((latexmk (assoc "LaTeXMk" TeX-command-list)))
    (setcar (cdr latexmk)
            (string-replace "latexmk " "latexmk %(latexmk-rc) "
                            (cadr latexmk))))
  (add-to-list 'TeX-view-program-list '("Emacs" eaalm-latex-view))
  (add-to-list 'TeX-view-program-selection '(output-pdf "Emacs"))
  (add-hook 'TeX-after-compilation-finished-functions
            #'TeX-revert-document-buffer))

;; Citations, labels and references, from the document itself.
(use-package reftex
  :ensure nil
  :hook (LaTeX-mode . turn-on-reftex)
  :custom
  (reftex-plug-into-AUCTeX t))

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers
               '((LaTeX-mode bibtex-mode) ("texlab"))))

(provide 'init-latex)
;;; init-latex.el ends here
