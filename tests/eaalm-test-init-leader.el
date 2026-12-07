;;; eaalm-test-init-leader.el --- The M-m menu is the only one  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'which-key)

(ert-deftest init-leader-which-key-is-quiet-everywhere-else ()
  "The menu is for M-m.  Who types C-x C-s or C-c p f knows the key, and a
window that pops up in the middle of it is noise."
  (cl-letf (((symbol-function 'boot-loaded-p) #'ignore)
            ((symbol-function 'which-key-mode) #'ignore))
    (eaalm-test-configure 'init-leader 'leader-keys 'which-key))
  (pcase-dolist (`(,keys ,menu)
                 '(("M-m" t) ("M-m f" t)
                   ("C-x" nil) ("C-x r" nil) ("C-c" nil) ("C-c p" nil)
                   ("C-h" nil) ("M-g" nil) ("M-s" nil) ("C-x M-m" nil)))
    (ert-info (keys)
      (should (eq menu
                  (and (which-key--any-match-p which-key-allow-regexps
                                               (key-description (kbd keys)))
                       t))))))

;;; eaalm-test-init-leader.el ends here
