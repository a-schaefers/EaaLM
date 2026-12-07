;;; init-forge.el --- issues and pull requests in Magit -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; The issues and pull requests of a GitHub or GitLab repository in Magit
;; (forge): read them, answer, open new ones, check out a pull request's
;; branch, all from the status buffer.  What was fetched stays in a local
;; database (forge-database.sqlite in ~/.emacs.d) and can be read offline.
;;
;;   N           in any Magit buffer: forge's menu
;;   N / a       track this repository; once, before anything else
;;   N f f       fetch what is new; f n and F n do it too
;;   RET         on an issue or pull request in the status buffer: read it
;;   b f         check out a pull request's branch
;;   N c i       open an issue; N c p a pull request
;;
;; Forge loads with Magit, and asks and fetches nothing until you do.
;;
;; Needs an account and an access token; both are yours:
;;
;;   git config --global github.user NAME    (gitlab.user for GitLab)
;;
;; and in ~/.authinfo, where ^forge belongs to the name:
;;
;;   machine api.github.com login NAME^forge password TOKEN
;;   machine gitlab.com login NAME^forge password TOKEN
;;
;; A server of your own goes in `forge-alist'.

;;; Code:

;; An issue or a comment may hold a picture on someone's server, which would
;; tell them who read it and when: none is downloaded.
(use-package forge
  :ensure t
  :after magit
  :preface
  (defun eaalm-forge-no-remote-images ()
    "Download no picture that an issue or a pull request links to."
    (setq-local markdown-remote-image-protocols nil))
  :hook (forge-topic-mode . eaalm-forge-no-remote-images))

(provide 'init-forge)
;;; init-forge.el ends here
