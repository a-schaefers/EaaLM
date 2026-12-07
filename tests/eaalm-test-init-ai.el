;;; eaalm-test-init-ai.el --- Whose model completes the code  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(defvar eaalm-completion-models)
(defvar eaalm-completion-model)
(defvar eaalm-completion-file)
(declare-function eaalm-complete "init-ai" (arg))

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

;;; eaalm-test-init-ai.el ends here
