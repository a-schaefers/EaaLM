;;; eaalm-test-eaalm-defaults.el --- Defaults you may switch off  -*- lexical-binding: t; -*-

;;; Commentary:

;; EaaLM's opinionated choices are named, so a user can switch off one
;; without losing the package it belongs to.

;;; Code:

(require 'eaalm-helper)

(defvar eaalm-disabled-defaults)
(defvar eaalm-enabled-defaults)

(ert-deftest eaalm-defaults-switched-off-gives-emacs-its-key-back ()
  "Switching off consult-search leaves C-s to isearch, and consult kept.
The package still loads its other keys: only the choice is undone."
  (pcase-dolist (`(,disabled ,c-s) '((nil consult-line)
                                     ((consult-search) isearch-forward)))
    (ert-info ((format "disabled: %s" disabled))
      (let ((map (copy-keymap global-map))
            (eaalm-disabled-defaults disabled))
        (unwind-protect
            (progn
              (use-global-map map)
              (eaalm-test-configure 'init-completion 'consult)
              (should (eq c-s (keymap-lookup nil "C-s")))
              (should (eq 'eaalm-find-file-rg (keymap-lookup nil "C-c f f"))))
          (use-global-map global-map))))))

(ert-deftest eaalm-defaults-a-misspelled-name-is-said ()
  "A name the code asks about must exist, or the module fails loudly.
A name in the personal file that is no default is only warned about:
the user's Emacs still starts."
  (should-error (eaalm-default-p 'no-such-default))
  (let ((eaalm-disabled-defaults '(electric-pair electrik-pair))
        (warned nil))
    (cl-letf (((symbol-function 'display-warning)
               (lambda (_type message &rest _) (setq warned message))))
      (eaalm-defaults-check))
    (should (string-search "electrik-pair" warned))
    (should-not (string-search "electric-pair," warned)))
  (let ((eaalm-enabled-defaults '(house-style hous-style))
        (warned nil))
    (cl-letf (((symbol-function 'display-warning)
               (lambda (_type message &rest _) (setq warned message))))
      (eaalm-defaults-check))
    (should (string-search "eaalm-enabled-defaults: hous-style" warned))))

(ert-deftest eaalm-defaults-one-marked-off-waits-to-be-switched-on ()
  "A default marked `off' comes on only by name in the enabled list:
switching it off as well, or switching on another, leaves it off."
  (let ((eaalm-defaults '((ours "On unless switched off")
                          (theirs "Off unless switched on" off))))
    (pcase-dolist (`(,enabled ,disabled ,ours ,theirs)
                   '((nil nil t nil)
                     ((ours) (theirs) t nil)
                     ((theirs) (ours) nil t)))
      (let ((eaalm-enabled-defaults enabled)
            (eaalm-disabled-defaults disabled))
        (should (eq ours (eaalm-default-p 'ours)))
        (should (eq theirs (eaalm-default-p 'theirs)))))))

(provide 'eaalm-test-eaalm-defaults)
;;; eaalm-test-eaalm-defaults.el ends here
