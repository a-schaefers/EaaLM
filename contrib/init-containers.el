;;; init-containers.el --- Docker, Podman and Kubernetes -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Containers, images and clusters as lists in Emacs, with the actions on
;; a key each (docker.el, Kubed).
;;
;;   M-x docker                 a menu: containers, images, networks,
;;                              volumes, Compose
;;   M-x docker-containers      one of its lists; ? shows the keys in it,
;;                              and an action takes the marked lines (m)
;;   M-x docker-image-build     build the Dockerfile in this buffer
;;   M-x kubed-list-pods        the same for a cluster: one list for each
;;                              kind (kubed-list-deployments, ...)
;;   M-x kubed-transient        what kubectl can do, as a menu
;;   C-x C-f /docker:NAME:/     files in a container, and in a pod:
;;                              /podman:NAME:/, /kubernetes:NAME:/ (TRAMP)
;;
;; They run the programs docker, podman and kubectl, with the rights and
;; the context those have in a shell.  Podman is used when it is there and
;; docker is not.  If you have both and want Podman, say so in
;; ~/.personal.el:
;;
;;   (setq docker-command "podman")
;;
;; Dockerfiles: Emacs opens them in its dockerfile-ts-mode; this module
;; indents them as they are written by hand (continued lines 4 in, a
;; continued && command's arguments 8) and starts docker-langserver when
;; it is on PATH.  YAML, Compose's files among them, is the core's
;; (init-web).

;;; Code:

(use-package docker
  :ensure t
  :defer t
  :custom
  ;; The menu counts nothing: for that it runs six commands, and shows a
  ;; window of errors if one fails, for example without Compose.
  (docker-show-status nil)
  :init
  (unless (or (boundp 'docker-command)  ; set in ~/.personal.el
              (executable-find "docker")
              (not (executable-find "podman")))
    (setq docker-command "podman"))
  ;; Each unless the personal file set it: docker.el is not loaded yet.
  (when (equal (bound-and-true-p docker-command) "podman")
    (unless (boundp 'docker-compose-command)
      (setq docker-compose-command "podman compose"))
    (unless (boundp 'docker-container-tramp-method)
      (setq docker-container-tramp-method "podman"))
    (unless (boundp 'docker-network-columns)
      ;; Without the scope, which Podman's networks do not have.
      (setq docker-network-columns
            '((:name "Network ID" :template "{{ json .ID }}")
              (:name "Name" :template "{{ json .Name }}")
              (:name "Driver" :template "{{ json .Driver }}"))))))

;; Dockerfile: instructions at column 0, lines continued with \ one level
;; in, the arguments of a continued && command (a package list) two.  It
;; follows from the lines alone, which also places lines of an
;; instruction still being typed, where the parse is an error.
(use-package dockerfile-ts-mode
  :ensure nil
  :defer t
  :init
  ;; Its language server (init-lsp), known from the start,
  ;; before the mode loads.
  (add-to-list 'eglot-autostart-servers
               '((dockerfile-ts-mode dockerfile-mode)
                 ("docker-langserver" "--stdio"))
               t)
  :preface
  (defvar eaalm-dockerfile-indent-offset 4
    "Columns a continued Dockerfile line is indented.")
  (defun eaalm-dockerfile-continued-line-p ()
    "Return t if the line before this one ends with a backslash."
    (save-excursion
      (and (= 0 (forward-line -1))
           (progn (end-of-line) (eq (char-before) ?\\)))))
  (defun eaalm-dockerfile-column (_node _parent bol)
    "Return the column of the Dockerfile line at BOL.
An OFFSET for `treesit-simple-indent-rules', from `column-0'."
    (save-excursion
      (goto-char bol)
      (if (not (eaalm-dockerfile-continued-line-p))
          0
        (let ((operator (looking-at-p "\\(?:&&\\|||\\||\\)")))
          (forward-line -1)
          (back-to-indentation)
          (let ((previous (current-indentation))
                (first (not (eaalm-dockerfile-continued-line-p)))
                (previous-operator (looking-at-p "\\(?:&&\\|||\\)")))
            (while (eaalm-dockerfile-continued-line-p) (forward-line -1))
            (let ((base (current-indentation)))
              (cond ((or operator first) (+ base eaalm-dockerfile-indent-offset))
                    (previous-operator (+ previous eaalm-dockerfile-indent-offset))
                    (t previous))))))))
  (defun eaalm-dockerfile-ts-style ()
    "Indent a Dockerfile as it is written by hand, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'dockerfile '((catch-all column-0 eaalm-dockerfile-column))))
  :hook (dockerfile-ts-mode . eaalm-dockerfile-ts-style))

(use-package kubed
  :ensure t
  :defer t)

;; evil-collection has keys for docker.el's lists, and none for Kubed's:
;; there the keys are Kubed's own.
(use-package evil
  :ensure nil
  :if (boot-loaded-p 'init-evil)
  :defer t
  :config
  (evil-set-initial-state 'kubed-list-mode 'emacs))

;; Files in a container belong to root, and TRAMP asks before it keeps a
;; copy of such a file in /tmp: auto-save to a directory of your own.
(use-package tramp
  :ensure nil
  :defer t
  :custom
  (tramp-auto-save-directory (locate-user-emacs-file "auto-save-list/tramp/")))

(provide 'init-containers)
;;; init-containers.el ends here
