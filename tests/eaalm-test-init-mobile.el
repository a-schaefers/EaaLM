;;; eaalm-test-init-mobile.el --- Which debugger a Dart file gets  -*- lexical-binding: t; -*-

;;; Commentary:

;; Who has Flutter has Dart too, and writes both apps and plain programs.
;; Flutter's debug adapter runs only apps, Dart's own only programs.

;;; Code:

(require 'eaalm-helper)
(eaalm-test-define 'init-mobile 'dape)

(declare-function eaalm-dape-flutter-ensure "init-mobile" (config))

(defun eaalm-test--flutter-app-p (pubspec)
  "Return t if F7 takes a project with PUBSPEC for a Flutter app.
PUBSPEC is the text of its pubspec.yaml, or nil for none.  Flutter is
installed."
  (let ((directory (file-name-as-directory (make-temp-file "eaalm" t))))
    (unwind-protect
        (cl-letf (((symbol-function 'dape-ensure-command) #'ignore)
                  ((symbol-function 'dape-command-cwd) (lambda () directory)))
          (when pubspec
            (write-region pubspec nil (expand-file-name "pubspec.yaml" directory)
                          nil 'silent))
          (condition-case nil
              (progn (eaalm-dape-flutter-ensure nil) t)
            (user-error nil)))
      (delete-directory directory t))))

(ert-deftest eaalm-test-flutter-debugs-only-flutter-apps ()
  "With Flutter installed, a plain Dart program still gets Dart's adapter."
  (should (eaalm-test--flutter-app-p
           "name: app\ndependencies:\n  flutter:\n    sdk: flutter\n"))
  (should-not (eaalm-test--flutter-app-p
               "name: tool\nenvironment:\n  sdk: ^3.10.0\n"))
  (should-not (eaalm-test--flutter-app-p nil)))

(provide 'eaalm-test-init-mobile)
;;; eaalm-test-init-mobile.el ends here
