;;; eaalm-test-init-evil.el --- The leader keys agree with each other  -*- lexical-binding: t; -*-

;;; Commentary:

;; That each key runs a command that exists is checked where the packages
;; are installed, in tests/first-start.el.

;;; Code:

(require 'eaalm-helper)
(defvar my/evil-leader-keys)

(dolist (form (eaalm-test-read "modules/init-evil.el"))
  (when (and (eq (car form) 'use-package) (memq :preface form))
    (eaalm-test-define 'init-evil (cadr form))))

(ert-deftest init-evil-no-leader-key-hides-another ()
  "A key that runs a command cannot also start longer ones: the second
binding would fail, or take the first away.  And every key that starts
others has a name, which is what which-key shows for it."
  (let ((keys (mapcar #'car my/evil-leader-keys)))
    (should (equal keys (delete-dups (copy-sequence keys))))
    (pcase-dolist (`(,key ,target) my/evil-leader-keys)
      (ert-info ((format "SPC %s" key))
        (should (eq (stringp target)
                    (and (seq-some (lambda (other)
                                     (and (not (equal key other))
                                          (string-prefix-p key other)))
                                   keys)
                         t)))
        (when (length> key 1)
          (should (member (substring key 0 1) keys)))))))

;;; eaalm-test-init-evil.el ends here
