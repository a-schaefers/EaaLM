;;; eaalm-test-init-web.el --- The web languages, typed  -*- lexical-binding: t; -*-

;;; Code:

(require 'eaalm-helper)
(eaalm-test-configure 'init-code 'prog-mode 'treesit)
(eaalm-test-configure 'init-web 'js 'typescript-ts-mode 'json-ts-mode
                      'css-mode 'html-ts-mode 'yaml-ts-mode)

(ert-deftest init-web-typing-gives-what-prettier-writes ()
  "As it is typed, not once it is done: until its last bracket a file is
one parse error, and the modes' own rules put its lines anywhere."
  (should-not (delq nil (mapcar #'eaalm-test-typing-differs
                                '("cart.js" "store.ts" "package.json"
                                  "page.css" "page.html" "compose.yaml")))))

;;; eaalm-test-init-web.el ends here
