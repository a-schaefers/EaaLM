;;; early-init.el --- Early Initialization file for Emacs -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Disable package.el as early as possible for elpaca, and make the start
;; fast: no garbage collection and no file name handlers while init runs,
;; both put back once it is over.
;;

;;; Code:

(setq package-enable-at-startup nil)

;;;; Garbage collection

(defvar eaalm-gc-cons-threshold (* 100 1000 1000)
  "The `gc-cons-threshold' Emacs runs with once it has started.
100 MB instead of 800 KB: fewer pauses with the commander's stream and
MCP traffic.  A collection takes as long whatever the threshold, since
it is the live data that is marked, so fewer of them is less time.")

;; None at all while init runs: init makes garbage it does not keep, and
;; collecting it took 0.1 s of a 0.35 s start on the owner's machine.
(setq gc-cons-threshold most-positive-fixnum)

(defun eaalm-startup--collect-garbage ()
  "Put back the runtime `gc-cons-threshold', unless init set its own.
Lowering it collects at once, so this runs when Emacs is first idle,
after the frame is drawn."
  (when (= (default-value 'gc-cons-threshold) most-positive-fixnum)
    (setq-default gc-cons-threshold eaalm-gc-cons-threshold)))

(defun eaalm-startup--collect-garbage-later ()
  "Run `eaalm-startup--collect-garbage' when Emacs is first idle.
For `emacs-startup-hook'."
  (run-with-idle-timer 0 nil #'eaalm-startup--collect-garbage))

(add-hook 'emacs-startup-hook #'eaalm-startup--collect-garbage-later)

(defvar eaalm-startup-gc-backstop-seconds 5
  "Seconds after which garbage collection comes back, idle or not.
A first start installs every package inside `after-init-hook', before
Emacs is ever idle; this timer runs while Elpaca waits for its builds,
so memory does not grow for the whole install.  A normal start is over
long before it fires.")

(run-with-timer eaalm-startup-gc-backstop-seconds nil
                #'eaalm-startup--collect-garbage)

;;;; File name handlers

;; Each `load' and `require' matches every directory of `load-path'
;; against `file-name-handler-alist': without TRAMP's handlers, the
;; packages load in 40% less time.  Compressed and encrypted files keep
;; theirs, for an Emacs whose own Lisp is compressed (.el.gz) and for a
;; ~/.authinfo.gpg read during init.

(defvar eaalm-startup--file-name-handlers
  (default-toplevel-value 'file-name-handler-alist)
  "The value of `file-name-handler-alist' before init trimmed it.")

(set-default-toplevel-value
 'file-name-handler-alist
 (delq nil (mapcar (lambda (handler)
                     (and (memq (cdr handler) '(jka-compr-handler epa-file-handler))
                          handler))
                   eaalm-startup--file-name-handlers)))

(defun eaalm-startup--restore-file-name-handlers ()
  "Put back the file name handlers, keeping those added since the start.
Once only: the second call does nothing."
  (when eaalm-startup--file-name-handlers
    (let ((old eaalm-startup--file-name-handlers)
          (added nil))
      (setq eaalm-startup--file-name-handlers nil)
      (dolist (handler (default-toplevel-value 'file-name-handler-alist))
        (unless (member handler old)
          (push handler added)))
      (set-default-toplevel-value 'file-name-handler-alist
                                  (append (nreverse added) old)))))

;; Last in `after-init-hook', where Elpaca loads the packages.  Before
;; `emacs-startup-hook', since the files on the command line and the
;; commander's buffer open between the two, and may be remote.
(add-hook 'after-init-hook #'eaalm-startup--restore-file-name-handlers 100)

;;; early-init.el ends here
