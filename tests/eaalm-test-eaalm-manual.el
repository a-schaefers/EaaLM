;;; eaalm-test-eaalm-manual.el --- The manual, read in Emacs  -*- lexical-binding: t; -*-

;;; Commentary:

;; The manual's links are written for GitHub, which Org does not follow
;; by itself: in Emacs, RET on one has to land where GitHub lands.

;;; Code:

(require 'eaalm-helper)
(require 'eaalm-manual)

(ert-deftest eaalm-manual-ret-follows-a-link-as-github-does ()
  "To a heading of another page, to another page, and to a heading of
the same page, all in the reader's window; and F1
puts back the buffer the reader came from, not the page before."
  (eaalm-test-with-directory directory
    (let ((eaalm-manual-directory directory)
          (org-mode-hook (list #'eaalm-manual-setup)))
      (with-temp-file (expand-file-name "a.org" directory)
        (insert "* Start\nSee [[./b.org#the-keys-c-x][the keys]] "
                "and [[#more][more]].\n* More\nText, and [[./b.org][b]].\n"))
      (with-temp-file (expand-file-name "b.org" directory)
        (insert "* Intro\nText.\n* The keys: C-x\nHere.\n"))
      (unwind-protect
          (progn
            (switch-to-buffer (get-buffer-create "*reading*"))
            (eaalm-manual-visit (expand-file-name "a.org" directory))
            (search-forward "[[#more")
            (org-open-at-point)
            (should (looking-at-p "\\* More"))
            (goto-char (point-min))
            (search-forward "[[./b.org")
            (org-open-at-point)
            (should (equal "b.org" (file-name-nondirectory buffer-file-name)))
            (should (looking-at-p "\\* The keys: C-x"))
            (should buffer-read-only)
            ;; A link to a whole page: its top, in the same window.
            (eaalm-manual-visit (expand-file-name "a.org" directory))
            (search-forward "[[./b.org][")
            (org-open-at-point)
            (should (equal "b.org" (file-name-nondirectory buffer-file-name)))
            (should (bobp))
            (should (= 1 (length (window-list))))
            (should buffer-read-only)
            (eaalm-manual)
            (should (equal "*reading*" (buffer-name (window-buffer)))))
        (kill-buffer "*reading*")
        (dolist (name '("a.org" "b.org"))
          (when-let* ((buffer (get-file-buffer (expand-file-name name directory))))
            (kill-buffer buffer)))))))

(ert-deftest eaalm-manual-readme-is-the-index-for-github ()
  "What is the website's alone goes, what is README's alone stays, and the
links start from the top of the repository instead of docs/."
  (should (equal (eaalm-manual-readme "#+TITLE: EaaLM
#+OPTIONS: toc:nil

#+BEGIN_EXPORT html
<header>hero</header>
#+END_EXPORT

#+BEGIN_COMMENT readme
[[file:../images/a.jpg]]
#+END_COMMENT

See [[./quick-start.org#install][Install]] and [[https://example.org][this]].
")
                 "#+TITLE: EaaLM
# Written from docs/index.org by M-x eaalm-manual-write-readme: edit that.

[[file:images/a.jpg]]

See [[./docs/quick-start.org#install][Install]] and [[https://example.org][this]].
")))

;;; eaalm-test-eaalm-manual.el ends here
