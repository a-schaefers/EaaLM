;;; init-elpaca.el --- Elpaca package manager -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; The package channel (stable or rolling), then Elpaca's installer and its use-package support.  Every module after this
;; one can use :ensure.

;;; Code:

;; Where package versions come from.  This has to run before Elpaca loads:
;; on stable it points Elpaca at pins.eld, and after an update of EaaLM it
;; moves the installed packages to the new pins.
;;
;;   M-x eaalm-update          update EaaLM, and on stable the packages
;;   M-x eaalm-pins-latest     maintainers: pin the newest of everything
;;   M-x eaalm-pins-installed  maintainers: pin what is installed here
(use-package eaalm-channel
  :ensure nil
  :load-path "lib"
  :demand t
  :config
  (eaalm-setup-define
   'eaalm-channel
   :title "packages"
   :question "How should your Emacs packages be updated?"
   :options '((stable "Stable"
                      "Recommended. Versions tested together; they update with EaaLM.")
              (rolling "Rolling"
                       "The newest of everything; you update them with Elpaca."))
   :restart #'eaalm-channel-restart)
  (eaalm-channel-prepare))

;; Elpaca's installer, verbatim from its README (version 0.12).  Replace the
;; whole block when upgrading rather than editing it.
(defvar elpaca-installer-version 0.12)
(defvar elpaca-directory (expand-file-name "elpaca/" user-emacs-directory))
(defvar elpaca-builds-directory (expand-file-name "builds/" elpaca-directory))
(defvar elpaca-sources-directory (expand-file-name "sources/" elpaca-directory))
(defvar elpaca-order '(elpaca :repo "https://github.com/progfolio/elpaca.git"
                              :ref nil :depth 1 :inherit ignore
                              :files (:defaults "elpaca-test.el" (:exclude "extensions"))
                              :build (:not elpaca-activate)))
(let* ((repo  (expand-file-name "elpaca/" elpaca-sources-directory))
       (build (expand-file-name "elpaca/" elpaca-builds-directory))
       (order (cdr elpaca-order))
       (default-directory repo))
  (add-to-list 'load-path (if (file-exists-p build) build repo))
  (unless (file-exists-p repo)
    (make-directory repo t)
    (when (<= emacs-major-version 28) (require 'subr-x))
    (condition-case-unless-debug err
        (if-let* ((buffer (pop-to-buffer-same-window "*elpaca-bootstrap*"))
                  ((zerop (apply #'call-process `("git" nil ,buffer t "clone"
                                                  ,@(when-let* ((depth (plist-get order :depth)))
                                                      (list (format "--depth=%d" depth) "--no-single-branch"))
                                                  ,(plist-get order :repo) ,repo))))
                  ((zerop (call-process "git" nil buffer t "checkout"
                                        (or (plist-get order :ref) "--"))))
                  (emacs (concat invocation-directory invocation-name))
                  ((zerop (call-process emacs nil buffer nil "-Q" "-L" "." "--batch"
                                        "--eval" "(byte-recompile-directory \".\" 0 'force)")))
                  ((require 'elpaca))
                  ((elpaca-generate-autoloads "elpaca" repo)))
            (progn (message "%s" (buffer-string)) (kill-buffer buffer))
          (error "%s" (with-current-buffer buffer (buffer-string))))
      ((error) (warn "%s" err) (delete-directory repo 'recursive))))
  (unless (require 'elpaca-autoloads nil t)
    (require 'elpaca)
    (elpaca-generate-autoloads "elpaca" repo)
    (let ((load-source-file-function nil)) (load "./elpaca-autoloads"))))
(add-hook 'after-init-hook #'elpaca-process-queues)
(elpaca `(,@elpaca-order))

;; A package that is already queued, as another's dependency or by an
;; earlier module, is that package: Elpaca warns and returns the warning
;; instead, and the `use-package' form that asked for it fails.  So two
;; optional modules may want the same package, in either order.
(defun eaalm-elpaca-enqueue-once (enqueue order &optional queue)
  "Call ENQUEUE with ORDER and QUEUE, unless ORDER's package is queued.
Return the queued package, as `elpaca--enqueue' says it does."
  (or (and (not after-init-time)
           (elpaca-get (elpaca--first order)))
      (funcall enqueue order queue)))
(advice-add 'elpaca--enqueue :around #'eaalm-elpaca-enqueue-once)

;; A package in `boot-disabled-packages' is not installed: a form that
;; would install it expands to nothing, so Elpaca never hears of it.  One
;; that a package you use needs is still installed, as its dependency.
;; A form of the user's own, in lisp.d, is not skipped: it may install
;; their replacement for the package.
(defun eaalm-elpaca-skip-disabled (handler name keyword ensure rest state)
  "Call HANDLER on NAME's `:ensure', unless that installs a disabled package.
For a NAME in `boot-disabled-packages' whose form installs it (ENSURE is
non-nil), a module's form expands to nothing (`boot-package-disabled-p').  KEYWORD, REST and STATE are
passed on, as `use-package' handlers take them."
  (unless (and ensure (boot-package-disabled-p name))
    (funcall handler name keyword ensure rest state)))
(advice-add 'elpaca-use-package--handler :around #'eaalm-elpaca-skip-disabled)

;; Let use-package's :ensure go through Elpaca.
(elpaca elpaca-use-package
  (elpaca-use-package-mode))

;; Not part of Elpaca's installer, and deliberate: at the end of init, block
;; until everything queued is installed and loaded.  This fixed real startup
;; races in this config; keep it.
(add-hook 'after-init-hook #'elpaca-wait)

(provide 'init-elpaca)
;;; init-elpaca.el ends here
