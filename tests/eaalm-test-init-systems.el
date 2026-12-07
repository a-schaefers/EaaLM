;;; eaalm-test-init-systems.el --- Assembly for a machine that may not be this one  -*- lexical-binding: t; -*-

;;; Commentary:

;; GNU as has another comment character on each machine.  With the wrong
;; one, a number on ARM (#16) reads as a comment.

;;; Code:

(require 'eaalm-helper)
(require 'asm-mode)
(eaalm-test-define 'init-systems 'asm-mode)

(declare-function eaalm-asm-comment-char "init-systems" ())

(defun eaalm-test--asm-comment (code machine)
  "Return the comment character of CODE, opened on MACHINE, as a string."
  (let ((system-configuration machine))
    (with-temp-buffer
      (insert code)
      (string (eaalm-asm-comment-char)))))

(ert-deftest eaalm-test-asm-comment-follows-the-code ()
  "The code says which machine it is for, whatever this one is."
  (pcase-dolist
      (`(,code ,char)
       '(("main:\n  movl $1, %eax  # one\n" "#")
         ("  .type f, %function\n  add r0, r1, #16  @ sixteen\n" "@")
         ("  push {lr}\n  bx lr\n" "@")
         ("  add x0, x1, #16  // sixteen\n" ";")
         ("  .type f, %function\n  mov w0, #0\n" ";")))
    (dolist (machine '("x86_64-pc-linux-gnu" "aarch64-apple-darwin25"))
      (ert-info ((format "%S on %s" code machine))
        (should (equal char (eaalm-test--asm-comment code machine)))))))

(ert-deftest eaalm-test-asm-comment-in-a-new-file ()
  "An empty file has nothing to go by, so it is for this machine."
  (should (equal "#" (eaalm-test--asm-comment "" "x86_64-pc-linux-gnu")))
  (should (equal ";" (eaalm-test--asm-comment "" "aarch64-apple-darwin25"))))

(provide 'eaalm-test-init-systems)
;;; eaalm-test-init-systems.el ends here
