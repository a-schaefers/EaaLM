;;; eaalm-test-eaalm-setup.el --- The setup questions  -*- lexical-binding: t; -*-

;;; Commentary:

;; Who may answer a setup question, and what answering does.

;;; Code:

(require 'eaalm-helper)
(require 'eaalm-setup)

(defvar eaalm-test-choice nil
  "A variable with a setup question.")

(defvar eaalm-test-choice-2 nil
  "Another variable with a setup question.")

(ert-deftest eaalm-setup-the-personal-file-wins ()
  "A variable that has a value is neither overwritten nor asked about."
  (let* ((eaalm-setup-file (make-temp-name
                            (expand-file-name "eaalm" temporary-file-directory)))
         (eaalm-setup-questions nil)
         (options '((a "A" "") (b "B" ""))))
    (unwind-protect
        (progn
          (let ((eaalm-test-choice nil))
            (eaalm-setup-define 'eaalm-test-choice :options options)
            (should (equal '(eaalm-test-choice) (eaalm-setup--unanswered)))
            (eaalm-setup-answer 'eaalm-test-choice 'a)
            (should-error (eaalm-setup-answer 'eaalm-test-choice 'c)))
          (let ((eaalm-test-choice nil))
            (eaalm-setup-define 'eaalm-test-choice :options options)
            (should (eq 'a eaalm-test-choice)))
          (let ((eaalm-test-choice 'b))
            (eaalm-setup-define 'eaalm-test-choice :options options)
            (should (eq 'b eaalm-test-choice))
            (should-not (eaalm-setup--unanswered))
            (should (eaalm-setup--elsewhere-p 'eaalm-test-choice))))
      (delete-file eaalm-setup-file))))

(ert-deftest eaalm-setup-answering-from-lisp-asks-nothing ()
  "The agent answers this way; a prompt would leave it waiting."
  (let* ((eaalm-setup-file (make-temp-name
                            (expand-file-name "eaalm" temporary-file-directory)))
         (eaalm-setup-questions nil)
         (eaalm-test-choice nil))
    (unwind-protect
        (cl-letf (((symbol-function 'completing-read)
                   (lambda (&rest _) (error "Asked"))))
          (eaalm-setup-define 'eaalm-test-choice
                              :options '((a "A" "") (b "B" ""))
                              :restart (lambda ()
                                         (and (eq eaalm-test-choice 'b) "Why.")))
          (should-not (eaalm-setup-answer 'eaalm-test-choice 'a))
          (should (equal "Why." (eaalm-setup-answer 'eaalm-test-choice 'b))))
      (delete-file eaalm-setup-file))))

(ert-deftest eaalm-setup-several-answers-offer-one-restart ()
  (let* ((eaalm-setup-file (make-temp-name
                            (expand-file-name "eaalm" temporary-file-directory)))
         (eaalm-setup-questions nil)
         (eaalm-test-choice nil)
         (eaalm-test-choice-2 nil)
         (offers nil))
    (unwind-protect
        (cl-letf (((symbol-function 'eaalm-setup-ask)
                   (lambda (_title _question options) (caar options)))
                  ((symbol-function 'eaalm-setup-offer-restart)
                   (lambda (why) (push why offers))))
          (dolist (variable '(eaalm-test-choice eaalm-test-choice-2))
            (eaalm-setup-define variable :title "t" :question "q"
                                :options '((a "A" ""))
                                :restart (lambda () (symbol-name variable))))
          (eaalm-setup--ask-all (eaalm-setup--unanswered))
          (should (equal '("eaalm-test-choice\neaalm-test-choice-2") offers)))
      (delete-file eaalm-setup-file))))

;;; eaalm-test-eaalm-setup.el ends here
