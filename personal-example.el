;;; personal-example.el --- personal settings, outside the repository -*- lexical-binding: t; -*-

;;; Commentary:
;;
;; Copy this to ~/.personal.el (`boot-personal-file') and fill it in.
;; init.el loads it before the modules when it exists, and the modules
;; leave these variables alone, so what you set here wins.  Every setting
;; is optional: without the file, Emacs boots with neutral defaults.
;;
;; It loads before Elpaca: set variables and hooks here, no `use-package'
;; with `:ensure'.  It decides what loads; what you change after the
;; modules goes in lisp.d/ instead, starting with lisp.d/user.el (see
;; user-defaults.el), which loads last and has the last word.  Passwords and tokens never go here; they go in
;; ~/.authinfo, which the modules read through auth-source.
;;
;; Mail has its own file, as Gnus has ~/.gnus.el: Wanderlust loads ~/.wl
;; at M-x wl.  With your mail on disk (`eaalm-mail-store', below), the
;; folders are the store's, and ~/.wl says who you are and how you send:
;;
;;   (setq wl-smtp-posting-server "smtp.example.com"
;;         wl-smtp-posting-port 465
;;         wl-smtp-connection-type 'ssl
;;         wl-smtp-authenticate-type "plain"
;;         wl-smtp-posting-user "you"
;;         wl-from "Your Name <you@example.com>")
;;
;; Without it, a ~/.wl for an IMAP account:
;;
;;   (setq elmo-imap4-default-server "imap.example.com"
;;         elmo-imap4-default-port 993
;;         elmo-imap4-default-stream-type 'ssl
;;         elmo-imap4-default-authenticate-type 'clear ; plain, inside TLS
;;         elmo-imap4-default-user "you"
;;         wl-smtp-posting-server "smtp.example.com"
;;         wl-smtp-posting-port 587
;;         wl-smtp-connection-type 'starttls
;;         wl-smtp-authenticate-type "plain"
;;         wl-smtp-posting-user "you@example.com"
;;         wl-from "Your Name <you@example.com>"
;;         wl-default-folder "%INBOX"
;;         wl-draft-folder "%Drafts"
;;         wl-trash-folder "%Trash"
;;         wl-fcc "%Sent")

;;; Code:

;;;; What loads

;; Modules of init.el's manifest to skip, for example mail and Common Lisp:
;; (setq boot-disabled-modules '(init-comms init-lisp))

;; Packages to skip: their `use-package' forms do nothing, and they are
;; not installed (M-x eaalm-prune deletes one already on the disk).  The
;; name is the form's:
;; (setq boot-disabled-packages '(minuet spacious-padding))

;; Optional modules to load: init-leader, a menu of keys on M-m, and any of
;; contrib/ (Org, mail, LaTeX, more languages: docs/contrib-modules.org),
;; in the order they should load.  (init-evil is turned on by the keys below.)
;; (setq boot-enabled-modules '(init-leader init-org init-format))

;; More directories of modules (init-NAME.el each), yours or a third
;; party's, searched after contrib/; theirs load when named above.
;; (setq boot-contrib-directories '("~/my-modules/"))

;; EaaLM's defaults of taste to switch off, keeping their packages; M-x
;; eaalm-defaults lists them (consult-search, structural-keys,
;; electric-pair, trailing-whitespace, tab-bar-clock, f1-manual,
;; paredit-lisp, contrib-hints):
;; (setq eaalm-disabled-defaults '(consult-search))

;; EaaLM's defaults that are off until you switch them on; M-x
;; eaalm-defaults lists them too (house-style: every language indents as
;; the agent writes it; F6 switches it for the session):
;; (setq eaalm-enabled-defaults '(house-style))

;; The keys: `holy' (Emacs's, with crux's additions) or `evil' (Vim's with a
;; SPC leader, without crux; see modules/init-evil.el).  Without this line
;; EaaLM asks once, and M-x eaalm-setup changes the answer.
;; (setq eaalm-keys 'holy)

;; Package versions: `stable' (pins.eld, updated with EaaLM) or `rolling'
;; (yours to update with Elpaca).  Without this line EaaLM asks once, and
;; M-x eaalm-setup changes the answer.
;; (setq eaalm-channel 'stable)

;; Packages to keep at their newest on stable, unpinned; M-x elpaca-update
;; moves them.  Your own packages (lisp.d) are pinned with M-x
;; eaalm-pins-mine, in lisp.d/pins.eld, never in EaaLM's pins.eld.
;; (setq eaalm-unpinned-packages '(magit))

;;;; Who you are

(setq user-full-name "Your Name"
      user-mail-address "you@example.com")

;;;; Mail on disk

;; Your mail in one store on your disk, which every mail program reads
;; (docs/documentation.org, Your mail on disk).  The account is in ~/.mbsyncrc (IMAP)
;; or ~/.mpoprc (POP), and ~/.notmuch-config; the password in ~/.authinfo.
;; With the second line, it is fetched every five minutes from the start.
;; The mail program is a setup question (M-x eaalm-setup); to answer it
;; here: (setq eaalm-mail-program 'wanderlust) ; or 'notmuch, 'gnus, 'none
;; With 'none, no mail program is installed; the store still works.
;; (setq eaalm-mail-store "~/Mail"
;;       eaalm-mail-fetch-flag t
;;       mail-fetch-interval 300
;;       mail-fetch-commands '(("mbsync" "-a") ("notmuch" "new"))) ; or ("mpop" "-q" "-a")
;; A desktop notice when a fetch brings unread mail (the tab bar counts
;; it either way):
;; (setq eaalm-mail-notify-flag t)

;;;; IRC (rcirc)

(setq rcirc-default-nick "you"
      rcirc-default-user-name "you"
      rcirc-default-full-name user-full-name
      rcirc-server-alist '(("irc.libera.chat"
                            :port 6697
                            :encryption tls
                            :channels ("#emacs"))))

;;;; Environment variables and PATH

;; For Emacs and what it starts, added to modules/init-env.el's: directories
;; before the rest of PATH, directories after it, and variables.
;; (setq eaalm-path-insert '("~/.local/share/mise/shims")
;;       eaalm-path-append '("/opt/tool/bin")
;;       eaalm-env '((GOPATH . "$HOME/go")))

;;;; The agent

;; The program the agent runs in.  Without this line it is Claude Code when
;; that is installed, and OpenCode otherwise.  Set "opencode" to keep the
;; agent in OpenCode while Claude Code is installed too.
;; (setq eaalm-agent-program "opencode")

;;;; AI completion (M-/)

;; The models M-/ completes code with, the first one by default; C-u M-/ goes
;; to the next.  Any OpenAI-compatible service or local server.  A service's
;; key goes in ~/.authinfo: machine HOST login apikey password KEY.  The code
;; around the cursor is sent to it.
;; (setq eaalm-completion-models
;;       '(("My service" :url "https://api.example.com/v1/chat/completions"
;;          :model "fast-coder" :options (:max_tokens 256 :temperature 0.1))
;;         ("Local" :url "http://localhost:11434/v1/chat/completions" ; Ollama
;;          :model "your-model" :timeout 60 :options (:max_tokens 128))))

;;;; Contrib modules

;; Only for those named in `boot-enabled-modules'.  Each one's section of
;; the manual (docs/contrib-modules.org) says what it needs.

;; Media (init-media): your Jellyfin server; the account goes in ~/.authinfo.
;; (setq jellyfin-server-url "https://jellyfin.example.com")

;; Browser (init-browser): the GPG key of embr's password vault.
;; (setq embr-passwd-encrypt-to "YOUR-GPG-KEY-ID")

;; Org (init-org): where your Org files live, the inbox and every file the
;; agenda reads; other agenda files; ask before a code block runs, in
;; `trusted-content' too.
;; (setq org-directory "~/org"
;;       org-agenda-files '("~/org" "~/work/tasks.org")
;;       org-confirm-babel-evaluate t)

;; Notes (init-notes): where the notes are, and what they are written in:
;; `org', `markdown-yaml', `markdown-toml' or `text'.
;; (setq denote-directory "~/Documents/notes/"
;;       denote-file-type 'org)

;; Focus (init-focus): the width of the column C-c z makes.
;; (setq olivetti-body-width 90)

;; Spelling (init-spelling): the languages, when they are not your locale's.
;; (setq jinx-languages "en_US de_DE")

;; LaTeX (init-latex): your own .bib files, for documents that name none.
;; (setq reftex-default-bibliography '("~/papers/all.bib"))

;; Forge (init-forge): your name there is git's (git config --global
;; github.user NAME), and the token is in ~/.authinfo, ^forge after the name:
;;   machine api.github.com login NAME^forge password TOKEN

;; Containers (init-containers): Podman, if you have Docker as well.
;; (setq docker-command "podman")

;; Databases (init-database): M-x sql-connect.  The passwords are in
;; ~/.authinfo, the machine written SERVER/DATABASE:
;;   machine db.example.com/shop port 5432 login you password ...
;; (setq sql-connection-alist
;;       '(("notes" (sql-product 'sqlite) (sql-database "~/notes.db"))
;;         ("shop" (sql-product 'postgres) (sql-server "db.example.com")
;;          (sql-port 5432) (sql-user "you") (sql-database "shop"))))

;; Feeds (init-feeds): what you follow, each with tags if you like.
;; (setq elfeed-feeds
;;       '(("https://planet.emacslife.com/atom.xml" emacs)
;;         "https://example.org/feed.xml"))

;; Mail with notmuch (init-mail-notmuch): it reads your mail store (Mail on
;; disk, above), with drafts and sent mail in its Drafts and Sent.  Here:
;; how to send, and other folders if you like; the SMTP password is in
;; ~/.authinfo.  With msmtp, whose account is in ~/.msmtprc, send with:
;; send-mail-function 'sendmail-send-it sendmail-program "msmtp".
;; (setq notmuch-fcc-dirs "Sent +sent -inbox -unread"
;;       notmuch-draft-folder "Drafts"
;;       send-mail-function 'smtpmail-send-it
;;       smtpmail-smtp-server "smtp.example.org"
;;       smtpmail-smtp-service 587
;;       smtpmail-stream-type 'starttls)

;; Mail and news with Gnus (init-mail-gnus): the accounts, here or in
;; ~/.gnus.el; the passwords are in ~/.authinfo.
;; (setq gnus-select-method '(nnimap "home" (nnimap-address "imap.example.org"))
;;       gnus-secondary-select-methods '((nntp "news.example.org"))
;;       gnus-message-archive-group "nnimap+home:Sent"
;;       send-mail-function 'smtpmail-send-it
;;       smtpmail-smtp-server "smtp.example.org"
;;       smtpmail-smtp-service 587
;;       smtpmail-stream-type 'starttls)

;; Passwords (init-passwords): only when your store is not ~/.password-store.
;; Add the variable to your `eaalm-env' rather than a second setq of it.
;; (setq auth-source-pass-filename "~/secrets"
;;       eaalm-env '((PASSWORD_STORE_DIR . "$HOME/secrets")))

;; Sandbox (init-sandbox): where the sandboxed mail profile's agent leaves
;; drafts, for M-x outbox-review; the profile reads your mail store (Mail
;; on disk, above).  Not under /tmp or a dot directory.  With the second
;; line a reply keeps its thread, from your notmuch store.  The drafts
;; waiting for your yes, and what was sent, go to the store's Drafts and
;; Sent folders (`outbox-review-drafts-directory', `-sent-directory').
;; (setq outbox-review-directory "~/Mail-outbox"
;;       outbox-review-lookup-function #'outbox-review-notmuch-lookup)
;; To send what you review from another account than your usual one:
;; (setq outbox-review-headers '(("From" . "Me <me@example.org>")
;;                               ("Reply-To" . "me@example.net"))
;;       message-server-alist '(("me@example.org" . "smtp mail.example.org 465 me")))
;; A sandboxed Emacs runs with no window; to have each one also open in
;; a terminal window when it starts (C-u M-x emacs-os-mcp-profile-start
;; does it once):
;; (setq emacs-os-mcp-profile-show-on-start t)
;; Or give one a graphical window of its own instead of a terminal (Linux
;; on Wayland; it shares no clipboard with yours):
;; (setq eaalm-sandbox-graphical-profiles '("browse"))

;;;; Repositories

;; Where your repositories live, for Magit and project.el.
(setq eaalm-projects "~/repos")

;;;; Trusted code

;; Directories whose code may be run to check it.  Language servers start
;; by themselves nowhere else (rust-analyzer runs a crate's build scripts,
;; others load what a project brings), and neither do rubocop, luacheck,
;; clippy, gcc and the Emacs Lisp byte-compiler (shellcheck, ruff and
;; pyflakes only read, and run everywhere).  Only your own code: a server
;; or a checker runs what a stranger's repository says.  Without this
;; line nothing is trusted, and C-c l l asks before it starts a server.
;; (setq trusted-content '("~/repos/" "~/.emacs.d/"))

;;;; Local clones

;; Build these packages from your own checkouts in ~/repos/NAME instead of
;; GitHub, when the checkout exists.  Name each clone without ".el": Elpaca
;; strips that suffix from a local :repo.
(defvar my/local-clones-directory "~/repos/"
  "Directory holding the local clones in `my/local-clones'.")

(defvar my/local-clones '("emacs-os-mcp" "emacs-os-commander" "jellyfin"
                          "jellyfin-emms-mpv" "mpv-canvas" "embr")
  "Packages Elpaca builds from `my/local-clones-directory'.")

(defun my/local-clone-recipe (recipe)
  "Return a :repo for RECIPE's package when it has a local clone.
For `elpaca-recipe-functions': the result is merged into RECIPE."
  (let* ((package (plist-get recipe :package))
         (dir (concat my/local-clones-directory package)))
    (when (and (member package my/local-clones)
               (file-directory-p dir))
      (list :repo dir))))

(add-hook 'elpaca-recipe-functions #'my/local-clone-recipe)

;;; personal-example.el ends here
