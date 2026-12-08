;;; eaalm-test-eglot-autostart.el --- When a language server starts  -*- lexical-binding: t; -*-

;;; Commentary:

;; A language server runs what a project holds, so the question of when
;; one starts by itself is a question of trust before it is one of taste.

;;; Code:

(require 'eaalm-helper)
(require 'eglot)
(require 'eglot-autostart)

(defconst eaalm-test-servers
  '(((rust-ts-mode rust-mode) ("rust-analyzer"))
    ((python-ts-mode python-mode)
     ("basedpyright-langserver" "--stdio") ("pyright-langserver" "--stdio")
     ("pylsp") ("jedi-language-server") ("ruff" "server"))
    ((js-ts-mode typescript-ts-mode tsx-ts-mode js-mode)
     ("typescript-language-server" "--stdio")))
  "Servers for the tests: the table starts empty, and the modules fill it.")

(ert-deftest eglot-autostart-when-a-server-starts ()
  "Only for a local file, in content you trust, with a server installed."
  (pcase-dolist
      (`(,file ,installed ,trusted ,starts)
       '(("/p/a.rs"           t   t   t)
         ("/p/a.rs"           t   nil nil)
         ("/p/a.rs"           nil t   nil)
         ("/ssh:host:/p/a.rs" t   t   nil)
         (nil                 t   t   nil)))
    (with-temp-buffer
      (setq buffer-file-name file
            major-mode 'rust-ts-mode)
      (let ((eglot-autostart-servers eaalm-test-servers)
            (started nil)
            (inhibit-message t)
            (eglot-server-programs eglot-server-programs))
        (cl-letf (((symbol-function 'trusted-content-p) (lambda () trusted))
                  ((symbol-function 'project-current) #'ignore)
                  ((symbol-function 'eglot-ensure) (lambda () (setq started t))))
          (eaalm-test-with-programs (and installed '("rust-analyzer"))
            (eglot-autostart-maybe)))
        (setq buffer-file-name nil)
        (ert-info ((format "%s, installed %s, trusted %s" file installed trusted))
          (should (eq starts started)))))))

(ert-deftest eglot-autostart-the-first-server-installed-wins ()
  "The list is in order of preference, whatever else is on the machine."
  (let ((eglot-autostart-servers eaalm-test-servers))
    (eaalm-test-with-programs '("pylsp" "pyright-langserver" "ruff")
      (should (equal '("pyright-langserver" "--stdio")
                     (eglot-autostart-server 'python-ts-mode))))))

(ert-deftest eglot-autostart-a-mode-keeps-its-language-id ()
  "Registering our own server must not take away what Eglot calls a mode.
A server that is told \"tsx\" instead of \"typescriptreact\" rejects JSX."
  (let ((eglot-server-programs (copy-sequence eglot-server-programs))
        (eglot-autostart-servers eaalm-test-servers))
    (eglot-autostart--register 'tsx-ts-mode '("some-server"))
    (should (member '(tsx-ts-mode :language-id "typescriptreact")
                    (car (rassoc '("some-server") eglot-server-programs))))))

;;; eaalm-test-eglot-autostart.el ends here
