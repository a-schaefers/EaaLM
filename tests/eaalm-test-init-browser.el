;;; eaalm-test-init-browser.el --- Where links open  -*- lexical-binding: t; -*-

;;; Commentary:

;; A link is a choice between Emacs's browser and the desktop's: the
;; module picks eww, and the user can say no without losing embr.

;;; Code:

(require 'eaalm-helper)
(require 'browse-url)

(defvar eaalm-disabled-defaults)

(ert-deftest init-browser-links-go-to-eww-unless-you-say-no ()
  "With the module, links open in eww; with browse-in-eww off, as before.
The default is the module's own, so it exists only when the module loads."
  (pcase-dolist (`(,disabled ,browser) `((nil eww-browse-url)
                                         ((browse-in-eww) ,browse-url-browser-function)))
    (ert-info ((format "disabled: %s" disabled))
      (let ((eaalm-defaults (copy-sequence eaalm-defaults))
            (eaalm-disabled-defaults disabled)
            (browse-url-browser-function browse-url-browser-function))
        (eaalm-test-configure 'init-browser 'browse-url)
        (should (assq 'browse-in-eww eaalm-defaults))
        (should (eq browser browse-url-browser-function))))))

(provide 'eaalm-test-init-browser)
;;; eaalm-test-init-browser.el ends here
