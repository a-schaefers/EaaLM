;;; eaalm-test-mail-fetch.el --- Fetching mail with outside programs  -*- lexical-binding: t; -*-

;;; Commentary:

;; A fetch is a chain of programs (mbsync, then notmuch new).  Indexing
;; after a failed fetch would hide the failure, and two fetches at once
;; would fight over the same mail.

;;; Code:

(require 'eaalm-helper)
(require 'mail-fetch)

(defun eaalm-test-mail-fetch-wait ()
  "Wait until no fetch runs, for at most ten seconds."
  (with-timeout (10 (error "The fetch did not end"))
    (while (mail-fetch--running-p)
      (accept-process-output nil 0.05))))

(ert-deftest mail-fetch-stops-at-the-first-program-that-fails ()
  "The programs run in order; one that fails stops the rest.
A second fetch does not start while the first runs."
  (eaalm-test-with-directory root
    (let* ((log (expand-file-name "log" root))
           (step (lambda (word)
                   (list "sh" "-c" (format "sleep 0.2; echo %s >> %s" word log))))
           (mail-fetch-commands (list (funcall step "fetch")
                                      '("false")
                                      (funcall step "index")))
           (inhibit-message t))
      (when (get-buffer mail-fetch--buffer-name)
        (kill-buffer mail-fetch--buffer-name))
      (mail-fetch)
      (mail-fetch)
      (eaalm-test-mail-fetch-wait)
      (should (equal "fetch\n" (with-temp-buffer
                                 (insert-file-contents log)
                                 (buffer-string))))
      ;; A program that is not there fails the same way.
      (let ((mail-fetch-commands '(("eaalm-no-such-program") ("true"))))
        (mail-fetch)
        (eaalm-test-mail-fetch-wait)
        (should (with-current-buffer mail-fetch--buffer-name
                  (string-search "eaalm-no-such-program" (buffer-string))))))))

(ert-deftest mail-fetch-is-done-only-when-every-program-succeeded ()
  "What runs after a fetch (the unread count, a refresh) would show stale
mail as new if it ran after a failed one."
  (let ((done 0)
        (inhibit-message t))
    (let ((mail-fetch-done-hook (list (lambda () (setq done (1+ done))))))
      (let ((mail-fetch-commands '(("true") ("false"))))
        (mail-fetch)
        (eaalm-test-mail-fetch-wait))
      (should (= done 0))
      (let ((mail-fetch-commands '(("true") ("true"))))
        (mail-fetch)
        (eaalm-test-mail-fetch-wait))
      (should (= done 1)))))

;;; eaalm-test-mail-fetch.el ends here
