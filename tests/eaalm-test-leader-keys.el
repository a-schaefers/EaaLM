;;; eaalm-test-leader-keys.el --- The leader keys agree with each other  -*- lexical-binding: t; -*-

;;; Commentary:

;; That each key runs a command that exists is checked where the packages
;; are installed, in tests/first-start.el.

;;; Code:

(require 'eaalm-helper)
(require 'leader-keys (expand-file-name "lib/leader-keys" eaalm-test-root))

(ert-deftest leader-keys-no-key-hides-another ()
  "A key that runs a command cannot also start longer ones: the second
binding would fail, or take the first away.  And every key that starts
others has a name, which is what which-key shows for it."
  (let ((keys (mapcar #'car leader-keys)))
    (should (equal keys (delete-dups (copy-sequence keys))))
    (pcase-dolist (`(,key ,target) leader-keys)
      (ert-info ((format "leader %s" key))
        (should (eq (stringp target)
                    (and (seq-some (lambda (other)
                                     (and (not (equal key other))
                                          (string-prefix-p key other)))
                                   keys)
                         t)))
        (when (length> key 1)
          (should (member (substring key 0 1) keys)))))))

(ert-deftest leader-keys-a-command-that-is-off-leaves-the-menu ()
  "Mail is off with init-comms.  Its key must go, not signal an error."
  (let ((leader-keys '(("a" "apps") ("aw" eww) ("am" no-such-mail-reader))))
    (should (eq (keymap-lookup (leader-keys-map) "a w") #'eww))
    (should-not (keymap-lookup (leader-keys-map) "a m"))))

;;; eaalm-test-leader-keys.el ends here
