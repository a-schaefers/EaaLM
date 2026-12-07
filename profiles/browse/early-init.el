;;; early-init.el --- The browse profile, before its init  -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; A profile is an Emacs in a sandbox, started by emacs-os-mcp's launcher
;; for one agent.  This directory is bound into it read-only, so
;; everything Emacs wants to write goes to a directory in the sandbox's
;; home, which is in memory and gone when the profile stops.

;;; Code:

(setq package-enable-at-startup nil)    ; no package is installed in here

;; What compiling a library in the background has to say is nobody's
;; business in here, and would pop up in front of the agent.
(setq native-comp-async-report-warnings-errors 'silent)

(setq user-emacs-directory (expand-file-name "~/emacs/"))
(make-directory user-emacs-directory t)

;;; early-init.el ends here
