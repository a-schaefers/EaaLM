;;; init-http.el --- Web APIs from an Org file -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Requests to a web API, written in an Org file and sent from there
;; (Verb).  A heading tagged :verb: is a request, and takes the address
;; and the headers of the headings above it:
;;
;;   * The shop                                                    :verb:
;;   template https://api.example.com/v1
;;   Authorization: Bearer {{(auth-source-pick-first-password :host "api.example.com")}}
;;
;;   ** List the orders
;;   get /orders?page=2
;;
;; The token is in ~/.authinfo, not in the file:
;;
;;   machine api.example.com password ...
;;
;; The keys, in Org buffers:
;;
;;   C-c C-r C-r  send the request at point, and show the answer beside it
;;   C-c C-r C-s  the same, and go there
;;   C-c C-r C-e  the request as a curl command, or for EWW
;;   C-c C-r C-v  set a variable, which {{(verb-var NAME)}} reads
;;   C-c C-r C-k  close all answers
;;
;; C-u before one of the first two shows the request first, to change it.
;; C-c C-r is the key Verb's own manual uses; in Org it was
;; `org-fold-reveal', which is still there by name.
;;
;; What is between {{ and }} is Lisp and runs when the request is sent or
;; exported, so in a file outside `trusted-content' Emacs asks first.

;;; Code:

(use-package verb
  :ensure t
  :defer t
  :preface
  (defun eaalm-verb-ask-trust ()
    "Ask before the Lisp in this file's requests may run.
For `verb-mode-hook': each command of Verb turns the mode on before it
reads a request.  Not in Verb's own buffers, made from a request already
allowed, nor in a file in `trusted-content'.  A buffer without a file,
such as a stranger's file seen through Magit, is asked about."
    (when (and verb-mode
               (with-current-buffer (or (buffer-base-buffer) (current-buffer))
                 (not (or (member (buffer-name)
                                  '("*Edit HTTP Request*" "*Show HTTP Request*"))
                          (trusted-content-p)))))
      (unless (y-or-n-p
               (format "%s is not in trusted-content; let its requests run Lisp? "
                       (buffer-name)))
        (verb-mode -1)
        (user-error "Nothing was sent"))))
  :hook (verb-mode . eaalm-verb-ask-trust))

(use-package org
  :ensure nil
  :defer t
  :config
  (keymap-set org-mode-map "C-c C-r" verb-command-map))

(provide 'init-http)
;;; init-http.el ends here
