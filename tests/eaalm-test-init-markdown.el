;;; eaalm-test-init-markdown.el --- A preview asks no one  -*- lexical-binding: t; -*-

;;; Commentary:

;; Markdown may hold raw HTML, and a README comes from a stranger.  The
;; preview reads no picture, so it can be made to read neither /dev/zero
;; nor a file on another machine.  It is drawn on save, and a save must
;; not fail because pandoc did.

;;; Code:

(require 'eaalm-helper)
(require 'shr)

(declare-function eaalm-markdown-preview-name "init-markdown" ())
(declare-function eaalm-markdown-preview-draw "init-markdown" ())

(eaalm-test-define 'init-markdown 'markdown-ts-mode)

(defun init-markdown-test-draw (page)
  "Draw a preview of a file in /tmp/doc/ from the function PAGE.
Return `shr-inhibit-images' as the drawing saw it, or `never-drawn'."
  (let ((seen 'never-drawn))
    (save-window-excursion
      (with-temp-buffer
        (setq default-directory "/tmp/doc/")
        (set-window-buffer nil (get-buffer-create (eaalm-markdown-preview-name)))
        (cl-letf (((symbol-function 'eaalm-markdown-page) page)
                  ((symbol-function 'shr-insert-document)
                   (lambda (_) (setq seen shr-inhibit-images))))
          (eaalm-markdown-preview-draw))))
    seen))

(ert-deftest init-markdown-preview-reads-no-picture ()
  (should (eq (init-markdown-test-draw (lambda () '(p nil))) t)))

(ert-deftest init-markdown-a-failed-pandoc-lets-the-save-go-on ()
  "The draw is on `after-save-hook': an error would skip the hooks after it."
  (should (eq (let ((inhibit-message t))
                (init-markdown-test-draw (lambda () (error "pandoc: bad YAML"))))
              'never-drawn)))

;;; eaalm-test-init-markdown.el ends here
