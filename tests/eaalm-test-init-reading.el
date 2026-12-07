;;; eaalm-test-init-reading.el --- A book asks nobody  -*- lexical-binding: t; -*-

;;; Commentary:

;; An EPUB is HTML from a stranger, drawn the moment it opens.

;;; Code:

(require 'eaalm-helper)
(require 'shr)

(declare-function eaalm-nov-render-html "init-reading" ())

(eaalm-test-define 'init-reading 'nov)

(ert-deftest init-reading-a-book-asks-no-server ()
  "While a chapter is drawn the web is blocked and Tramp opens nothing.
Nov draws the first one before its mode hook runs, so a hook is too late."
  (let (web tramp)
    (cl-letf (((symbol-function 'nov-render-html)
               (lambda ()
                 (setq web (shr-image-blocked-p "https://example.org/t.png")
                       tramp non-essential))))
      (eaalm-nov-render-html))
    (should web)
    (should tramp)))

;;; eaalm-test-init-reading.el ends here
