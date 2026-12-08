;;; eaalm-test-init-terraform.el --- Which files are Terraform  -*- lexical-binding: t; -*-

;;; Commentary:

;; terraform-ls takes every file of its mode for Terraform.  Packer's,
;; Nomad's and Terragrunt's .hcl files are HCL too, but not Terraform: in
;; its mode they would be full of errors that are not there.

;;; Code:

(require 'eaalm-helper)

(defconst eaalm-test-terraform-files
  (cadr (memq :mode (car (eaalm-test-forms 'init-terraform 'terraform-ts-mode))))
  "The files the module opens in terraform-ts-mode, a regexp.
Read from the form: its :ensure is Elpaca's, which needs Elpaca.")

(ert-deftest init-terraform-only-terraform-is-terraform ()
  "Terraform's and OpenTofu's files, and none of the other HCL files."
  (pcase-dolist (`(,file ,terraform)
                 '(("main.tf" t)
                   ("prod.tfvars" t)
                   ("main.tofu" t)
                   ("build.pkr.hcl" nil)
                   ("job.nomad.hcl" nil)
                   ("terragrunt.hcl" nil)))
    (ert-info (file)
      (should (eq terraform
                  (and (string-match-p eaalm-test-terraform-files file) t))))))

;;; eaalm-test-init-terraform.el ends here
