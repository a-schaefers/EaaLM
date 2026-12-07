;;; eaalm-test-init-sandbox.el --- What is in a sandboxed Emacs  -*- lexical-binding: t; -*-

;;; Commentary:

;; A profile is an Emacs in a sandbox, for an agent that must not have
;; the user's account.  Its init is public code in profiles/NAME/, and
;; the launcher binds it in read-only.

;;; Code:

(require 'eaalm-helper)

(defvar emacs-os-mcp-profiles)

(ert-deftest init-sandbox-your-profiles-win ()
  "The module sets browse up, which needs nothing personal, and no more.
A profile of the personal file stays as it is, also one called browse."
  (let ((emacs-os-mcp-profiles '(("mail" :network none))))
    (eaalm-test-configure 'init-sandbox 'emacs-os-mcp-profile)
    (should (equal '("mail" "browse") (mapcar #'car emacs-os-mcp-profiles)))
    (should (eq 'open (plist-get (cdr (assoc "browse" emacs-os-mcp-profiles))
                                 :network))))
  (let ((emacs-os-mcp-profiles '(("browse" :init-directory "~/mine/"))))
    (eaalm-test-configure 'init-sandbox 'emacs-os-mcp-profile)
    (should (equal '(("browse" :init-directory "~/mine/"))
                   emacs-os-mcp-profiles))))

(defun eaalm-test--profile-after-init (profile home)
  "Load PROFILE's init in an Emacs whose home is HOME; return what it left.
The value is a plist: `:instructions', `:server', `:directory' (its
`user-emacs-directory') and `:loaded', the files it loaded."
  (let ((directory (expand-file-name (concat "profiles/" profile "/")
                                     eaalm-test-root))
        (process-environment (cons (concat "HOME=" home) process-environment)))
    (with-temp-buffer
      (call-process
       (expand-file-name invocation-name invocation-directory) nil '(t nil) nil
       "-Q" "--batch" (concat "--init-directory=" directory)
       "-l" (expand-file-name "early-init.el" directory)
       "-l" (expand-file-name "init.el" directory)
       "--eval"
       (prin1-to-string
        '(prin1 (list :instructions (bound-and-true-p
                                     emacs-os-mcp-profile-instructions)
                      :server (or (featurep 'server)
                                  (bound-and-true-p server-process))
                      :directory user-emacs-directory
                      :loaded (delq nil (mapcar #'car load-history))))))
      (goto-char (point-min))
      (read (current-buffer)))))

(ert-deftest init-sandbox-a-profile-brings-nothing-of-yours ()
  "The launcher starts the server, after the init, so an init starts none.
It loads no file of the user's: the sandbox has none, and an init that
asked for one would break there.  It tells the agent where it is.  And
it writes nowhere in its own directory, which is bound in read-only."
  (dolist (profile (directory-files (expand-file-name "profiles" eaalm-test-root)
                                    nil "\\`[^.]"))
    (ert-info (profile)
      (eaalm-test-with-directory home
        ;; If the init went looking, it would find these.
        (write-region "(error \"loaded\")" nil
                      (expand-file-name ".personal.el" home) nil 'silent)
        (let* ((left (eaalm-test--profile-after-init profile home))
               (directory (expand-file-name (concat "profiles/" profile "/")
                                            eaalm-test-root)))
          (should (stringp (plist-get left :instructions)))
          (should (string-search "sandbox" (plist-get left :instructions)))
          (should-not (plist-get left :server))
          (should-not (file-in-directory-p (plist-get left :directory)
                                           directory))
          (dolist (file (plist-get left :loaded))
            (ert-info (file)
              (should (or (file-in-directory-p file directory)
                          (file-in-directory-p file lisp-directory))))))))))

;;; eaalm-test-init-sandbox.el ends here
