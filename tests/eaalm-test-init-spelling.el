;;; eaalm-test-init-spelling.el --- When Jinx may start  -*- lexical-binding: t; -*-

;;; Commentary:

;; Jinx compiles a module in the first buffer it checks, and when it
;; cannot, shows that in a window, in every buffer.

;;; Code:

(require 'eaalm-helper)

(defvar init-spelling-test-started nil
  "Non-nil means that Jinx was turned on.")

(defun init-spelling-test-start (programs &optional enchant compiled)
  "Return the command on \\`M-$' after a start with PROGRAMS on PATH, or nil.
ENCHANT non-nil means that pkg-config finds it, and COMPILED that Jinx's
module is there already.  Set `init-spelling-test-started'."
  (eaalm-test-define 'init-spelling 'jinx)
  (setq init-spelling-test-started nil)
  (let ((map (current-global-map)))
    (unwind-protect
        (eaalm-test-with-programs programs
          (use-global-map (make-sparse-keymap))
          (cl-letf (((symbol-function 'call-process)
                     (lambda (&rest _) (if enchant 0 1)))
                    ((symbol-function 'locate-library)
                     (lambda (&rest _) (and compiled "/jinx-mod.so")))
                    ((symbol-function 'global-jinx-mode)
                     (lambda (&rest _) (setq init-spelling-test-started t))))
            (funcall 'eaalm-spelling-start)
            (global-key-binding (kbd "M-$"))))
      (use-global-map map))))

(ert-deftest init-spelling-nothing-starts-without-enchant ()
  "Nor without a compiler; \\`M-$' is then left to Emacs's `ispell-word'."
  (pcase-dolist (`(,programs ,enchant) '((nil nil)
                                         (("pkg-config" "gcc") nil)
                                         (("pkg-config") t)))
    (should-not (init-spelling-test-start programs enchant))
    (should-not init-spelling-test-started)))

(ert-deftest init-spelling-starts-by-itself-with-enchant ()
  "Once Jinx is compiled, the compiler may go."
  (should (eq 'jinx-correct
              (init-spelling-test-start '("pkg-config" "clang") t)))
  (should init-spelling-test-started)
  (should (eq 'jinx-correct (init-spelling-test-start nil nil t)))
  (should init-spelling-test-started))

;;; eaalm-test-init-spelling.el ends here
