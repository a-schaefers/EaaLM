;;; init-godot.el --- GDScript, for the Godot game engine -*- lexical-binding: t; no-byte-compile: t; -*-
;; Handles: \.gd\'

;;; Commentary:
;;
;; Godot's scripts, .gd files, in gdscript-ts-mode, indented as the Godot
;; editor writes them: tabs, a level in after a colon.  The code keys
;; (C-c l, M-.) and F6, F7 and F9 are the core's; F5 is gdscript-mode's,
;; since for Godot compiling is running the project.
;;
;;   F5  run the project            F7  debug: in the Godot editor's own
;;                                      adapter when it runs (F7 offers
;;                                      to open it), else gdscript-mode's
;;                                      debugger
;;   F9  a breakpoint, in gdscript-mode's debugger while a game is
;;       connected to it, else dape's
;;
;; Nothing has to be installed to edit: the grammar builds itself (git and
;; a C compiler).  Used when on PATH: godot.  Nothing is personal.

;;; Code:

;; GDScript: Godot's own style, tabs, as the Godot editor writes it.
;; Its indentation is python.el's, kept by gdscript-ts-mode: RET goes a
;; level in after a colon and out after return, DEL deletes a tab, a
;; level.  A closing bracket alone on its line goes back to the column
;; of the line that opened it, as after a multi-line lambda:
;;   tween.finished.connect(func():
;;       queue_free()
;;   )
(use-package gdscript-mode
  :ensure t
  :defer t
  :mode ("\\.gd\\'" . gdscript-ts-mode)
  :preface
  (defun eaalm-gdscript-block-after-bracket-column ()
    "Return the column of a block opened by a line like \"]:\", or nil.
That is, when the line above starts with a closing bracket and ends
with a colon (for item in [ ... ]:), one level in from the line that
opened the bracket."
    (save-excursion
      (beginning-of-line)
      (when (re-search-backward "^[ \t]*[^ \t\n]" nil t)
        (back-to-indentation)
        (when (and (looking-at-p "\\s)")
                   (save-excursion (end-of-line) (skip-chars-backward " \t")
                                   (eq (char-before) ?:)))
          (let ((open (nth 1 (save-excursion (syntax-ppss (point))))))
            (when open
              (goto-char open)
              (+ (current-indentation) gdscript-indent-offset)))))))
  (defun eaalm-gdscript-indent-line ()
    "Indent the line as gdscript-mode does, a closing bracket as opened.
For `indent-line-function'."
    (let ((open (save-excursion
                  (back-to-indentation)
                  (and (looking-at-p "\\s)")
                       (nth 1 (syntax-ppss)))))
          (block (eaalm-gdscript-block-after-bracket-column)))
      (cond
       (open
        (let ((column (save-excursion (goto-char open) (current-indentation))))
          (if (<= (current-column) (current-indentation))
              (indent-line-to column)
            (save-excursion (indent-line-to column)))))
       (block
        (if (<= (current-column) (current-indentation))
            (indent-line-to block)
          (save-excursion (indent-line-to block))))
       (t (gdscript-indent-line-function)))))
  (defun eaalm-gdscript-indent-closing-bracket ()
    "Indent the line a closing bracket starts, back to its opener's line.
For `post-self-insert-hook'."
    (when (and (memq last-command-event '(?\) ?\] ?\}))
               (save-excursion (backward-char) (skip-chars-backward " \t") (bolp)))
      (eaalm-gdscript-indent-line)))
  (defun eaalm-gdscript-style ()
    "Indent GDScript as the Godot editor writes it, in this buffer."
    (setq-local indent-line-function #'eaalm-gdscript-indent-line)
    (add-hook 'post-self-insert-hook #'eaalm-gdscript-indent-closing-bracket nil t))
  (defun eaalm-dape-godot-running-p ()
    "Return t if a Godot editor's debug adapter listens on port 6006."
    (condition-case nil
        (progn (delete-process
                (make-network-process :name "godot-probe" :host "127.0.0.1"
                                      :service 6006 :noquery t))
               t)
      (error nil)))
  (declare-function gdscript-debug-toggle-breakpoint "gdscript-debug" ())
  (defun eaalm-godot-breakpoint (&optional _clear)
    "Toggle gdscript-mode's breakpoint here, if its debugger has a game.
Return nil, for F9 to use another debugger, when it has none.  For
`eaalm-debug-breakpoint-functions'."
    (when (and (bound-and-true-p gdscript-server-clients)
               (derived-mode-p 'gdscript-mode 'gdscript-ts-mode))
      (gdscript-debug-toggle-breakpoint)
      t))
  :hook (gdscript-ts-mode . eaalm-gdscript-style)
  :init
  ;; Its debuggers (init-dap), known from the start,
  ;; before the mode loads.
  (add-to-list 'eaalm-dape-adapters
               '((gdscript-mode gdscript-ts-mode) godot)
               t)
  (add-to-list 'eaalm-dape-fetchers
               '(godot
                 :configs (godot) :needs ("godot")
                 :prompt "Open the Godot editor, for dape to attach to"
                 :command gdscript-godot-open-project-in-editor
                 :then "F7 again once the editor is up"
                 :installed eaalm-dape-godot-running-p)
               t)
  (add-to-list 'eaalm-debug-plain-debuggers
               '((gdscript-mode gdscript-ts-mode)
                 gdscript-godot-run-project-debug "gdscript-mode's debugger")
               t)
  ;; F9 in gdscript-mode's own debugger, while a game is connected to it.
  (add-hook 'eaalm-debug-breakpoint-functions #'eaalm-godot-breakpoint)
  (add-to-list 'treesit-language-source-alist
               '(gdscript "https://github.com/PrestonKnopp/tree-sitter-gdscript"
                          "v6.1.0"))
  :config
  ;; The function keys mean here what they mean everywhere: F6 switches
  ;; the indentation style, F7 debugs and F9 sets a breakpoint (init-dap,
  ;; which uses gdscript-mode's own debugger when it is the one running,
  ;; through `eaalm-godot-breakpoint').
  ;; F5 stays gdscript-mode's: for Godot, compiling is running the project.
  (dolist (key '("<f6>" "<f7>" "<f9>"))
    (keymap-unset gdscript-mode-map key t)))

;; Godot's adapter is the editor: usable only while it runs.
(use-package dape
  :ensure nil
  :defer t
  :preface
  (defvar dape-configs)
  :config
  (when-let* ((config (alist-get 'godot dape-configs)))
    (setf (alist-get 'godot dape-configs)
          (plist-put (copy-sequence config) 'ensure
                     (lambda (_config)
                       (unless (eaalm-dape-godot-running-p)
                         (user-error "The Godot editor is not running")))))))

(provide 'init-godot)
;;; init-godot.el ends here
