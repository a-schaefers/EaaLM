;;; eaalm-test-eaalm-channel.el --- What the channels promise  -*- lexical-binding: t; -*-

;;; Commentary:

;; The channels, tried on small git repositories in a temporary directory:
;; no network, and nothing of the user's is touched.

;;; Code:

(require 'eaalm-helper)
(require 'eaalm-channel)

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

(defvar elpaca-sources-directory)
(defvar elpaca-builds-directory)

(ert-deftest eaalm-channel-prune-takes-only-what-nothing-uses ()
  "A module turned off leaves its packages behind; only those go.
What is queued stays, and so do Elpaca itself and a local clone's link,
whose target is the user's working copy."
  (eaalm-test-with-directory directory
    (let ((elpaca-sources-directory (expand-file-name "sources/" directory))
          (elpaca-builds-directory (expand-file-name "builds/" directory)))
      (dolist (dir '("sources/used" "sources/left" "sources/elpaca"
                     "builds/used" "builds/left" "builds/elpaca" "clone"))
        (make-directory (expand-file-name dir directory) t))
      (make-symbolic-link (expand-file-name "clone" directory)
                          (expand-file-name "builds/linked" directory))
      (cl-letf (((symbol-function 'elpaca--queued)
                 (lambda (&optional _) '((used . e))))
                ((symbol-function 'elpaca<-source-dir)
                 (lambda (_) (expand-file-name "sources/used" directory)))
                ((symbol-function 'elpaca<-build-dir)
                 (lambda (_) (expand-file-name "builds/used/" directory))))
        (should (equal (list (expand-file-name "sources/left" directory)
                             (expand-file-name "builds/left" directory))
                       (eaalm-prune--unused)))))))

(defvar boot-project-packages)

(ert-deftest eaalm-channel-your-packages-stay-out-of-eaalms-pins ()
  "pins.eld is EaaLM's: a package lisp.d adds is never written to it.
If it were, the user's checkout would differ from EaaLM's, and the next
update would refuse or conflict.  Their own go to lisp.d/pins.eld."
  (eaalm-test-with-directory directory
    (let ((eaalm-pins-file (expand-file-name "pins.eld" directory))
          (boot-project-packages '(magit dash)))
      (cl-letf (((symbol-function 'elpaca--queued)
                 (lambda (&optional _) '((magit . e) (dash . e) (mine . e))))
                ((symbol-function 'eaalm-pins--directory) (lambda (_) "d"))
                ((symbol-function 'eaalm-pins--recipe) (lambda (_) '(:repo "r"))))
        (should (equal '(dash magit) (mapcar #'car (eaalm-pins--candidates))))
        (should (equal '(mine) (mapcar #'car (eaalm-pins--yours))))))))

(ert-deftest eaalm-channel-a-pin-that-cannot-apply-is-dropped ()
  "A fork has none of the pin's commits, and an unpinned package is the
user's choice to follow upstream: neither gets the pin's commit.  The
package as EaaLM pins it keeps its pin."
  (let ((eaalm-channel--pinned-repos '((magit . "magit/magit")))
        (eaalm-unpinned-packages '(dash)))
    (should-not (eaalm-channel--spare-clone '(:package "magit" :repo "magit/magit")))
    (should (equal '(:ref nil)
                   (eaalm-channel--spare-clone '(:package "magit" :repo "me/magit"))))
    (should (equal '(:ref nil)
                   (eaalm-channel--spare-clone '(:package "dash" :repo "magnars/dash.el"))))
    (should (equal '(:ref nil)
                   (eaalm-channel--spare-clone '(:package "x" :repo "~/repos/x"))))))

(ert-deftest eaalm-channel-your-pins-win-and-the-stamp-stays-without-them ()
  "Your own pin of a package wins over EaaLM's; an unpinned one has none.
With neither, Elpaca reads pins.eld itself and the stamp is the one it
always was, so an update moves nothing that did not change."
  (eaalm-test-with-directory directory
    (let* ((eaalm-pins-file (expand-file-name "pins.eld" directory))
           (eaalm-own-pins-file (expand-file-name "own.eld" directory))
           (eaalm-unpinned-packages nil)
           (eaalm-channel 'stable)
           (pins '((magit :recipe (:ref "aaa")) (dash :recipe (:ref "bbb")))))
      (with-temp-file eaalm-pins-file (prin1 pins (current-buffer)))
      (let ((stamp (eaalm-channel--state)))
        (should (equal eaalm-pins-file (eaalm-channel--lock-file pins)))
        (with-temp-file eaalm-own-pins-file
          (prin1 '((magit :recipe (:ref "ccc"))) (current-buffer)))
        (setq eaalm-unpinned-packages '(dash))
        (should (equal '((magit :recipe (:ref "ccc")))
                       (eaalm-channel--merged-pins pins)))
        (should-not (equal stamp (eaalm-channel--state)))
        (cl-letf (((symbol-function 'locate-user-emacs-file)
                   (lambda (name) (expand-file-name name directory))))
          (should (equal (eaalm-channel--merged-pins pins)
                         (with-temp-buffer
                           (insert-file-contents (eaalm-channel--lock-file pins))
                           (read (current-buffer))))))))))

;;; eaalm-test-eaalm-channel.el ends here
