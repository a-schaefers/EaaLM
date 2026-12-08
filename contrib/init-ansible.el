;;; init-ansible.el --- Ansible -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Ansible's files stay YAML (yaml-ts-mode, init-web).  In an Ansible
;; project, one with an ansible.cfg, a roles directory or the like, they
;; get Ansible's language server in place of the YAML one, and its manual:
;;
;;   C-c C-d m  the documentation of the module at point, from ansible-doc
;;
;; Nothing has to be installed.  Used when on PATH: ansible-language-server
;; (with ansible-lint), and ansible-doc, which comes with Ansible.  Nothing
;; is personal.

;;; Code:

;; One server has a project's YAML, not one per kind of file: two would
;; fight over a buffer.  So the project decides which.
(use-package yaml-ts-mode
  :ensure nil
  :defer t
  :preface
  (defvar eglot-autostart-servers)
  (defvar eaalm-ansible-project-files
    '("ansible.cfg" ".ansible-lint" "galaxy.yml" "roles" "tasks/main.yml")
    "Files and directories that only an Ansible project has.")
  (defun eaalm-ansible-project-p ()
    "Return t if this buffer's file is in an Ansible project."
    (and buffer-file-name
         (locate-dominating-file
          buffer-file-name
          (lambda (directory)
            (and (file-directory-p directory)
                 (seq-some (lambda (file)
                             (file-exists-p (expand-file-name file directory)))
                           eaalm-ansible-project-files))))
         t))
  (defun eaalm-ansible-doc-at-point ()
    "Show the documentation of the Ansible module at point.
A project can bring plugins that ansible-doc loads, so outside
`trusted-content' it runs elsewhere and knows only what is installed."
    (interactive)
    (unless (executable-find "ansible-doc")
      (user-error "No ansible-doc on PATH: it comes with Ansible"))
    (let ((name (or (eaalm-dotted-name-at-point) (user-error "No module at point")))
          (default-directory (if (trusted-content-p) default-directory "/")))
      (eaalm-show-doc-command (concat "ansible-doc " name)
                              "env" "ANSIBLE_NOCOLOR=1" "ansible-doc" name)))
  (defvar-keymap eaalm-ansible-mode-map
    :doc "Keymap for `eaalm-ansible-mode'."
    "C-c C-d m" #'eaalm-ansible-doc-at-point)
  (define-minor-mode eaalm-ansible-mode
    "Ansible's language server and manual, for YAML in an Ansible project."
    :lighter " Ansible"
    (kill-local-variable 'eglot-autostart-servers)
    (when (and eaalm-ansible-mode (boundp 'eglot-autostart-servers))
      (setq-local eglot-autostart-servers
                  (cons '((yaml-ts-mode yaml-mode) ; the modes of Eglot's own entry
                          ("ansible-language-server" "--stdio")
                          ("yaml-language-server" "--stdio"))
                        eglot-autostart-servers))))
  (defun eaalm-ansible-mode-maybe ()
    "Turn on `eaalm-ansible-mode' in an Ansible project."
    (when (eaalm-ansible-project-p)
      (eaalm-ansible-mode 1)))
  :hook (yaml-ts-mode . eaalm-ansible-mode-maybe))

(provide 'init-ansible)
;;; init-ansible.el ends here
