;; EaaLM's stable packages: a lock file for Elpaca.  -*- mode: lisp-data -*-
;; Written by M-x eaalm-pins-latest and M-x eaalm-pins-installed.
(
(apel :source "EaaLM pins" :directory "apel"
 :recipe (:ref "e4b0ac3d3e2b0aca3ffee425f60539788b51a931"
  :package "apel" :fetcher github :repo "emacsmirror/apel" :version-regexp "ignore-all-tags" :files ("alist.el" "apel-ver.el" "apel.el" "atype.el" "broken.el" "calist.el" "emu.el" "filename.el" "inv-23.el" "invisible.el" "mcharset.el" "mcs-20.el" "mcs-e20.el" "mule-caesar.el" "path-util.el" "pccl-20.el" "pccl.el" "pces-20.el" "pces-e20.el" "pces.el" "pcustom.el" "poe.el" "poem-e20.el" "poem-e20_3.el" "poem.el" "product.el" "pym.el" "richtext.el" "static.el") :id apel :type git :protocol https :inherit t))
(clojure-ts-mode :source "EaaLM pins" :directory "clojure-ts-mode"
 :recipe (:ref "88f3404d702bac7cef7ad995cc10baedea1559d7"
  :package "clojure-ts-mode" :repo "clojure-emacs/clojure-ts-mode" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id clojure-ts-mode :type git :protocol https :inherit t))
(compat :source "EaaLM pins" :directory "compat"
 :recipe (:ref "90880f81419577e1d3f68424d2a3adf31e6d663e"
  :package "compat" :repo ("https://github.com/emacs-compat/compat" . "compat") :tar "30.1.0.1" :host gnu :files ("*" (:exclude ".git")) :id compat :type git :protocol https :inherit t))
(cond-let :source "EaaLM pins" :directory "cond-let"
 :recipe (:ref "b992b54d3958c1f76abb05ecd6f60c645aefd647"
  :package "cond-let" :fetcher github :repo "tarsius/cond-let" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id cond-let :type git :protocol https :inherit t))
(consult :source "EaaLM pins" :directory "consult"
 :recipe (:ref "a64569f377b8bc0f62e1d2ae0f3ee48ba4a7cc1c"
  :package "consult" :repo "minad/consult" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id consult :type git :protocol https :inherit t))
(corfu :source "EaaLM pins" :directory "corfu"
 :recipe (:ref "af957ae36f7cc9726aa7fe51d37e5d4643e8854a"
  :package "corfu" :repo "minad/corfu" :files (:defaults "extensions/corfu-*.el") :fetcher github :id corfu :type git :protocol https :inherit t))
(crux :source "EaaLM pins" :directory "crux"
 :recipe (:ref "e769fe4a40813c8b1d1d869acbfee2323d2ed182"
  :package "crux" :fetcher github :repo "bbatsov/crux" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id crux :type git :protocol https :inherit t))
(dape :source "EaaLM pins" :directory "dape"
 :recipe (:ref "d4c2a119198362103f44a38e864da59d1d56ef16"
  :package "dape" :repo ("https://github.com/svaante/dape" . "dape") :tar "0.26.0" :host gnu :files ("*" (:exclude ".git")) :id dape :type git :protocol https :inherit t))
(dash :source "EaaLM pins" :directory "dash"
 :recipe (:ref "d746dd9edcb67a108818beb0cdc78dc1cb466832"
  :package "dash" :fetcher github :repo "magnars/dash.el" :files ("dash.el" "dash.texi") :id dash :type git :protocol https :inherit t))
(diff-hl :source "EaaLM pins" :directory "diff-hl"
 :recipe (:ref "768b8f16943a85e096930ac0b5982ef681fcef30"
  :package "diff-hl" :fetcher github :repo "dgutov/diff-hl" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id diff-hl :type git :protocol https :inherit t))
(eat :source "EaaLM pins" :directory "eat"
 :recipe (:ref "c8d54d649872bfe7b2b9f49ae5c2addbf12d3b99"
  :package "eat" :repo ("https://codeberg.org/akib/emacs-eat" . "eat") :tar "0.9.4" :host nongnu :files ("*" (:exclude ".git")) :id eat :type git :protocol https :inherit t))
(ef-themes :source "EaaLM pins" :directory "ef-themes"
 :recipe (:ref "0682217085244de7b3e8aba81496abe4b70a61bd"
  :package "ef-themes" :repo ("https://github.com/protesilaos/ef-themes" . "ef-themes") :tar "2.1.0" :host gnu :files ("*" (:exclude ".git" "COPYING" "doclicense.texi" "contrast-ratios.org")) :id ef-themes :type git :protocol https :inherit t))
(elcava :source "EaaLM pins" :directory "elcava"
 :recipe (:ref "0d5c85fc12afbc1168470972f44da8d7afd21d6f"
  :package "elcava" :id elcava :host github :repo "emacs-os/elcava" :type git :protocol https :inherit t))
(eldoc-box :source "EaaLM pins" :directory "eldoc-box"
 :recipe (:ref "67dba0862dd1fc3effe8230e13fc0c407876bf6d"
  :package "eldoc-box" :repo "casouri/eldoc-box" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id eldoc-box :type git :protocol https :inherit t))
(elpaca :source "EaaLM pins" :directory "elpaca"
 :recipe (:ref "c16559abef25f0210b36dc1c789d2632d1b39d7f"
  :package "elpaca" :id elpaca :repo "https://github.com/progfolio/elpaca.git" :inherit ignore :files (:defaults "elpaca-test.el" (:exclude "extensions")) :build (:not elpaca-activate) :type git :protocol https))
(elpaca-use-package :source "EaaLM pins" :directory "elpaca"
 :recipe (:ref "c16559abef25f0210b36dc1c789d2632d1b39d7f"
  :package "elpaca-use-package" :wait t :repo "https://github.com/progfolio/elpaca.git" :files ("extensions/elpaca-use-package.el") :main "extensions/elpaca-use-package.el" :build (:not elpaca-source elpaca-build-docs) :id elpaca-use-package :type git :protocol https :inherit t))
(emacs-os-commander :source "EaaLM pins" :directory "emacs-os-commander"
 :recipe (:ref "7a0345ecff993cfbc889277377ed0c3578c6e7a9"
  :package "emacs-os-commander" :id emacs-os-commander :host github :repo "emacs-os/emacs-os-commander" :type git :protocol https :inherit t))
(emacs-os-mcp :source "EaaLM pins" :directory "emacs-os-mcp"
 :recipe (:ref "4164eb318750cbc3ddc4f5222dc09f41c1397850"
  :package "emacs-os-mcp" :id emacs-os-mcp :host github :repo "emacs-os/emacs-os-mcp" :type git :protocol https :inherit t))
(embr :source "EaaLM pins" :directory "embr"
 :recipe (:ref "47ed2c0334311540fad8710e71d5e1261916483d"
  :package "embr" :id embr :host github :repo "emacs-os/embr.el" :files ("*.el" "*.py" "*.sh") :type git :protocol https :inherit t))
(emms :source "EaaLM pins" :directory "emms"
 :recipe (:ref "6f704fd3c12f35e059700aaeb43ae64c35ad81b2"
  :package "emms" :fetcher git :url "https://git.savannah.gnu.org/git/emms.git" :files (:defaults (:exclude "doc/fdl.texi" "doc/gpl.texi")) :id emms :type git :protocol https :inherit t))
(evil :source "EaaLM pins" :directory "evil"
 :recipe (:ref "76e094309f615594ced89afa7b32c2051715b402"
  :package "evil" :repo "emacs-evil/evil" :fetcher github :files (:defaults "doc/build/texinfo/evil.texi" (:exclude "evil-test-helpers.el")) :id evil :type git :protocol https :inherit t))
(evil-collection :source "EaaLM pins" :directory "evil-collection"
 :recipe (:ref "e3f70c513585086ad83e245829e1de8f72f2de26"
  :package "evil-collection" :fetcher github :repo "emacs-evil/evil-collection" :files (:defaults "modes") :id evil-collection :type git :protocol https :inherit t))
(evil-commentary :source "EaaLM pins" :directory "evil-commentary"
 :recipe (:ref "c5945f28ce47644c828aac1f5f6ec335478d17fb"
  :package "evil-commentary" :repo "linktohack/evil-commentary" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id evil-commentary :type git :protocol https :inherit t))
(evil-matchit :source "EaaLM pins" :directory "evil-matchit"
 :recipe (:ref "9b5218f3ec7f3387ecbc975384e99626b7583688"
  :package "evil-matchit" :fetcher github :repo "redguardtoo/evil-matchit" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id evil-matchit :type git :protocol https :inherit t))
(evil-surround :source "EaaLM pins" :directory "evil-surround"
 :recipe (:ref "e6548372e8359ee55e67d73ca418314086011f1a"
  :package "evil-surround" :repo "emacs-evil/evil-surround" :fetcher github :old-names (surround) :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id evil-surround :type git :protocol https :inherit t))
(flim :source "EaaLM pins" :directory "flim"
 :recipe (:ref "b7265bae4b11a1434f5c0acf78ba13580bf00cfc"
  :package "flim" :fetcher github :repo "emacsmirror/flim" :files ("*.texi" "*.el" (:exclude "md5-dl.el" "md5-el.el" "mel-b-dl.el" "sha1-dl.el" "smtpmail.el")) :id flim :type git :protocol https :inherit t))
(flymake-clippy :source "EaaLM pins" :directory "flymake-clippy"
 :recipe (:ref "5a3873f40f4c4ddfa1fbf2c520a071b5aafb169f"
  :package "flymake-clippy" :fetcher github :repo "mak-kirkland/flymake-clippy" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id flymake-clippy :type git :protocol https :inherit t))
(gdscript-mode :source "EaaLM pins" :directory "emacs-gdscript-mode"
 :recipe (:ref "fc7b7ece95da9ca0ffaafc602ac9c861f533f331"
  :package "gdscript-mode" :fetcher github :repo "godotengine/emacs-gdscript-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id gdscript-mode :type git :protocol https :inherit t))
(goto-chg :source "EaaLM pins" :directory "goto-chg"
 :recipe (:ref "72f556524b88e9d30dc7fc5b0dc32078c166fda7"
  :package "goto-chg" :repo "emacs-evil/goto-chg" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id goto-chg :type git :protocol https :inherit t))
(ht :source "EaaLM pins" :directory "ht"
 :recipe (:ref "1c49aad1c820c86f7ee35bf9fff8429502f60fef"
  :package "ht" :fetcher github :repo "Wilfred/ht.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id ht :type git :protocol https :inherit t))
(jellyfin :source "EaaLM pins" :directory "jellyfin"
 :recipe (:ref "921fd14eb549b4b9468161d9dd1d6780695f84de"
  :package "jellyfin" :id jellyfin :host github :repo "emacs-os/jellyfin.el" :type git :protocol https :inherit t))
(jellyfin-emms-mpv :source "EaaLM pins" :directory "jellyfin-emms-mpv"
 :recipe (:ref "a1a119c900ba0bee84b2a12fe0eac6f6ff46ee4f"
  :package "jellyfin-emms-mpv" :id jellyfin-emms-mpv :host github :repo "emacs-os/jellyfin-emms-mpv.el" :type git :protocol https :inherit t))
(llama :source "EaaLM pins" :directory "llama"
 :recipe (:ref "6850d0c91b629da14fdff2300c222289d1a0029a"
  :package "llama" :fetcher github :repo "tarsius/llama" :files ("llama.el" ".dir-locals.el") :id llama :type git :protocol https :inherit t))
(macrostep :source "EaaLM pins" :directory "macrostep"
 :recipe (:ref "d0928626b4711dcf9f8f90439d23701118724199"
  :package "macrostep" :fetcher github :repo "emacsorphanage/macrostep" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id macrostep :type git :protocol https :inherit t))
(magit :source "EaaLM pins" :directory "magit"
 :recipe (:ref "9829b14d4c138cdf5f804a9fccdc329994cdd37e"
  :package "magit" :fetcher github :repo "magit/magit" :files ("lisp/magit*.el" "lisp/git-*.el" "docs/magit.texi" "docs/AUTHORS.md" "LICENSE" ".dir-locals.el" ("git-hooks" "git-hooks/*") (:exclude "lisp/magit-section.el")) :id magit :type git :protocol https :inherit t))
(magit-section :source "EaaLM pins" :directory "magit"
 :recipe (:ref "9829b14d4c138cdf5f804a9fccdc329994cdd37e"
  :package "magit-section" :fetcher github :repo "magit/magit" :files ("lisp/magit-section.el" "docs/magit-section.texi" "magit-section-pkg.el") :id magit-section :type git :protocol https :inherit t))
(marginalia :source "EaaLM pins" :directory "marginalia"
 :recipe (:ref "381af583d2530796b9955ff2fe0cba3ad3119943"
  :package "marginalia" :repo "minad/marginalia" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id marginalia :type git :protocol https :inherit t))
(minions :source "EaaLM pins" :directory "minions"
 :recipe (:ref "242e82614151b304a597429c06b4265ea6b099b1"
  :package "minions" :fetcher github :repo "tarsius/minions" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id minions :type git :protocol https :inherit t))
(minuet :source "EaaLM pins" :directory "minuet-ai"
 :recipe (:ref "7b9822d97972fd4a936a8ea3826ee8d2f215f5b2"
  :package "minuet" :fetcher github :repo "milanglacier/minuet-ai.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id minuet :type git :protocol https :inherit t))
(modus-themes :source "EaaLM pins" :directory "modus-themes"
 :recipe (:ref "8059d6b1d9ff4a16068710eb5a581b1bdfde6dfc"
  :package "modus-themes" :fetcher github :repo "protesilaos/modus-themes" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id modus-themes :type git :protocol https :inherit t))
(moody :source "EaaLM pins" :directory "moody"
 :recipe (:ref "e7ef0d911e2abd92c8ac630490c97bc754efce21"
  :package "moody" :fetcher github :repo "tarsius/moody" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id moody :type git :protocol https :inherit t))
(mpv-canvas :source "EaaLM pins" :directory "mpv-canvas"
 :recipe (:ref "5405db7e54b4072bc537c74fd9f9359afea6717a"
  :package "mpv-canvas" :id mpv-canvas :host github :repo "emacs-os/mpv-canvas" :files ("*.el" "native/*.c" "native/Makefile") :type git :protocol https :inherit t))
(nerd-icons :source "EaaLM pins" :directory "nerd-icons"
 :recipe (:ref "760ea462e5edd431ec530e4d3a6abb7a4e05f95b"
  :package "nerd-icons" :repo "rainstormstudio/nerd-icons.el" :fetcher github :files (:defaults "data") :id nerd-icons :type git :protocol https :inherit t))
(nerd-icons-completion :source "EaaLM pins" :directory "nerd-icons-completion"
 :recipe (:ref "a0ac2f84a83cc2fe003d7b265b49fcb6e0e8c1f6"
  :package "nerd-icons-completion" :repo "rainstormstudio/nerd-icons-completion" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nerd-icons-completion :type git :protocol https :inherit t))
(nerd-icons-dired :source "EaaLM pins" :directory "nerd-icons-dired"
 :recipe (:ref "104acd8879528b8115589f35f1bbcbe231ad732f"
  :package "nerd-icons-dired" :repo "rainstormstudio/nerd-icons-dired" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nerd-icons-dired :type git :protocol https :inherit t))
(oauth2 :source "EaaLM pins" :directory "oauth2"
 :recipe (:ref "9697975d6c2d721dfe9733f103eb4e5a6f491ad9"
  :package "oauth2" :repo ("https://gitlab.com/manphiz/oauth2" . "oauth2") :tar "0.18.4" :host gnu :files ("*" (:exclude ".git")) :id oauth2 :type git :protocol https :inherit t))
(orderless :source "EaaLM pins" :directory "orderless"
 :recipe (:ref "4ca773f20884ce49d142bd9f45da067edb415473"
  :package "orderless" :repo "oantolin/orderless" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id orderless :type git :protocol https :inherit t))
(org-modern :source "EaaLM pins" :directory "org-modern"
 :recipe (:ref "5133c3ccbc494f51fd687a31166098f33d471c95"
  :package "org-modern" :repo "minad/org-modern" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id org-modern :type git :protocol https :inherit t))
(paredit :source "EaaLM pins" :directory "paredit"
 :recipe (:ref "af075775af91f2dbc63b915d762b4aec092946c4"
  :package "paredit" :fetcher git :url "https://paredit.org/paredit.git" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id paredit :type git :protocol https :inherit t))
(plz :source "EaaLM pins" :directory "plz"
 :recipe (:ref "e2d07838e3b64ee5ebe59d4c3c9011adefb7b58e"
  :package "plz" :repo ("https://github.com/alphapapa/plz.el.git" . "plz") :tar "0.9.1" :host gnu :files ("*" (:exclude ".git" "LICENSE")) :id plz :type git :protocol https :inherit t))
(posframe :source "EaaLM pins" :directory "posframe"
 :recipe (:ref "1a6a25c58559ef43821a071c43b23de5cbc3cc3a"
  :package "posframe" :fetcher github :repo "tumashu/posframe" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id posframe :type git :protocol https :inherit t))
(pulsar :source "EaaLM pins" :directory "pulsar"
 :recipe (:ref "83d53271a0ec2728ef36b45704d47bafd170e814"
  :package "pulsar" :repo ("https://github.com/protesilaos/pulsar" . "pulsar") :tar "1.3.4" :host gnu :files ("*" (:exclude ".git" "COPYING" "doclicense.texi")) :id pulsar :type git :protocol https :inherit t))
(semi :source "EaaLM pins" :directory "semi"
 :recipe (:ref "9904bd849a6243646f4db65d623f2b38b05d79bd"
  :package "semi" :repo "emacsmirror/semi" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id semi :type git :protocol https :inherit t))
(sideline :source "EaaLM pins" :directory "sideline"
 :recipe (:ref "247cd6f6a0a841c5da20b3cc179d77c118641d66"
  :package "sideline" :repo "emacs-sideline/sideline" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id sideline :type git :protocol https :inherit t))
(sideline-flymake :source "EaaLM pins" :directory "sideline-flymake"
 :recipe (:ref "abcd120e14312841c109d13a58e6288f0167abca"
  :package "sideline-flymake" :repo "emacs-sideline/sideline-flymake" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id sideline-flymake :type git :protocol https :inherit t))
(slime :source "EaaLM pins" :directory "slime"
 :recipe (:ref "77e704daee0931afcb137a525c7d011f97f22e0e"
  :package "slime" :fetcher github :repo "slime/slime" :files ("*.el" ("lib" "lib/hyperspec.el") "swank" "*.lisp" "*.asd" "doc/slime.texi" "doc/slime.info" "doc/dir" "ChangeLog" ("contrib" "contrib/*") (:exclude "contrib/test" "contrib/Makefile")) :id slime :type git :protocol https :inherit t))
(spacious-padding :source "EaaLM pins" :directory "spacious-padding"
 :recipe (:ref "50519dfd38d1cceea03dfbef2c5ca5dfe922304f"
  :package "spacious-padding" :repo ("https://github.com/protesilaos/spacious-padding" . "spacious-padding") :tar "0.8.0" :host gnu :files ("*" (:exclude ".git" "COPYING" "doclicense.texi")) :id spacious-padding :type git :protocol https :inherit t))
(terraform-ts-mode :source "EaaLM pins" :directory "terraform-ts-mode"
 :recipe (:ref "7a4e5ab5fa005340af1e41455a7950bc5cd56653"
  :package "terraform-ts-mode" :id terraform-ts-mode :host codeberg :repo "ccbash-oss/terraform-ts-mode" :type git :protocol https :inherit t))
(toc-org :source "EaaLM pins" :directory "toc-org"
 :recipe (:ref "69165018974a82b397d0869f0c7f0bf7d3b4ee07"
  :package "toc-org" :fetcher github :repo "snosov1/toc-org" :old-names (org-toc) :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id toc-org :type git :protocol https :inherit t))
(vertico :source "EaaLM pins" :directory "vertico"
 :recipe (:ref "9ab32eb91b55a07ab5c72d53578f3970a265fe95"
  :package "vertico" :repo "minad/vertico" :files (:defaults "extensions/vertico-*.el") :fetcher github :id vertico :type git :protocol https :inherit t))
(vertico-posframe :source "EaaLM pins" :directory "vertico-posframe"
 :recipe (:ref "bc0d9caf16ecf48605a3f156b8cc559c51959b15"
  :package "vertico-posframe" :repo ("https://github.com/tumashu/vertico-posframe" . "vertico-posframe") :tar "0.9.2" :host gnu :files ("*" (:exclude ".git")) :id vertico-posframe :type git :protocol https :inherit t))
(wanderlust :source "EaaLM pins" :directory "wanderlust"
 :recipe (:ref "5ac0d0b44394a9aa09d6138fb245fbd0f42df83d"
  :package "wanderlust" :fetcher github :repo "emacsmirror/wanderlust" :files ("doc/wl.texi" "doc/wl-ja.texi" "elmo/*.el" "wl/*.el" "etc/icons" (:exclude "elmo/elmo-database.el" "elmo/utf7.el" "wl/wl-dnd.el" "wl/wl-mule.el" "wl/wl-xmas.el")) :id wanderlust :type git :protocol https :inherit t))
(with-editor :source "EaaLM pins" :directory "with-editor"
 :recipe (:ref "af3162ee9a996f415db10bf2ce8f79a1cd42f022"
  :package "with-editor" :fetcher github :repo "magit/with-editor" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id with-editor :type git :protocol https :inherit t))
)
