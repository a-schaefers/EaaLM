;;; eaalm-test-init-feeds.el --- Pictures in feeds wait  -*- lexical-binding: t; -*-

;;; Commentary:

;; Fetching a picture tells a server who read an entry, and when.

;;; Code:

(require 'eaalm-helper)
(require 'shr)

(declare-function eaalm-elfeed-block-images "init-feeds" ())
(declare-function eaalm-elfeed-toggle-images "init-feeds" ())

(eaalm-test-define 'init-feeds 'elfeed-show)

(ert-deftest init-feeds-pictures-wait-to-be-asked-for ()
  "Pictures are off in each entry, and asking is for this entry only."
  (let ((revert-buffer-function #'ignore)
        (picture "https://example.org/t.png"))
    (with-temp-buffer
      (eaalm-elfeed-block-images)
      (should (shr-image-blocked-p picture))
      (eaalm-elfeed-toggle-images)
      (should-not (shr-image-blocked-p picture))
      ;; Web pictures only: an entry could name /dev/zero.
      (should (shr-image-blocked-p "file:///dev/zero"))
      (eaalm-elfeed-block-images)          ; the next entry
      (should (shr-image-blocked-p picture)))))

;;; eaalm-test-init-feeds.el ends here
