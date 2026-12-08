;;; eaalm-test-init-godot.el --- F9 in Godot's own debugger, and its indentation  -*- lexical-binding: t; -*-

;;; Commentary:

;; gdscript-mode has a debugger of its own, which a running game connects
;; to.  F9 is the core's (init-dap), and asks this module first: its
;; breakpoint while a game is connected, dape's otherwise.

;;; Code:

(require 'eaalm-helper)
(provide 'dape)
(eaalm-test-define 'init-dap 'dape)
(eaalm-test-define 'init-godot 'gdscript-mode)
(eaalm-test-init 'init-godot)

(defvar gdscript-server-clients)
(defvar gdscript-indent-offset)
(declare-function eaalm-debug-breakpoint "init-dap" (&optional clear))
(declare-function eaalm-gdscript-block-after-bracket-column "init-godot" ())

(ert-deftest init-godot-f9-asks-gdscript-modes-debugger-first ()
  "Its breakpoint in a GDScript buffer while a game is connected; dape's
in any other case, which is also what F9 does without this module."
  (pcase-dolist (`(,mode ,game ,debugger)
                 '((gdscript-ts-mode t   gdscript)
                   (gdscript-ts-mode nil dape)
                   (python-ts-mode   t   dape)))
    (let ((gdscript-server-clients (and game '(client)))
          (used nil))
      (cl-letf (((symbol-function 'eaalm-gud-live-p) #'ignore)
                ((symbol-function 'gdscript-debug-toggle-breakpoint)
                 (lambda () (setq used 'gdscript)))
                ((symbol-function 'dape-breakpoint-toggle)
                 (lambda () (interactive) (setq used 'dape))))
        (with-temp-buffer
          (setq major-mode mode)
          (eaalm-debug-breakpoint)))
      (ert-info ((format "%s, game: %s" mode game))
        (should (eq debugger used))))))

(ert-deftest init-godot-a-block-after-a-bracket-is-one-level-in ()
  "A for over a list written on several lines opens its block one level
in from the line that opened the list, not from its closing bracket."
  (let ((gdscript-indent-offset 4))
    (with-temp-buffer
      (insert "func f():\n\tfor item in [\n\t\t1,\n\t]:\n")
      (should (= (+ tab-width 4) (eaalm-gdscript-block-after-bracket-column))))))

;;; eaalm-test-init-godot.el ends here
