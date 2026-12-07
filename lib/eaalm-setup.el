;;; eaalm-setup.el --- Questions EaaLM asks on the first start  -*- lexical-binding: t; -*-

;; Copyright (C) 2026 Adam Schaefers

;; Author: Adam Schaefers
;; Keywords: convenience
;; URL: https://github.com/a-schaefers/EaaLM

;; Permission is hereby granted, free of charge, to any person obtaining a copy
;; of this software and associated documentation files (the "Software"), to deal
;; in the Software without restriction, including without limitation the rights
;; to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
;; copies of the Software, and to permit persons to whom the Software is
;; furnished to do so, subject to the following conditions:

;; The above copyright notice and this permission notice shall be included in all
;; copies or substantial portions of the Software.

;; THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
;; IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
;; FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
;; AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
;; LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
;; OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
;; SOFTWARE.

;;; Commentary:

;; The choices a new user makes, asked once, after Emacs is up, in the
;; completion box in the middle of the frame.
;;
;; A question belongs to a variable.  `eaalm-setup-define' registers it
;; and gives the variable the answer saved in `eaalm-setup-file', so the
;; code that cares reads a plain variable.  A variable that already has a
;; value (from ~/.personal.el) is left alone and never asked about.
;;
;; `eaalm-setup-maybe', on `emacs-startup-hook', asks what has no answer
;; yet; `M-x eaalm-setup' changes an answer.  Both offer one restart at the
;; end if the answers need it.  Lisp, and the agent, can answer without the
;; box: (eaalm-setup-answer 'VARIABLE VALUE).

;;; Code:

(require 'seq)
(require 'subr-x)

(defvar vertico-count-format)

(defgroup eaalm-setup nil
  "Questions EaaLM asks on the first start."
  :group 'convenience
  :prefix "eaalm-setup-")

(defcustom eaalm-setup-file (locate-user-emacs-file "eaalm-setup.eld")
  "File the answers are saved in, an alist of (VARIABLE . VALUE)."
  :type 'file)

(defcustom eaalm-setup-delay 1
  "Seconds Emacs must be idle after startup before the first question."
  :type 'number)

(defvar eaalm-setup-questions nil
  "The questions, in the order asked, as (VARIABLE . PLIST).
See `eaalm-setup-define' for PLIST.")

;;;; Answers

(defun eaalm-setup--read ()
  "Return the saved answers, an alist of (VARIABLE . VALUE)."
  (when (file-readable-p eaalm-setup-file)
    (condition-case err
        (with-temp-buffer
          (insert-file-contents eaalm-setup-file)
          (read (current-buffer)))
      (error (display-warning
              'eaalm-setup
              (format "Cannot read %s: %s" eaalm-setup-file
                      (error-message-string err)))
             nil))))

(defun eaalm-setup--write (answers)
  "Save ANSWERS, an alist of (VARIABLE . VALUE)."
  (with-temp-file eaalm-setup-file
    (let ((print-length nil) (print-level nil))
      (insert ";; Your answers to M-x eaalm-setup.  -*- mode: lisp-data -*-\n")
      (pp answers (current-buffer)))))

(defun eaalm-setup--option (variable value)
  "Return VARIABLE's option for VALUE, or nil when VALUE is not one."
  (assq value (plist-get (alist-get variable eaalm-setup-questions) :options)))

(defun eaalm-setup--elsewhere-p (variable)
  "Return t if VARIABLE got its value outside `eaalm-setup-file'."
  (and (symbol-value variable)
       (not (eq (symbol-value variable)
                (alist-get variable (eaalm-setup--read))))))

(defun eaalm-setup-define (variable &rest plist)
  "Register the question that sets VARIABLE, and load its saved answer.
PLIST has:
`:title'     a word or two, the subject.
`:question'  the question, one line.
`:options'   a list of (VALUE LABEL DESCRIPTION); VALUE is a symbol other
             than nil, and the first option is the recommended one.
`:restart'   a function of no arguments, called once the answer is saved:
             it returns a sentence saying what a restart will do, or nil
             when none is needed."
  (if (assq variable eaalm-setup-questions)
      (setcdr (assq variable eaalm-setup-questions) plist)
    (setq eaalm-setup-questions
          (append eaalm-setup-questions (list (cons variable plist)))))
  (let ((answer (alist-get variable (eaalm-setup--read))))
    (when (and (not (symbol-value variable))
               (eaalm-setup--option variable answer))
      (set variable answer))))

(defun eaalm-setup-answer (variable value)
  "Answer VARIABLE's question with VALUE: set it and save it.
Return a sentence saying what a restart will do, or nil when the answer
needs none.  This asks nothing, so any Lisp can call it."
  (unless (eaalm-setup--option variable value)
    (error "Not an answer for %s: %S" variable value))
  (let ((answers (eaalm-setup--read)))
    (setf (alist-get variable answers) value)
    (eaalm-setup--write answers))
  (set variable value)
  (let ((restart (plist-get (alist-get variable eaalm-setup-questions) :restart)))
    (and restart (funcall restart))))

;;;; The box

(defun eaalm-setup--table (options)
  "Return a completion table of OPTIONS, in order, with descriptions.
OPTIONS is as in `eaalm-setup-define'."
  (let* ((labels (mapcar #'cadr options))
         (width (+ 4 (apply #'max (mapcar #'string-width labels))))
         (affixate
          (lambda (candidates)
            (mapcar (lambda (label)
                      (list label "  "
                            (concat
                             (make-string (- width (string-width label)) ?\s)
                             (propertize
                              (or (nth 2 (seq-find (lambda (o) (equal (cadr o) label))
                                                   options))
                                  "")
                              'face 'completions-annotations))))
                    candidates))))
    (lambda (string predicate action)
      (if (eq action 'metadata)
          ;; The category keeps marginalia from guessing one from the
          ;; prompt and replacing the descriptions.
          `(metadata (category . eaalm-setup)
                     (display-sort-function . identity)
                     (cycle-sort-function . identity)
                     (affixation-function . ,affixate))
        (complete-with-action action labels string predicate)))))

(defun eaalm-setup--mark (options current)
  "Return OPTIONS with the one whose value is CURRENT first, and marked."
  (let ((option (and current (assq current options))))
    (if option
        (cons (list current (nth 1 option) (concat "Current. " (nth 2 option)))
              (remq option options))
      options)))

(defun eaalm-setup-ask (title question options)
  "Ask QUESTION under TITLE and return the value of the option picked.
OPTIONS is as in `eaalm-setup-define'; the first is the default.  The
question appears wherever completion does, which in EaaLM is the box in
the middle of the frame.  \\[keyboard-quit] quits."
  (let* ((completion-ignore-case t)
         (prompt (concat (propertize title 'face '(:inherit bold :height 1.3))
                         "\n\n" question "\n\n"
                         (propertize "Up, down, RET" 'face 'shadow) "  "))
         (label (minibuffer-with-setup-hook
                    (lambda () (setq-local vertico-count-format nil))
                  (completing-read prompt (eaalm-setup--table options)
                                   nil t nil nil (cadar options)))))
    (car (seq-find (lambda (o) (equal (cadr o) label)) options))))

;;;; Asking

(defun eaalm-setup-offer-restart (why)
  "Ask whether to restart Emacs now, saying WHY."
  (when (eq 'now (eaalm-setup-ask
                  "Restart Emacs?" why
                  '((now "Restart now" "Emacs asks about unsaved files first.")
                    (later "Later" "It happens the next time Emacs starts."))))
    (restart-emacs)))

(defun eaalm-setup--ask-all (variables)
  "Ask the questions of VARIABLES, one box each, then offer a restart.
Each answer is saved as it is given, so quitting keeps the earlier ones."
  (let ((total (length variables))
        (n 0)
        (why nil))
    (dolist (variable variables)
      (setq n (1+ n))
      (let ((question (alist-get variable eaalm-setup-questions)))
        (push (eaalm-setup-answer
               variable
               (eaalm-setup-ask
                (concat "EaaLM setup: " (plist-get question :title)
                        (if (> total 1) (format " (%d of %d)" n total) ""))
                (plist-get question :question)
                (eaalm-setup--mark (plist-get question :options)
                                   (symbol-value variable))))
              why)))
    (setq why (delq nil (nreverse why)))
    (if why
        (eaalm-setup-offer-restart (string-join why "\n"))
      (message "Setup saved; M-x eaalm-setup changes it"))))

(defun eaalm-setup--unanswered ()
  "Return the variables whose questions have no answer yet."
  (seq-remove #'symbol-value (mapcar #'car eaalm-setup-questions)))

(defun eaalm-setup--pick (variables)
  "Ask which of VARIABLES to change, and return it."
  (if (cdr variables)
      (eaalm-setup-ask
       "EaaLM setup" "What do you want to change?"
       (mapcar (lambda (variable)
                 (let ((option (eaalm-setup--option variable (symbol-value variable))))
                   (list variable
                         (capitalize (plist-get (alist-get variable eaalm-setup-questions)
                                                :title))
                         (format "Now: %s" (if option (nth 1 option) "not chosen")))))
               variables))
    (car variables)))

;;;###autoload
(defun eaalm-setup ()
  "Change an answer to a setup question.
A variable set in ~/.personal.el is left out: that file has the say."
  (interactive)
  (let* ((variables (mapcar #'car eaalm-setup-questions))
         (elsewhere (seq-filter #'eaalm-setup--elsewhere-p variables))
         (here (seq-difference variables elsewhere)))
    (when here
      (eaalm-setup--ask-all (list (eaalm-setup--pick here))))
    (when elsewhere
      (message "Set in your personal file, so not asked: %s"
               (mapconcat #'symbol-name elsewhere ", ")))))

(defun eaalm-setup--start ()
  "Ask the unanswered questions, or wait if a prompt is open."
  (let ((variables (eaalm-setup--unanswered)))
    (cond ((null variables))
          ((active-minibuffer-window)
           (run-with-timer 5 nil #'eaalm-setup--when-idle))
          (t (condition-case nil
                 (eaalm-setup--ask-all variables)
               (quit (message "Setup comes back at the next start, or M-x eaalm-setup")))))))

(defun eaalm-setup--when-idle ()
  "Ask the unanswered questions once Emacs has been idle for a moment."
  (remove-hook 'server-after-make-frame-hook #'eaalm-setup--when-idle)
  (run-with-idle-timer eaalm-setup-delay nil #'eaalm-setup--start))

;;;###autoload
(defun eaalm-setup-maybe ()
  "Ask the questions that have no answer yet, once Emacs is up.
For `emacs-startup-hook'.  A daemon asks in its first client frame."
  (when (and (not noninteractive) (eaalm-setup--unanswered))
    (if (daemonp)
        (add-hook 'server-after-make-frame-hook #'eaalm-setup--when-idle)
      (eaalm-setup--when-idle))))

(provide 'eaalm-setup)
;;; eaalm-setup.el ends here
