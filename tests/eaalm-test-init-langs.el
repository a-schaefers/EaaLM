;;; eaalm-test-init-langs.el --- More languages, typed  -*- lexical-binding: t; -*-

;;; Commentary:

;; The ones whose modes are built in.

;;; Code:

(require 'eaalm-helper)
(eaalm-test-configure 'init-code 'prog-mode 'treesit)
(eaalm-test-configure 'init-langs 'csharp-mode 'java-ts-mode 'sh-script
                      'dockerfile-ts-mode 'ruby-ts-mode 'elixir-ts-mode)

(ert-deftest init-langs-typing-gives-what-the-community-writes ()
  "dotnet format, IntelliJ, RuboCop and mix format, as it is typed."
  (should-not (delq nil (mapcar #'eaalm-test-typing-differs
                                '("Cart.cs" "Cart.java" "deploy.sh" "Dockerfile"
                                  "cart.rb" "cart.ex")))))

(ert-deftest init-langs-a-ruby-string-keeps-its-indentation ()
  "Ruby takes the indentation off a <<~ heredoc again, so it is laid out
with the code.  In a <<- one every space is in the string, and indenting
the file would change what the program prints."
  (let ((text "def query\n  a = <<-SQL\nselect\n    name\n  SQL\nend\n"))
    (eaalm-test-with-directory directory
      (with-current-buffer (find-file-noselect (expand-file-name "a.rb" directory))
        (insert text)
        (indent-region (point-min) (point-max))
        (should (equal text (buffer-string)))
        (set-buffer-modified-p nil)
        (kill-buffer)))))

;;; eaalm-test-init-langs.el ends here
