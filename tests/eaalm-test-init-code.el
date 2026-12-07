;;; eaalm-test-init-code.el --- Typing and saving code  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(eaalm-test-configure 'init-code 'prog-mode 'treesit 'c-ts-mode 'python
                      'rust-ts-mode 'go-ts-mode 'lua-ts-mode)
(eaalm-test-define 'init-code 'etags-regen 'semantic/symref/grep)

(ert-deftest init-code-typing-gives-what-the-formatters-write ()
  "The Linux kernel's C, clang-format, rustfmt, gofmt and black, as it is
typed: until its last bracket a file is one parse error, and the modes'
own rules put its lines anywhere."
  (should-not (delq nil (mapcar #'eaalm-test-typing-differs
                                '("linux.c" "pipeline.cpp" "grades.rs"
                                  "server.go" "report.py" "view.lua")))))

(ert-deftest init-code-saving-does-not-change-what-a-program-prints ()
  "Trailing whitespace goes, except in a string, where it is data."
  (eaalm-test-with-directory directory
    (with-current-buffer (find-file-noselect (expand-file-name "a.py" directory))
      (insert "a = 1  \nb = \"\"\"\nkeep  \n\"\"\"  \n\n\n")
      (let ((inhibit-message t))
        (save-buffer))
      (should (equal "a = 1\nb = \"\"\"\nkeep  \n\"\"\"\n" (buffer-string)))
      (kill-buffer))))

(ert-deftest init-code-the-tags-directory-is-the-users-alone ()
  "It holds lines of the source, and it is in the temporary directory,
where anyone may have made one of that name first."
  (eaalm-test-with-directory directory
    (let* ((temporary-file-directory directory)
           (tags (directory-file-name (eaalm-tags-directory))))
      (should (equal #o700 (file-modes tags)))
      (set-file-modes tags #o755)
      (eaalm-tags-directory)
      (should (equal #o700 (file-modes tags)))
      (delete-directory tags)
      (make-symbolic-link directory tags)
      (should-error (eaalm-tags-directory)))))

(defvar semantic-symref-filepattern-alist)

(ert-deftest init-code-references-are-found-in-tree-sitter-modes ()
  "Emacs's search knows the files of python-mode and not those of
python-ts-mode, and M-? was an error in every mode it did not know."
  (require 'semantic/symref/grep)
  (let ((semantic-symref-filepattern-alist
         (copy-sequence semantic-symref-filepattern-alist)))
    (with-temp-buffer
      (python-ts-mode)
      (eaalm-symref-learn-mode)
      (should (member "*.py" (eaalm-symref-patterns 'python-ts-mode))))))

;;; eaalm-test-init-code.el ends here
