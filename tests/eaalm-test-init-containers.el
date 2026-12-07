;;; eaalm-test-init-containers.el --- Docker or Podman  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)

(defvar docker-command)

(defun eaalm-test-containers-with (programs &optional personal)
  "Return which program runs the containers where PROGRAMS are installed.
PERSONAL is the `docker-command' in ~/.personal.el, if there is one.  The
value is (COMMAND METHOD), METHOD being TRAMP's for a container's files;
nil for one means that docker.el is left to its own default, docker."
  (dolist (variable '(docker-command docker-container-tramp-method))
    (makunbound variable))
  (when personal
    (setq docker-command personal))
  (eaalm-test-with-programs programs
    (eaalm-test-configure 'init-containers 'docker))
  (list (bound-and-true-p docker-command)
        (bound-and-true-p docker-container-tramp-method)))

(ert-deftest init-containers-podman-stands-in-for-docker ()
  "Podman is used where it is the only one, or the user's choice.
Docker wins otherwise: neither sees the other's containers.  The files
in a container follow the program."
  (should (equal '("podman" "podman")
                 (eaalm-test-containers-with '("podman"))))
  (should (equal '("podman" "podman")
                 (eaalm-test-containers-with '("docker" "podman") "podman")))
  (should (equal '("nerdctl" nil)
                 (eaalm-test-containers-with '("podman" "nerdctl") "nerdctl")))
  (should (equal '(nil nil) (eaalm-test-containers-with '("docker" "podman"))))
  (should (equal '(nil nil) (eaalm-test-containers-with '()))))

;;; eaalm-test-init-containers.el ends here
