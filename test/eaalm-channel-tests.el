;;; eaalm-channel-tests.el --- Tests for eaalm-channel  -*- lexical-binding: t; -*-

;;; Commentary:

;; What the channels promise, tried on small git repositories in a
;; temporary directory: no network, and nothing of the user's is touched.
;;
;;   emacs -Q --batch -L lib -l ert -l test/eaalm-channel-tests.el \
;;         -f ert-run-tests-batch-and-exit

;;; Code:

(require 'cl-lib)
(require 'ert)
(require 'eaalm-channel)
(require 'eaalm-setup)

(defvar eaalm-test--root nil
  "The temporary directory of the running test.")

(defun eaalm-test--git (directory &rest args)
  "Run git with ARGS in DIRECTORY and return its output, or fail."
  (or (apply #'eaalm-channel--git directory
             "-c" "user.name=t" "-c" "user.email=t@example.com"
             "-c" "commit.gpgsign=false" args)
      (error "Git failed: %S" args)))

(defun eaalm-test--file (name)
  "Return the absolute name of NAME in the test's directory."
  (expand-file-name name eaalm-test--root))

(defun eaalm-test--commit (upstream text)
  "Commit TEXT as the file foo.el of UPSTREAM and return the commit."
  (with-temp-file (expand-file-name "foo.el" upstream)
    (insert text))
  (eaalm-test--git upstream "add" ".")
  (eaalm-test--git upstream "commit" "-q" "-m" text)
  (eaalm-test--git upstream "rev-parse" "HEAD"))

(defun eaalm-test--pin (ref)
  "Write pins that have the package foo at REF."
  (let ((eaalm-pins-file (eaalm-test--file "pins.eld")))
    (eaalm-pins--write '((foo :source "test" :directory "foo"
                              :recipe (:package "foo")))
                       `((foo . ,ref)))))

(defmacro eaalm-test--with-foo (&rest body)
  "Run BODY with the package foo installed, built and two commits old.
UPSTREAM, SOURCE and BUILD are its directories; OLD is the commit
installed and NEW one that only UPSTREAM has."
  (declare (indent 0))
  `(let* ((eaalm-test--root (file-name-as-directory (make-temp-file "eaalm" t)))
          (user-emacs-directory eaalm-test--root)
          (eaalm-pins-file (eaalm-test--file "pins.eld"))
          (eaalm-channel 'stable)
          (inhibit-message t)
          (upstream (eaalm-test--file "upstream/"))
          (source (eaalm-test--file "elpaca/sources/foo/"))
          (build (eaalm-test--file "elpaca/builds/foo/"))
          old new)
     (unwind-protect
         (progn
           (make-directory upstream t)
           (make-directory build t)
           (eaalm-test--git upstream "init" "-q" "-b" "main")
           (setq old (eaalm-test--commit upstream "old"))
           (eaalm-test--git eaalm-test--root "clone" "-q" upstream source)
           (setq new (eaalm-test--commit upstream "new"))
           ,@body)
       (delete-directory eaalm-test--root t))))

(defun eaalm-test--apply ()
  "Apply the pins as a start of Emacs does, and return the warning, if any."
  (let ((warning nil))
    (cl-letf (((symbol-function 'display-warning)
               (lambda (_type message &rest _) (setq warning message))))
      (eaalm-channel--apply (eaalm-channel--pins)))
    warning))

(ert-deftest eaalm-channel-pulling-new-pins-moves-the-package ()
  "Elpaca never moves a package that is built, so EaaLM has to."
  (eaalm-test--with-foo
    (eaalm-test--pin new)
    (should-not (eaalm-test--apply))
    (should (equal new (eaalm-channel--head source)))
    ;; Elpaca builds what has no build.
    (should-not (file-exists-p build))))

(ert-deftest eaalm-channel-restoring-old-pins-rolls-back ()
  "A rollback is the same thing as an update."
  (eaalm-test--with-foo
    (eaalm-test--pin new)
    (eaalm-test--apply)
    (eaalm-test--pin old)
    (should-not (eaalm-test--apply))
    (should (equal old (eaalm-channel--head source)))))

(ert-deftest eaalm-channel-a-package-on-its-pin-keeps-its-build ()
  (eaalm-test--with-foo
    (eaalm-test--pin old)
    (should-not (eaalm-test--apply))
    (should (file-exists-p build))))

(ert-deftest eaalm-channel-applied-pins-are-not-applied-again ()
  "Until the pins change, what the user does to a package stands."
  (eaalm-test--with-foo
    (eaalm-test--pin new)
    (eaalm-test--apply)
    (eaalm-test--git source "checkout" "-q" old)
    (eaalm-test--apply)
    (should (equal old (eaalm-channel--head source)))))

(ert-deftest eaalm-channel-without-the-network-nothing-breaks ()
  "The old build stays, and the next start tries again."
  (eaalm-test--with-foo
    (eaalm-test--pin new)
    (rename-file upstream (eaalm-test--file "gone"))
    (should (string-match-p "foo" (eaalm-test--apply)))
    (should (equal old (eaalm-channel--head source)))
    (should (file-exists-p build))
    (rename-file (eaalm-test--file "gone") (directory-file-name upstream))
    (should-not (eaalm-test--apply))
    (should (equal new (eaalm-channel--head source)))))

(ert-deftest eaalm-channel-the-users-edits-are-never-lost ()
  (eaalm-test--with-foo
    (eaalm-test--pin new)
    (with-temp-file (expand-file-name "foo.el" source)
      (insert "mine"))
    (should (string-match-p "foo" (eaalm-test--apply)))
    (should (file-exists-p build))
    (should (equal "mine" (with-temp-buffer
                            (insert-file-contents (expand-file-name "foo.el" source))
                            (buffer-string))))))

(ert-deftest eaalm-channel-rolling-follows-the-branch-again ()
  "Elpaca cannot update a package that is on no branch.
The branch is as old as the clone, so it must not take foo back."
  (eaalm-test--with-foo
    (eaalm-test--pin new)
    (eaalm-test--apply)
    (let ((eaalm-channel 'rolling))
      (should-not (eaalm-test--apply))
      (should (equal "main" (eaalm-test--git source "branch" "--show-current")))
      (should (equal new (eaalm-channel--head source))))))

(ert-deftest eaalm-channel-a-local-clone-is-never-pinned ()
  "Elpaca would check the pin out in the user's working copy."
  (dolist (repo '("~/repos/foo" "/home/me/foo" "./foo"))
    (should (equal '(:ref nil) (eaalm-channel--spare-clone `(:repo ,repo)))))
  (dolist (repo '("me/foo" "https://example.com/foo.git"
                  ("https://example.com/foo" . "foo")))
    (should-not (eaalm-channel--spare-clone `(:repo ,repo)))))

(ert-deftest eaalm-pins-are-all-or-nothing ()
  "A repository that did not answer must not lose its pin."
  (eaalm-test--with-foo
    (eaalm-test--pin old)
    (should-error (eaalm-test--pin nil))
    (should (equal old (eaalm-channel--ref (car (eaalm-channel--pins)))))))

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

(provide 'eaalm-channel-tests)
;;; eaalm-channel-tests.el ends here
