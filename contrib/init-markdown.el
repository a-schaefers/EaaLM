;;; init-markdown.el --- Markdown: a preview, and export with pandoc -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; See Markdown as a page while you write it, and turn it into HTML, PDF,
;; Word or EPUB.
;;
;;   C-c C-l  the page in another window, drawn again at each save; close
;;            that window (q in it) to stop
;;   C-c C-e  export with pandoc: the command is there to edit, and the
;;            name at its end says the format (.html .pdf .docx .epub)
;;
;; The editing is `markdown-ts-mode', built into Emacs, and EaaLM already
;; opens .md files in it.  It has the tables, checkboxes, folding and code
;; in its own language that people want from a package, and its keys are:
;;
;;   C-c C-x C-m  hide the markup   C-c C-x C-v  local pictures in the text
;;   C-c C-c      check a box, or align the table
;;   TAB, RET     in a table: the next cell, the next row (a new one after
;;                the last); the table needs a line end after it.  In a
;;                graphical frame: Emacs 31 binds <tab> and <return> there
;;   M-up, M-down move a table's row
;;
;; The preview runs no JavaScript and no server, and fetches nothing from
;; the network: it is pandoc's HTML, drawn by Emacs, with each picture's
;; alt text (C-c C-x C-v shows local pictures in the text when you ask).
;; Raw HTML in a stranger's README is only text there.  An export is
;; pandoc at full power: it fetches the pictures a document has on the web.
;;
;; Needed on the system: pandoc; a TeX distribution to export PDF.  For
;; letters that LaTeX does not know, add --pdf-engine=xelatex -V mainfont=
;; and a font that has them.
;; Optional: marksman, a language server (links between files, headings).
;; Nothing here is personal.

;;; Code:

(use-package markdown-ts-mode
  :ensure nil
  :defer t
  :preface
  (defun eaalm-markdown-page ()
    "Return the page that this buffer's Markdown makes, parsed.
Pandoc's sandbox keeps it from reading any other file."
    (let ((coding-system-for-read 'utf-8)
          (coding-system-for-write 'utf-8)
          (markdown (buffer-string)))
      (with-temp-buffer
        (insert markdown)
        (unless (eql 0 (call-process-region
                        nil nil "pandoc" t t nil "--sandbox" "--to=html"
                        ;; GitHub's, but a checkbox stays the [ ] it is in
                        ;; the text: Emacs draws no form fields.
                        "--from=gfm+yaml_metadata_block-task_lists"))
          (error "pandoc: %s" (string-trim (buffer-string))))
        (libxml-parse-html-region))))
  (defun eaalm-markdown-preview-name ()
    "Return the name of the buffer that previews this one."
    (format "*Preview of %s*" (buffer-name)))
  (defun eaalm-markdown-preview-draw ()
    "Draw this buffer's preview again, if it is in a window.
For `after-save-hook'."
    (when-let* ((window (get-buffer-window (eaalm-markdown-preview-name) t))
                ;; pandoc's complaint in the echo area, and the rest of
                ;; `after-save-hook' runs.
                (page (with-demoted-errors "Preview not drawn: %S"
                        (eaalm-markdown-page)))
                (directory (expand-file-name default-directory)))
      (with-selected-window window
        (let ((inhibit-read-only t)
              (start (window-start))
              ;; No pictures, their alt text: a stranger's README could
              ;; name /dev/zero, or a file on another machine.
              (shr-inhibit-images t))
          (erase-buffer)
          (shr-insert-document
           `(base ((href . ,(concat "file://" directory))) ,page))
          (set-buffer-modified-p nil)
          (goto-char (min start (point-max)))
          (set-window-start nil (point))))))
  (defun eaalm-markdown-preview ()
    "Show this Markdown as a page in another window, until you close it.
It is drawn again each time you save."
    (interactive nil markdown-ts-mode)
    (unless (executable-find "pandoc")
      (user-error "The preview needs pandoc, see https://pandoc.org"))
    (require 'shr)
    (with-current-buffer (get-buffer-create (eaalm-markdown-preview-name))
      (special-mode)
      (display-buffer (current-buffer) '(nil (inhibit-same-window . t))))
    (add-hook 'after-save-hook #'eaalm-markdown-preview-draw nil t)
    (eaalm-markdown-preview-draw))
  (defun eaalm-markdown-export ()
    "Convert this file with pandoc, after you have seen the command.
The extension of the name at its end says to what."
    (interactive nil markdown-ts-mode)
    (let* ((file (file-name-nondirectory
                  (or buffer-file-name (user-error "Save it to a file first"))))
           (compile-command
            (format "pandoc --standalone %s -o %s" (shell-quote-argument file)
                    (shell-quote-argument (file-name-with-extension file "html")))))
      (call-interactively #'compile)))
  :bind (:map markdown-ts-mode-map
         ("C-c C-l" . eaalm-markdown-preview)
         ("C-c C-e" . eaalm-markdown-export)))

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers
               '((markdown-ts-mode) ("marksman" "server"))))

(provide 'init-markdown)
;;; init-markdown.el ends here
