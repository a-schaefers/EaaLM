;;; eaalm-test-init-ai.el --- Whose model completes the code  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(defvar eaalm-completion-models)
(defvar eaalm-completion-model)
(defvar eaalm-completion-file)
(defvar python-indent-guess-indent-offset)
(declare-function eaalm-complete "init-ai" (arg))
(declare-function eaalm-completion-clean "init-ai" (completions))
(declare-function eaalm-completion-indent-comment "init-ai" ())

(ert-deftest init-ai-no-code-is-sent-until-a-model-is-named ()
  "EaaLM names no service: M-/ is hippie-expand until the user does.
After that the first model is the default, and `hippie-expand' comes after
the last, so there is always a way to complete without sending code."
  (eaalm-test-define 'init-ai 'minuet)
  (let* ((used nil)
         (eaalm-completion-file (make-temp-name
                                 (expand-file-name "eaalm" temporary-file-directory)))
         (eaalm-completion-model 'unset)
         (eaalm-completion-models nil))
    (cl-letf (((symbol-function 'hippie-expand) (lambda (_) (push 'hippie used)))
              ((symbol-function 'minuet-show-suggestion) (lambda () (push 'model used)))
              ((symbol-function 'eaalm-completion-use)
               (lambda (name) (setq eaalm-completion-model name))))
      (unwind-protect
          (progn
            (eaalm-complete nil)
            (should (equal '(hippie) used))
            (setq eaalm-completion-model 'unset
                  eaalm-completion-models '(("A" :url "https://a.example/v1")
                                            ("B" :url "http://localhost:1/v1")))
            (should (equal '("A" "B" nil "A")
                           (progn (eaalm-complete nil)
                                  (cons eaalm-completion-model
                                        (cl-loop repeat 3
                                                 do (eaalm-complete t)
                                                 collect eaalm-completion-model)))))
            (should (equal '(model hippie) used)))
        (ignore-errors (delete-file eaalm-completion-file))))))

;; Chat models answered M-/ like a chat on 2026-12-10, despite minuet's
;; prompt: fences, backticks, escaped line breaks, a JSON string.  What
;; the model sends is on the left; what reaches the buffer on the right.

(ert-deftest init-ai-a-suggestion-loses-the-markdown-around-its-code ()
  "Fence lines and a lone backtick at either end are markdown, not code.
Backticks that pair inside the code, as in a shell command, stay."
  (eaalm-test-define 'init-ai 'minuet)
  (should (equal '("(defun hello-world ()\n  (message \"hi\"))\n"
                   "(defun hello-world"
                   "print(1)"
                   "echo `date`")
                 (eaalm-completion-clean
                  '("```emacs-lisp\n(defun hello-world ()\n  (message \"hi\"))\n```"
                    "`(defun hello-world`"
                    "print(1)``` \n"
                    "echo `date`")))))

(ert-deftest init-ai-escaped-line-breaks-become-real-outside-strings ()
  "A one-line suggestion with \\n between statements gets real line breaks.
A \\n in a string literal, or Emacs Lisp's ?\\n, is code and stays, and a
suggestion that already has real line breaks is left alone."
  (eaalm-test-define 'init-ai 'minuet)
  (should (equal '("return x\nend"
                   "return x\nend\n"
                   "print(\"a\\nb\")\nprint('c\\nd')"
                   "(insert ?\\n)"
                   "x = 1\ny = \"\\n\" # \\n")
                 (eaalm-completion-clean
                  '("return x\\nend"
                    "```lua\nreturn x\\nend\n```"
                    "print(\"a\\nb\")\\nprint('c\\nd')"
                    "(insert ?\\n)"
                    "x = 1\ny = \"\\n\" # \\n")))))

(ert-deftest init-ai-code-sent-as-a-json-string-is-the-code ()
  "A suggestion that is one JSON string of several lines is that code.
A string of one line is what the code says, such as \"hello\" in a call."
  (eaalm-test-define 'init-ai 'minuet)
  (should (equal '("def f():\n    return \"x\"" "\"hello\"")
                 (eaalm-completion-clean
                  '("\"def f():\\n    return \\\"x\\\"\"" "\"hello\"")))))

(ert-deftest init-ai-the-model-is-told-the-modes-indent-step ()
  "minuet tells the model `tab-width', 8 everywhere, which it copied.
Python indents 4, Emacs Lisp 2, and a buffer that indents with tabs is
told to use tabs."
  (eaalm-test-define 'init-ai 'minuet)
  (cl-letf (((symbol-function 'minuet--wrap-in-comment) #'identity))
    (let ((python-indent-guess-indent-offset nil))
      (should (equal '("indentation: indent each level by 4 spaces"
                       "indentation: indent each level by 2 spaces"
                       "indentation: use \t for a tab")
                     (list (with-temp-buffer
                             (python-mode)
                             (eaalm-completion-indent-comment))
                           (with-temp-buffer
                             (emacs-lisp-mode)
                             (eaalm-completion-indent-comment))
                           (with-temp-buffer
                             (python-mode)
                             (setq-local indent-tabs-mode t)
                             (eaalm-completion-indent-comment))))))))

;;; eaalm-test-init-ai.el ends here
