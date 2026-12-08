;;; eaalm-test-init-ansible.el --- Which server an Ansible project gets  -*- lexical-binding: t; -*-

;;; Commentary:

;; Ansible's files are YAML, and both languages have a server.  Eglot gives
;; all the YAML of a project to one of them, so it is the project, not the
;; file, that decides which: else the first file opened would.

;;; Code:

(require 'eaalm-helper)
(require 'eglot)
(require 'eglot-autostart)

(eaalm-test-define 'init-ansible 'yaml-ts-mode)
;; YAML's own server, as at a start.
(eaalm-test-init 'init-web)

(defun eaalm-test-ansible-server (file)
  "Return the program Eglot runs for FILE, once its mode has started."
  (with-temp-buffer
    (setq buffer-file-name file
          default-directory (file-name-directory file)
          major-mode 'yaml-ts-mode)
    (eaalm-ansible-mode-maybe)
    (eglot-autostart--register major-mode (eglot-autostart-server))
    (setq buffer-file-name nil)
    (cadr (eglot--lookup-mode 'yaml-ts-mode))))

(ert-deftest init-ansible-the-project-decides-between-the-yaml-servers ()
  "In any order: an Ansible file opened first must not decide for the rest."
  (eaalm-test-with-directory directory
    (let ((eglot-server-programs (copy-sequence eglot-server-programs))
          (tasks (expand-file-name "ansible/playbooks/site.yml" directory))
          (compose (expand-file-name "web/compose.yaml" directory)))
      (make-directory (file-name-directory tasks) t)
      (make-directory (file-name-directory compose) t)
      (write-region "" nil (expand-file-name "ansible/ansible.cfg" directory))
      (eaalm-test-with-programs '("ansible-language-server" "yaml-language-server")
        (dolist (file (list tasks compose tasks compose))
          (should (equal (eaalm-test-ansible-server file)
                         (if (equal file tasks)
                             "ansible-language-server"
                           "yaml-language-server")))))
      (eaalm-test-with-programs '("yaml-language-server")
        (should (equal "yaml-language-server"
                       (eaalm-test-ansible-server tasks)))))))

;;; eaalm-test-init-ansible.el ends here
