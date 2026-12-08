;;; eaalm-test-init-sysadmin.el --- What F5 checks in systemd's files  -*- lexical-binding: t; -*-

;;; Commentary:

;; systemd-analyze verify takes a unit, and refuses a drop-in or a
;; Podman quadlet with errors that say nothing about the file.  So F5
;; offers it for units only, and the others keep Emacs's own command.

;;; Code:

(require 'eaalm-helper)
(require 'conf-mode)
(eaalm-test-define 'init-sysadmin 'conf-mode)

(declare-function eaalm-systemd-mode "init-sysadmin" ())

(ert-deftest init-sysadmin-f5-checks-units-only ()
  "A unit of any kind, and no drop-in or quadlet."
  (pcase-dolist (`(,file ,checked)
                 '(("/etc/systemd/system/web.service" t)
                   ("/etc/systemd/system/backup.timer" t)
                   ("/etc/systemd/system/data.mount" t)
                   ("/etc/systemd/system/web.service.d/override.conf" nil)
                   ("/etc/containers/systemd/web.container" nil)
                   ("/etc/systemd/network/lan.network" nil)))
    (with-temp-buffer
      (setq buffer-file-name file)
      (unwind-protect
          (progn
            (eaalm-systemd-mode)
            (ert-info (file)
              (should (eq checked
                          (equal (concat "systemd-analyze verify " file)
                                 compile-command)))))
        (setq buffer-file-name nil)))))

;;; eaalm-test-init-sysadmin.el ends here
