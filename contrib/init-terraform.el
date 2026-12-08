;;; init-terraform.el --- Terraform, OpenTofu and HCL -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.\(?:tf\(?:vars\)?\|tofu\|hcl\)\'

;;; Commentary:
;;
;; Terraform and OpenTofu (.tf, .tfvars, .tofu) in terraform-ts-mode, and
;; the other HCL files, Packer's, Nomad's and Terragrunt's, in hcl-mode.
;; Both indent as terraform fmt writes, 2 spaces.  No keys of their own:
;; the code keys (C-c l) are the core's.
;;
;; Nothing has to be installed to edit: the grammar builds itself (git and
;; a C compiler).  Used when on PATH: terraform-ls or tofu-ls, the
;; language server, which formats with terraform or tofu (C-c l f, and on
;; save with init-format).  Nothing is personal.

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

(use-package eglot-autostart
  :ensure nil
  :defer t
  :config
  (add-to-list 'eglot-autostart-servers
               '((terraform-ts-mode terraform-mode)
                 "terraform-ls" ("tofu-ls" "serve"))))

;; With init-format, terraform fmt on save.  apheleia knows terraform-mode,
;; not the tree-sitter mode.
(use-package apheleia
  :ensure nil
  :defer t
  :config
  (setf (alist-get 'terraform-ts-mode apheleia-mode-alist) 'terraform))

(provide 'init-terraform)
;;; init-terraform.el ends here
