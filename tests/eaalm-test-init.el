;;; eaalm-test-init.el --- What init.el promises about loading  -*- lexical-binding: t; -*-

;;; Commentary:

;; A configuration that does not start is worse than none, so most of
;; init.el is about what happens when something in it is broken, and
;; about who decides what loads.

;;; Code:

(require 'eaalm-helper)

(defvar boot-log)
(defvar boot-skipped)
(defvar boot-lisp-directory)
(defvar boot-user-file)
(defvar boot-user-template)
(defvar boot-modules-directory)
(defvar boot-contrib-directory)
(defvar boot-disabled-modules)
(defvar boot-enabled-modules)
(defvar boot-disabled-packages)
(defvar boot-contrib-directories)
(defvar boot-module-requires)
(defvar boot-module-groups)
(defvar boot--handles)
(defvar boot--hinted)
(defvar boot--lisp-d-flag)

;; Its definitions only: the rest of init.el starts the configuration.
(dolist (form (eaalm-test-read "init.el"))
  (when (memq (car form) '(defvar defun defmacro))
    (eval form t)))

(defvar eaalm-test-trace nil
  "What the files a test loads say about themselves, newest first.")

(defmacro eaalm-test--with-config (files &rest body)
  "Run BODY with a configuration made of FILES, an alist (NAME . TEXT).
It is in a temporary directory, with modules/ and lisp.d/ in it."
  (declare (indent 1))
  `(let* ((root (file-name-as-directory (make-temp-file "eaalm" t)))
          (boot-modules-directory (expand-file-name "modules/" root))
          (boot-contrib-directory (expand-file-name "contrib/" root))
          (boot-contrib-directories nil)
          (boot-module-requires nil)
          (boot-module-groups nil)
          (boot--handles 'unread)
          (boot--hinted nil)
          (boot-lisp-directory (expand-file-name "lisp.d/" root))
          (boot-user-file (expand-file-name "user.el" boot-lisp-directory))
          (boot-user-template (expand-file-name "user-defaults.el" root))
          (boot-log nil)
          (boot-skipped nil)
          (eaalm-test-trace nil)
          (inhibit-message t))
     (unwind-protect
         (cl-letf (((symbol-function 'display-warning) #'ignore))
           (pcase-dolist (`(,name . ,text) ,files)
             (eaalm-test--write (expand-file-name name root) text))
           ,@body)
       (delete-directory root t))))

(defun eaalm-test--write (file text)
  "Write TEXT to FILE, making its directory."
  (make-directory (file-name-directory file) t)
  (write-region text nil file nil 'silent))

(ert-deftest eaalm-init-a-broken-module-does-not-stop-the-others ()
  "Emacs has to start, or nobody can fix the module with it."
  (eaalm-test--with-config
      '(("modules/eaalm-t-a.el" . "(error \"Broken\")")
        ("modules/eaalm-t-b.el" . "(push 'b eaalm-test-trace)
                                   (provide 'eaalm-t-b)"))
    (boot eaalm-t-a eaalm-t-b)
    (should (equal '(b) eaalm-test-trace))
    (should (equal '(error "Broken") (nth 2 (assq 'eaalm-t-a boot-log))))
    (should-not (boot-loaded-p 'eaalm-t-a))
    (should (boot-loaded-p 'eaalm-t-b))))

(ert-deftest eaalm-init-who-decides-what-loads ()
  "Turning a module off always wins; an optional one has to be asked for."
  (pcase-dolist
      (`(,module ,disabled ,enabled ,wanted)
       '((init-web  ()          ()          t)
         (init-web  (init-web)  ()          nil)
         (init-evil ()          ()          nil)
         (init-evil ()          (init-evil) t)
         (init-evil (init-evil) (init-evil) nil)))
    (let ((boot-disabled-modules disabled)
          (boot-enabled-modules enabled))
      (ert-info ((format "%s, off: %s, on: %s" module disabled enabled))
        (should (eq wanted (boot-wanted-p module)))))))

(ert-deftest eaalm-init-contrib-loads-when-asked-for-by-name ()
  "Nothing in contrib/ loads by being there, and the order is the user's.
A name that is no module is worth a warning: silence would look like a
module that does not work."
  (eaalm-test--with-config
      '(("modules/eaalm-t-core.el" . "(push 'core eaalm-test-trace)")
        ("contrib/eaalm-t-c1.el" . "(push 'c1 eaalm-test-trace) (provide 'eaalm-t-c1)")
        ("contrib/eaalm-t-c2.el" . "(push 'c2 eaalm-test-trace) (provide 'eaalm-t-c2)")
        ("contrib/eaalm-t-c3.el" . "(push 'c3 eaalm-test-trace) (provide 'eaalm-t-c3)"))
    (let* ((boot-enabled-modules '(eaalm-t-c3 eaalm-t-core eaalm-t-typo eaalm-t-c1))
           (warned nil))
      (cl-letf (((symbol-function 'display-warning)
                 (lambda (type text &rest _)
                   (when (eq type 'boot) (push text warned)))))
        (boot-contrib))
      (should (equal '(c3 c1) (reverse eaalm-test-trace)))
      (should (length= warned 1))
      (should (string-search "eaalm-t-typo" (car warned))))))

(ert-deftest eaalm-init-a-group-is-a-name-for-its-modules ()
  "A module that was split keeps its name: in `boot-enabled-modules' it
enables every part, and each loads and is logged on its own, as if
named one by one.  A part named alone loads alone."
  (eaalm-test--with-config
      '(("contrib/eaalm-t-tf.el" . "(push 'tf eaalm-test-trace) (provide 'eaalm-t-tf)")
        ("contrib/eaalm-t-nix.el" . "(push 'nix eaalm-test-trace) (provide 'eaalm-t-nix)")
        ("contrib/eaalm-t-just.el" . "(push 'just eaalm-test-trace) (provide 'eaalm-t-just)"))
    (let ((boot-module-groups '((eaalm-t-ops eaalm-t-tf eaalm-t-nix eaalm-t-just)))
          (warned nil))
      (cl-letf (((symbol-function 'display-warning)
                 (lambda (type text &rest _)
                   (when (eq type 'boot) (push text warned)))))
        (let ((boot-enabled-modules '(eaalm-t-nix)))
          (boot-contrib))
        (should (equal '(nix) eaalm-test-trace))
        (setq features (delq 'eaalm-t-nix features)
              eaalm-test-trace nil
              boot-log nil)
        (let ((boot-enabled-modules '(eaalm-t-just eaalm-t-ops)))
          (boot-contrib)))
      (should (equal '(just tf nix) (reverse eaalm-test-trace)))
      (should (equal '(eaalm-t-just eaalm-t-tf eaalm-t-nix) (mapcar #'car boot-log)))
      (should-not warned))))

(ert-deftest eaalm-init-a-contrib-module-says-what-files-it-handles ()
  "A header line each, read as written in the file, so a regexp needs no
second backslash.  A module without one handles nothing."
  (eaalm-test--with-config
      '(("contrib/init-eaalm-t-ops.el" . ";;; init-eaalm-t-ops.el --- Ops
;; Requires: init-comms
;; Handles: \\.tf\\'
;; Handles: \\(?:\\`\\|/\\)justfile\\'

;;; Commentary:
;; Handles: what a later comment says is no header
")
        ("contrib/init-eaalm-t-org.el" . ";;; init-eaalm-t-org.el --- Org\n"))
    (should (equal '("\\.tf\\'" "\\(?:\\`\\|/\\)justfile\\'")
                   (boot--module-handles 'init-eaalm-t-ops)))
    (should-not (boot--module-handles 'init-eaalm-t-org))))

(ert-deftest eaalm-init-a-file-names-the-contrib-module-that-is-off ()
  "Once a module, and only while it is off: enabled by name or by its
group, or loaded, it says nothing."
  (eaalm-test--with-config
      '(("contrib/init-eaalm-t-tf.el" . ";; Handles: \\.tf\\'\n")
        ("contrib/init-eaalm-t-nix.el" . ";; Handles: \\.nix\\'\n"))
    (let ((said nil))
      (cl-letf (((symbol-function 'message)
                 (lambda (format &rest args)
                   (push (apply #'format-message format args) said))))
        (pcase-dolist (`(,file ,enabled ,hint)
                       '(("/p/main.tf" (init-eaalm-t-ops) nil)
                         ("/p/main.c"  ()                 nil)
                         ("/p/main.tf" ()                 init-eaalm-t-tf)
                         ("/p/vars.tf" ()                 nil)
                         ("/p/x.nix"   (init-eaalm-t-nix) nil)
                         ("/p/x.nix"   ()                 init-eaalm-t-nix)))
          (let ((boot-enabled-modules enabled)
                (boot-module-groups '((init-eaalm-t-ops init-eaalm-t-tf)))
                (count (length said)))
            (with-temp-buffer
              (setq buffer-file-name file)
              (boot-contrib-hint)
              (setq buffer-file-name nil))
            (ert-info ((format "%s, enabled: %s" file enabled))
              (should (equal (and hint (list hint))
                             (and (length> said count)
                                  (list (intern (car (split-string (car said)))))))))))
        (should (equal "init-eaalm-t-tf handles .tf files: add it to boot-enabled-modules"
                       (car (last said))))))))

(ert-deftest eaalm-init-a-module-without-what-it-needs-is-skipped ()
  "A module that calls into one the user turned off would fail at its
first use, far from the cause; skipped at start, it says why.  It names
what it needs in its header, or `boot-module-requires' does.  A module
of the user's own directory loads like contrib."
  (eaalm-test--with-config
      '(("modules/eaalm-t-core.el" . "(provide 'eaalm-t-core)")
        ("contrib/eaalm-t-mail.el" . ";; Requires: eaalm-t-core
(push 'mail eaalm-test-trace) (provide 'eaalm-t-mail)")
        ("contrib/eaalm-t-news.el" . "(push 'news eaalm-test-trace) (provide 'eaalm-t-news)")
        ("mine/eaalm-t-mine.el" . "(push 'mine eaalm-test-trace) (provide 'eaalm-t-mine)"))
    (let ((boot-contrib-directories (list (expand-file-name "mine/" root)))
          (boot-module-requires '((eaalm-t-news eaalm-t-core)))
          (boot-enabled-modules '(eaalm-t-mail eaalm-t-news eaalm-t-mine))
          (boot-disabled-modules '(eaalm-t-core))
          (warned nil))
      (cl-letf (((symbol-function 'display-warning)
                 (lambda (type text &rest _)
                   (when (eq type 'boot) (push text warned)))))
        (boot eaalm-t-core)
        (boot-contrib))
      (should (equal '(mine) eaalm-test-trace))
      (should (equal '(eaalm-t-core eaalm-t-mail eaalm-t-news) boot-skipped))
      (should (length= warned 2))
      (should (string-search "needs eaalm-t-core" (car warned)))
      ;; With the module it needs on, both load.
      (setq eaalm-test-trace nil boot-skipped nil boot-log nil boot-disabled-modules nil
            boot-enabled-modules '(eaalm-t-mail eaalm-t-news))
      (boot eaalm-t-core)
      (boot-contrib)
      (should (equal '(news mail) eaalm-test-trace)))))

(ert-deftest eaalm-init-a-disabled-package-does-nothing ()
  "Not even its `:init', which runs whether or not the package loads.
A form with an `:if' of its own has decided for itself, and so has the
user's own form in lisp.d: that is how a package is replaced."
  (let ((use-package-defaults use-package-defaults)
        (boot-disabled-packages '(eaalm-t-off eaalm-t-own))
        (eaalm-test-trace nil))
    (boot-disable-packages)
    (eval '(progn
             (use-package eaalm-t-off :defer t
               :init (push 'off eaalm-test-trace))
             (use-package eaalm-t-on :defer t
               :init (push 'on eaalm-test-trace))
             (use-package eaalm-t-own :defer t :if t
               :init (push 'own eaalm-test-trace)))
          t)
    (should (equal '(own on) eaalm-test-trace))
    ;; In lisp.d a form of the same name is the user's replacement.
    (let ((boot--lisp-d-flag t))
      (eval '(use-package eaalm-t-off :defer t
               :init (push 'mine eaalm-test-trace))
            t))
    (should (equal '(mine own on) eaalm-test-trace))))

(ert-deftest eaalm-init-the-user-file-is-written-once ()
  "It starts as a copy of the template and is the user's from then on."
  (eaalm-test--with-config
      '(("user-defaults.el" . "(push 'template eaalm-test-trace)")
        ("lisp.d/a.el" . "(push 'a eaalm-test-trace)")
        ("lisp.d/z.el" . "(error \"Broken\")"))
    (boot-lisp)
    (should (equal '(template a) eaalm-test-trace))
    (should (equal '(lisp.d/a lisp.d/user lisp.d/z) (mapcar #'car boot-log)))
    (eaalm-test--write boot-user-file "(push 'mine eaalm-test-trace)")
    (boot-lisp)
    (should (eq 'mine (car eaalm-test-trace)))))

(ert-deftest eaalm-init-a-reload-replaces-a-config-still-waiting ()
  "An edited `:config' must not run in its old and its new version."
  (eaalm-test--with-config
      '(("eaalm-t-pkg.el" . "(provide 'eaalm-t-pkg)")
        ("modules/eaalm-t-m.el"
         . "(use-package eaalm-t-pkg :defer t
              :config (push 'old eaalm-test-trace))
            (provide 'eaalm-t-m)"))
    (let ((load-path (cons root load-path)))
      (boot eaalm-t-m)
      (eaalm-test--write (expand-file-name "eaalm-t-m.el" boot-modules-directory)
                         "(use-package eaalm-t-pkg :defer t
                            :config (push 'new eaalm-test-trace))")
      (boot-reload 'eaalm-t-m)
      (require 'eaalm-t-pkg)
      (should (equal '(new) eaalm-test-trace)))))

(defvar eaalm-t-setting)

(ert-deftest eaalm-init-a-failed-reload-leaves-no-variable-void ()
  "Reloading clears a module's variables first, so that a new value counts.
When the new version fails, the running Emacs goes on with the old."
  (eaalm-test--with-config
      '(("modules/eaalm-t-v.el" . "(defvar eaalm-t-setting 1)
                                   (provide 'eaalm-t-v)"))
    (let ((file (expand-file-name "eaalm-t-v.el" boot-modules-directory)))
      (boot eaalm-t-v)
      (eaalm-test--write file "(defvar eaalm-t-setting 2)")
      (boot-reload 'eaalm-t-v)
      (should (equal 2 (symbol-value 'eaalm-t-setting)))
      (eaalm-test--write file "(error \"Broken\") (defvar eaalm-t-setting 3)")
      (should-error (boot-reload 'eaalm-t-v))
      (should (equal 2 (symbol-value 'eaalm-t-setting))))))

;;; eaalm-test-init.el ends here
