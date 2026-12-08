;;; eaalm-test-init-leader.el --- The M-m menu is the only one  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(require 'which-key)
(require 'leader-keys)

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

(defvar leader-keys)
(defvar eaalm-leader-map)
(defvar elpaca-after-init-hook)

(ert-deftest init-leader-a-contrib-module-adds-to-the-menu ()
  "The menu is built once init is done, so what loads later is in it.
A contrib module brings its own entries (songs, with init-media), and
the menu of a start without that module has none of them."
  (let ((leader-keys (copy-tree leader-keys))
        (elpaca-after-init-hook nil)
        (map (copy-keymap global-map)))
    (cl-letf (((symbol-function 'boot-loaded-p) #'ignore)
              ((symbol-function 'jellyfin-browse-songs) (lambda () (interactive))))
      (unwind-protect
          (progn
            (use-global-map map)
            (eaalm-test-configure 'init-leader 'leader-keys)
            (eaalm-test-configure 'init-media 'leader-keys)
            (run-hooks 'elpaca-after-init-hook)
            (should (eq #'jellyfin-browse-songs
                        (keymap-lookup eaalm-leader-map "a s"))))
        (use-global-map global-map)))))

;;; eaalm-test-init-leader.el ends here
