;;; init-devops.el --- Terraform, Ansible, Nix, nginx, systemd units, Just -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Infrastructure as files: Terraform and OpenTofu, HCL (Packer, Nomad),
;; Ansible, Nix, nginx, systemd units and justfiles.  Each opens in its own
;; mode, indented as its formatter writes it, with its language server when
;; that is on PATH (init-lsp).  No global keys:
;;
;;   C-c C-d m  in an Ansible project: the module at point, from ansible-doc
;;   F5         in a systemd unit: check it with systemd-analyze
;;   C-c '      in a justfile: edit the recipe at point as shell
;;
;; Nothing has to be installed.  On PATH, these are used: terraform-ls (or
;; tofu-ls), ansible-language-server, ansible-doc, nixd or nil, systemd-lsp,
;; just-lsp.  Ansible files stay YAML (init-web): an Ansible project only
;; gets the Ansible server in place of the YAML one.  Nothing is personal.

;;; Code:

;; Terraform and OpenTofu: 2 spaces, as terraform fmt; bracket depth for a
;; line in a block still being typed.  The package starts eglot in every
;; buffer, terraform-ls installed or not, and formats through it on save:
;; both off; eglot-autostart (init-lsp) starts it when terraform-ls is
;; there, and C-c l f formats on demand.
(use-package terraform-ts-mode
  :ensure (:host codeberg :repo "ccbash-oss/terraform-ts-mode")
  :defer t
  :mode "\\.\\(?:tf\\(?:vars\\)?\\|tofu\\)\\'"
  :preface
  (defun eaalm-terraform-ts-style ()
    "Indent Terraform as terraform fmt does, in this buffer."
    (eaalm-treesit-brace-level-fallback 'terraform 'terraform-ts-indent-level))
  :custom
  (terraform-ts-format-on-save nil)
  :hook (terraform-ts-mode . eaalm-terraform-ts-style)
  :config
  (remove-hook 'terraform-ts-mode-hook #'eglot-ensure)
  ;; Ahead of the package's own entry, which follows the grammar's main branch.
  (add-to-list 'treesit-language-source-alist
               '(terraform "https://github.com/tree-sitter-grammars/tree-sitter-hcl"
                           "v1.2.0" "dialects/terraform/src"))
  (treesit-ensure-installed 'terraform))

;; Packer, Nomad, Terragrunt: .hcl files, 2 spaces.  Not in the mode above:
;; terraform-ls would take them for Terraform.
(use-package hcl-mode
  :ensure t
  :defer t)

;; Nix: 2 spaces, as nixfmt.  The mode's rules need a whole expression, and
;; a let without its in is none yet, so there the line above decides.
(use-package nix-ts-mode
  :ensure t
  :defer t
  :mode "\\.nix\\'"
  :preface
  (defun eaalm-nix-unfinished-p (node parent bol)
    "Return t if the line at BOL is in an expression still being typed.
A new line there may have the whole file as PARENT, and no NODE.
A MATCHER for `treesit-simple-indent-rules'."
    (or (eaalm-treesit-in-error-p node parent bol)
        (and (equal (treesit-node-type parent) "source_code")
             (treesit-node-check parent 'has-error))))
  (defun eaalm-nix-unfinished-column (_node _parent bol)
    "Return the column the line above gives the line at BOL.
One level in after a line that ends with what opens an expression, one
out for in, else and the end of a string, and a closing bracket back at
its opener's line.  An OFFSET for `treesit-simple-indent-rules', from
`column-0'."
    (save-excursion
      (goto-char bol)
      (if (looking-at-p "\\s)")
          (eaalm-brace-level-column bol nix-ts-mode-indent-offset)
        (let ((closes (looking-at-p "\\(?:in\\|else\\)\\_>\\|''")))
          (skip-chars-backward " \t\n")
          (let ((opens (looking-back "\\s(\\|''\\|=\\|\\_<\\(?:let\\|then\\|else\\)"
                                     (line-beginning-position))))
            (max 0 (+ (current-indentation)
                      (if opens nix-ts-mode-indent-offset 0)
                      (if closes (- nix-ts-mode-indent-offset) 0))))))))
  (defun eaalm-nix-ts-style ()
    "Indent Nix as nixfmt does, a let still being typed too, in this buffer."
    (eaalm-treesit-prepend-indent-rules
     'nix '((eaalm-nix-unfinished-p column-0 eaalm-nix-unfinished-column))))
  :hook (nix-ts-mode . eaalm-nix-ts-style)
  :config
  (add-to-list 'treesit-language-source-alist
               '(nix "https://github.com/nix-community/tree-sitter-nix" "v0.3.0"))
  (treesit-ensure-installed 'nix))

;; Just: recipes 4 in, as just --fmt; what is in a recipe, as typed.  Not
;; just-ts-mode: it takes the indentation out of a script in a recipe.
;; This one does it to a region, where Python would change its meaning:
;; off, so without just-lsp C-c l f leaves a justfile alone.
(use-package just-mode
  :ensure t
  :defer t
  :mode "\\.just\\'"
  :preface
  (defun eaalm-just-style ()
    "Never indent the lines of a justfile together, in this buffer."
    (setq-local indent-region-function #'ignore))
  :hook (just-mode . eaalm-just-style))

;; nginx: 4 spaces, as its own configuration files.
(use-package nginx-mode
  :ensure t
  :defer t
  :mode "/nginx/sites-\\(?:available\\|enabled\\)/")

;; Units, drop-ins and Podman's quadlets are .ini files to Emacs, and the
;; package for them is no longer maintained: systemd-lsp completes and
;; explains the directives, and F5 checks a unit (not a drop-in or a
;; quadlet) without it.
(use-package conf-mode
  :ensure nil
  :defer t
  :mode (("\\.\\(?:automount\\|container\\|kube\\|link\\|mount\\|netdev\\|network\
\\|nspawn\\|path\\|pod\\|scope\\|service\\|slice\\|socket\\|swap\\|target\\|timer\
\\|volume\\)\\(?:\\.d/[^/]+\\.conf\\)?\\'"
          . eaalm-systemd-mode)
         ("/systemd/[^/]+\\.conf\\'" . eaalm-systemd-mode))
  :preface
  (define-derived-mode eaalm-systemd-mode conf-unix-mode "systemd"
    "Major mode for systemd units and the other files systemd reads."
    ;; systemd-analyze verify takes units only, not drop-ins or quadlets.
    (when (and buffer-file-name
               (string-match-p
                (concat "\\.\\(?:automount\\|mount\\|path\\|scope\\|service"
                        "\\|slice\\|socket\\|swap\\|target\\|timer\\)\\'")
                buffer-file-name))
      (setq-local compile-command
                  (concat "systemd-analyze verify "
                          (shell-quote-argument
                           (file-local-name buffer-file-name))))))
  (put 'eaalm-systemd-mode 'eglot-language-id "systemd"))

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

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (dolist (entry '(((terraform-ts-mode terraform-mode)
                    "terraform-ls" ("tofu-ls" "serve"))
                   ((nix-ts-mode nix-mode) ("nixd") ("nil"))
                   ((just-mode) ("just-lsp"))
                   ((eaalm-systemd-mode) ("systemd-lsp"))))
    (add-to-list 'eglot-autostart-servers entry)))

(provide 'init-devops)
;;; init-devops.el ends here
