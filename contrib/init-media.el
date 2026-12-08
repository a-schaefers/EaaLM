;;; init-media.el --- Music and video: EMMS, mpv, Jellyfin, elcava -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; Music and video through EMMS and mpv, and a Jellyfin library with its
;; video inside Emacs (mpv-canvas, which builds a C module on first use).
;;
;; Personal: the server in ~/.personal.el (`jellyfin-server-url'), the
;; account in ~/.authinfo.
;;
;; Needed on the system: mpv; a C compiler and libmpv for video inside
;; Emacs.

;;; Code:

;; EMMS plays audio through mpv.
(use-package emms
  :ensure t
  :defer t
  :config
  (require 'emms-setup)
  (emms-all)
  ;; A visible playlist buffer name (EMMS's default starts with a space,
  ;; which hides it from C-x b).
  (setq emms-playlist-buffer-name "*EMMS Playlist*"
        emms-player-list '(emms-player-mpv)
        emms-player-mpv-parameters '("--no-video")))

;; Jellyfin API client (used by jellyfin-emms-mpv).  The server goes in
;; ~/.personal.el (`jellyfin-server-url'), the account in ~/.authinfo:
;;   machine JELLYFIN-HOST login USERNAME password PASSWORD
(use-package jellyfin
  :ensure (:host github :repo "emacs-os/jellyfin.el")
  :defer t)

;; mpv inside an Emacs buffer (canvas images, Emacs 32).  Builds its C
;; module from native/ on first use and whenever the source changes.
;; In the video buffer mpv's own keys apply: SPC pause, LEFT/RIGHT 5 s,
;; UP/DOWN 1 min, j subtitles, # audio track, q quit.
(use-package mpv-canvas
  :ensure (:host github :repo "emacs-os/mpv-canvas"
           :files ("*.el" "native/*.c" "native/Makefile"))
  :defer t)

;; M-x jellyfin-*: browse and play a Jellyfin library through EMMS and mpv.
;; Movies and shows play inside Emacs where canvas images exist (Emacs 32),
;; in an mpv window otherwise (`jellyfin-video-player', default auto).
(use-package jellyfin-emms-mpv
  :ensure (:host github :repo "emacs-os/jellyfin-emms-mpv.el")
  :defer t
  :config
  (setq jellyfin-completing-read-preview t
        jellyfin-preferred-language "eng"
        jellyfin-subtitles t
        jellyfin-emms-cover-art t
        jellyfin-elcava-emms-experimental t))

;; Audio visualizer for EMMS.
(use-package elcava
  :ensure (:host github :repo "emacs-os/elcava")
  :defer t
  :config
  (setq elcava-style 'spectrum))

;; In the menu of keys (SPC in Evil, M-m with init-leader): a songs.
(use-package leader-keys
  :ensure nil
  :load-path "lib"
  :defer t
  :config
  (add-to-list 'leader-keys '("as" jellyfin-browse-songs) t))

(provide 'init-media)
;;; init-media.el ends here
