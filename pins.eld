;; EaaLM's stable packages: a lock file for Elpaca.  -*- mode: lisp-data -*-
;; Written by M-x eaalm-pins-latest and M-x eaalm-pins-installed.
(
(aio :source "EaaLM pins" :directory "emacs-aio"
 :recipe (:ref "a20c99aafef021b77b0a00735659142d4cf49682"
  :package "aio" :fetcher github :repo "skeeto/emacs-aio" :files ("aio.el" "README.md" "UNLICENSE") :id aio :type git :protocol https :inherit t))
(apel :source "EaaLM pins" :directory "apel"
 :recipe (:ref "e4b0ac3d3e2b0aca3ffee425f60539788b51a931"
  :package "apel" :fetcher github :repo "emacsmirror/apel" :version-regexp "ignore-all-tags" :files ("alist.el" "apel-ver.el" "apel.el" "atype.el" "broken.el" "calist.el" "emu.el" "filename.el" "inv-23.el" "invisible.el" "mcharset.el" "mcs-20.el" "mcs-e20.el" "mule-caesar.el" "path-util.el" "pccl-20.el" "pccl.el" "pces-20.el" "pces-e20.el" "pces.el" "pcustom.el" "poe.el" "poem-e20.el" "poem-e20_3.el" "poem.el" "product.el" "pym.el" "richtext.el" "static.el") :id apel :type git :protocol https :inherit t))
(apheleia :source "EaaLM pins" :directory "apheleia"
 :recipe (:ref "664fcfd3ec8f868169609c03ca3f8e54d897c27a"
  :package "apheleia" :fetcher github :repo "radian-software/apheleia" :files (:defaults ("scripts" "scripts/formatters")) :id apheleia :type git :protocol https :inherit t))
(auctex :source "EaaLM pins" :directory "auctex"
 :recipe (:ref "7a5c50d4f730b82b836aeacefecbd972c89f44e4"
  :package "auctex" :repo "emacs-straight/auctex" :tar "14.2.0" :host github :branch "master" :files ("*" (:exclude ".git" ".github")) :id auctex :type git :protocol https :inherit t))
(avy :source "EaaLM pins" :directory "avy"
 :recipe (:ref "933d1f36cca0f71e4acb5fac707e9ae26c536264"
  :package "avy" :repo "abo-abo/avy" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id avy :type git :protocol https :inherit t))
(clojure-ts-mode :source "EaaLM pins" :directory "clojure-ts-mode"
 :recipe (:ref "88f3404d702bac7cef7ad995cc10baedea1559d7"
  :package "clojure-ts-mode" :repo "clojure-emacs/clojure-ts-mode" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id clojure-ts-mode :type git :protocol https :inherit t))
(closql :source "EaaLM pins" :directory "closql"
 :recipe (:ref "5e34a2300e149cefcba65cd683ca4294b57cdae6"
  :package "closql" :fetcher github :repo "magit/closql" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id closql :type git :protocol https :inherit t))
(code-cells :source "EaaLM pins" :directory "code-cells"
 :recipe (:ref "b99013b81712edbb94fdb57cce083d32ad06fbb8"
  :package "code-cells" :fetcher github :repo "astoff/code-cells.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id code-cells :type git :protocol https :inherit t))
(commenter :source "EaaLM pins" :directory "commenter"
 :recipe (:ref "6d1885419434ba779270c6fda0e30d390bb074bd"
  :package "commenter" :fetcher github :repo "yuutayamada/commenter" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id commenter :type git :protocol https :inherit t))
(compat :source "EaaLM pins" :directory "compat"
 :recipe (:ref "90880f81419577e1d3f68424d2a3adf31e6d663e"
  :package "compat" :repo ("https://github.com/emacs-compat/compat" . "compat") :tar "31.1.0.0" :host gnu :files ("*" (:exclude ".git")) :id compat :type git :protocol https :inherit t))
(concurrent :source "EaaLM pins" :directory "emacs-deferred"
 :recipe (:ref "2239671d94b38d92e9b28d4e12fd79814cfb9c16"
  :package "concurrent" :repo "kiwanami/emacs-deferred" :fetcher github :files ("concurrent.el") :id concurrent :type git :protocol https :inherit t))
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
(ctable :source "EaaLM pins" :directory "emacs-ctable"
 :recipe (:ref "48b73742757a3ae5736d825fe49e00034cc453b5"
  :package "ctable" :repo "kiwanami/emacs-ctable" :fetcher github :files ("ctable.el") :id ctable :type git :protocol https :inherit t))
(dape :source "EaaLM pins" :directory "dape"
 :recipe (:ref "d4c2a119198362103f44a38e864da59d1d56ef16"
  :package "dape" :repo ("https://github.com/svaante/dape" . "dape") :tar "0.28.0" :host gnu :files ("*" (:exclude ".git")) :id dape :type git :protocol https :inherit t))
(dart-ts-mode :source "EaaLM pins" :directory "dart-ts-mode"
 :recipe (:ref "e4a32507ace42953d882bb12f8def0935a424b66"
  :package "dart-ts-mode" :id dart-ts-mode :host github :repo "50ways2sayhard/dart-ts-mode" :type git :protocol https :inherit t))
(dash :source "EaaLM pins" :directory "dash"
 :recipe (:ref "d746dd9edcb67a108818beb0cdc78dc1cb466832"
  :package "dash" :fetcher github :repo "magnars/dash.el" :files ("dash.el" "dash.texi") :id dash :type git :protocol https :inherit t))
(deferred :source "EaaLM pins" :directory "emacs-deferred"
 :recipe (:ref "2239671d94b38d92e9b28d4e12fd79814cfb9c16"
  :package "deferred" :repo "kiwanami/emacs-deferred" :fetcher github :files ("deferred.el") :id deferred :type git :protocol https :inherit t))
(denote :source "EaaLM pins" :directory "denote"
 :recipe (:ref "d8f64b69ee8309e679fd1ff55e516e49cfeb705f"
  :package "denote" :repo ("https://github.com/protesilaos/denote" . "denote") :tar "4.3.1" :host gnu :files ("*" (:exclude ".git" "COPYING" "doclicense.texi")) :id denote :type git :protocol https :inherit t))
(diff-hl :source "EaaLM pins" :directory "diff-hl"
 :recipe (:ref "768b8f16943a85e096930ac0b5982ef681fcef30"
  :package "diff-hl" :fetcher github :repo "dgutov/diff-hl" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id diff-hl :type git :protocol https :inherit t))
(docker :source "EaaLM pins" :directory "docker"
 :recipe (:ref "5c2f3ab6c95a7570c34847868f44d85e1f595930"
  :package "docker" :fetcher github :repo "Silex/docker.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id docker :type git :protocol https :inherit t))
(eat :source "EaaLM pins" :directory "eat"
 :recipe (:ref "c8d54d649872bfe7b2b9f49ae5c2addbf12d3b99"
  :package "eat" :repo ("https://codeberg.org/akib/emacs-eat" . "eat") :tar "0.9.4" :host nongnu :files ("*" (:exclude ".git")) :id eat :type git :protocol https :inherit t))
(ef-themes :source "EaaLM pins" :directory "ef-themes"
 :recipe (:ref "0682217085244de7b3e8aba81496abe4b70a61bd"
  :package "ef-themes" :repo ("https://github.com/protesilaos/ef-themes" . "ef-themes") :tar "2.3.0" :host gnu :files ("*" (:exclude ".git" "COPYING" "doclicense.texi" "contrast-ratios.org")) :id ef-themes :type git :protocol https :inherit t))
(elcava :source "EaaLM pins" :directory "elcava"
 :recipe (:ref "0d5c85fc12afbc1168470972f44da8d7afd21d6f"
  :package "elcava" :id elcava :host github :repo "emacs-os/elcava" :type git :protocol https :inherit t))
(eldoc-box :source "EaaLM pins" :directory "eldoc-box"
 :recipe (:ref "67dba0862dd1fc3effe8230e13fc0c407876bf6d"
  :package "eldoc-box" :repo "casouri/eldoc-box" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id eldoc-box :type git :protocol https :inherit t))
(elfeed :source "EaaLM pins" :directory "elfeed"
 :recipe (:ref "d76d43699a1348077bada2c4a313f256f8b377c3"
  :package "elfeed" :fetcher github :repo "emacs-elfeed/elfeed" :files (:defaults "README.md") :id elfeed :type git :protocol https :inherit t))
(elm-mode :source "EaaLM pins" :directory "elm-mode"
 :recipe (:ref "90b72cd2c9bc4506f531bcdcd73fa2530d9f4f7c"
  :package "elm-mode" :fetcher github :repo "jcollard/elm-mode" :files (:defaults "elm.tags") :id elm-mode :type git :protocol https :inherit t))
(elpaca :source "EaaLM pins" :directory "elpaca"
 :recipe (:ref "c16559abef25f0210b36dc1c789d2632d1b39d7f"
  :package "elpaca" :id elpaca :repo "https://github.com/progfolio/elpaca.git" :inherit ignore :files (:defaults "elpaca-test.el" (:exclude "extensions")) :build (:not elpaca-activate) :type git :protocol https))
(elpaca-use-package :source "EaaLM pins" :directory "elpaca"
 :recipe (:ref "c16559abef25f0210b36dc1c789d2632d1b39d7f"
  :package "elpaca-use-package" :wait t :repo "https://github.com/progfolio/elpaca.git" :files ("extensions/elpaca-use-package.el") :main "extensions/elpaca-use-package.el" :build (:not elpaca-source elpaca-build-docs) :id elpaca-use-package :type git :protocol https :inherit t))
(emacs-os-commander :source "EaaLM pins" :directory "emacs-os-commander"
 :recipe (:ref "a5bd8a824aba2b6825db44389c96f3ec415b464a"
  :package "emacs-os-commander" :id emacs-os-commander :host github :repo "emacs-os/emacs-os-commander" :type git :protocol https :inherit t))
(emacs-os-mcp :source "EaaLM pins" :directory "emacs-os-mcp"
 :recipe (:ref "d6556ab5d6aa4b6eb6a2dd2c2d5dc7418c6a265a"
  :package "emacs-os-mcp" :id emacs-os-mcp :host github :repo "emacs-os/emacs-os-mcp" :type git :protocol https :inherit t))
(emacsql :source "EaaLM pins" :directory "emacsql"
 :recipe (:ref "7a4c607912c8fdd1fca4def4915d68f43b12d4da"
  :package "emacsql" :fetcher github :repo "magit/emacsql" :files (:defaults "README.org") :id emacsql :type git :protocol https :inherit t))
(embark :source "EaaLM pins" :directory "embark"
 :recipe (:ref "87e53827cf6659dcc4ac4e54be9af34aeca44f6e"
  :package "embark" :repo "oantolin/embark" :fetcher github :files ("embark.el" "embark-org.el" "embark.texi") :id embark :type git :protocol https :inherit t))
(embark-consult :source "EaaLM pins" :directory "embark"
 :recipe (:ref "87e53827cf6659dcc4ac4e54be9af34aeca44f6e"
  :package "embark-consult" :repo "oantolin/embark" :fetcher github :files ("embark-consult.el") :id embark-consult :type git :protocol https :inherit t))
(embr :source "EaaLM pins" :directory "embr"
 :recipe (:ref "47ed2c0334311540fad8710e71d5e1261916483d"
  :package "embr" :id embr :host github :repo "emacs-os/embr.el" :files ("*.el" "*.py" "*.sh") :type git :protocol https :inherit t))
(emms :source "EaaLM pins" :directory "emms"
 :recipe (:ref "6f704fd3c12f35e059700aaeb43ae64c35ad81b2"
  :package "emms" :fetcher git :url "https://git.savannah.gnu.org/git/emms.git" :files (:defaults (:exclude "doc/fdl.texi" "doc/gpl.texi")) :id emms :type git :protocol https :inherit t))
(envrc :source "EaaLM pins" :directory "envrc"
 :recipe (:ref "8c12cccbf4b2647db7b339157ca40e006486f6ab"
  :package "envrc" :fetcher github :repo "purcell/envrc" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id envrc :type git :protocol https :inherit t))
(epc :source "EaaLM pins" :directory "emacs-epc"
 :recipe (:ref "e1bfa5ca163273859336e3cc89b4b6460f7f8cda"
  :package "epc" :repo "kiwanami/emacs-epc" :fetcher github :files ("epc.el" "epcs.el") :id epc :type git :protocol https :inherit t))
(ess :source "EaaLM pins" :directory "ESS"
 :recipe (:ref "bb8f50f08798928c71fce20c7ea92fa16dbece0a"
  :package "ess" :repo "emacs-ess/ESS" :fetcher github :files ("lisp/*.el" "doc/ess.texi" ("etc" "etc/*") ("obsolete" "lisp/obsolete/*") (:exclude "etc/other")) :id ess :type git :protocol https :inherit t))
(esxml :source "EaaLM pins" :directory "esxml"
 :recipe (:ref "6a375888a74b7563eb53176aad81faee8b858189"
  :package "esxml" :fetcher github :repo "tali713/esxml" :files ("esxml.el" "esxml-query.el") :id esxml :type git :protocol https :inherit t))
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
(evil-org :source "EaaLM pins" :directory "evil-org-mode"
 :recipe (:ref "ad6608f6ef77f761ae1b95991887e1711f5ff003"
  :package "evil-org" :fetcher github :repo "Somelauw/evil-org-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id evil-org :type git :protocol https :inherit t))
(evil-surround :source "EaaLM pins" :directory "evil-surround"
 :recipe (:ref "e6548372e8359ee55e67d73ca418314086011f1a"
  :package "evil-surround" :repo "emacs-evil/evil-surround" :fetcher github :old-names (surround) :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id evil-surround :type git :protocol https :inherit t))
(evil-terminal-cursor-changer :source "EaaLM pins" :directory "evil-terminal-cursor-changer"
 :recipe (:ref "5557d7e5c011962a06663924a26ca36af1ad5f84"
  :package "evil-terminal-cursor-changer" :fetcher github :repo "7696122/evil-terminal-cursor-changer" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id evil-terminal-cursor-changer :type git :protocol https :inherit t))
(f :source "EaaLM pins" :directory "f"
 :recipe (:ref "931b6d0667fe03e7bf1c6c282d6d8d7006143c52"
  :package "f" :fetcher github :repo "rejeep/f.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id f :type git :protocol https :inherit t))
(flim :source "EaaLM pins" :directory "flim"
 :recipe (:ref "b7265bae4b11a1434f5c0acf78ba13580bf00cfc"
  :package "flim" :fetcher github :repo "emacsmirror/flim" :files ("*.texi" "*.el" (:exclude "md5-dl.el" "md5-el.el" "mel-b-dl.el" "sha1-dl.el" "smtpmail.el")) :id flim :type git :protocol https :inherit t))
(flutter :source "EaaLM pins" :directory "flutter"
 :recipe (:ref "13c0c7c604f67f32ec658f94a3c846ad6e718428"
  :package "flutter" :repo "amake/flutter.el" :fetcher github :files ("flutter.el" "flutter-project.el" "flutter-l10n.el") :id flutter :type git :protocol https :inherit t))
(flymake-clippy :source "EaaLM pins" :directory "flymake-clippy"
 :recipe (:ref "5a3873f40f4c4ddfa1fbf2c520a071b5aafb169f"
  :package "flymake-clippy" :fetcher github :repo "mak-kirkland/flymake-clippy" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id flymake-clippy :type git :protocol https :inherit t))
(forge :source "EaaLM pins" :directory "forge"
 :recipe (:ref "03a764463ec231ce799a87e6f17848b26a09a803"
  :package "forge" :fetcher github :repo "magit/forge" :files ("lisp/*.el" "docs/*.texi" ".dir-locals.el") :id forge :type git :protocol https :inherit t))
(gdscript-mode :source "EaaLM pins" :directory "emacs-gdscript-mode"
 :recipe (:ref "fc7b7ece95da9ca0ffaafc602ac9c861f533f331"
  :package "gdscript-mode" :fetcher github :repo "godotengine/emacs-gdscript-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id gdscript-mode :type git :protocol https :inherit t))
(geiser :source "EaaLM pins" :directory "geiser"
 :recipe (:ref "0365a23e2fd090188aad02540b862db372085911"
  :package "geiser" :fetcher codeberg :repo "geiser/geiser" :files ("elisp/*.el" "doc/dir" "doc/geiser.texi") :id geiser :type git :protocol https :inherit t))
(geiser-guile :source "EaaLM pins" :directory "guile"
 :recipe (:ref "fd732bfb4c7c7881ab50bf58c15c9348bd1840db"
  :package "geiser-guile" :fetcher codeberg :repo "geiser/guile" :files (:defaults ("src" "src/*")) :id geiser-guile :type git :protocol https :inherit t))
(ghub :source "EaaLM pins" :directory "ghub"
 :recipe (:ref "70dd359e81fdf242eada02f8f7ba976165b5e70b"
  :package "ghub" :fetcher github :repo "magit/ghub" :files ("lisp/*.el" "docs/*.texi" ".dir-locals.el") :id ghub :type git :protocol https :inherit t))
(gleam-ts-mode :source "EaaLM pins" :directory "gleam-mode"
 :recipe (:ref "0249335394d97b9abf8ffab546ce1b9df92c5f0f"
  :package "gleam-ts-mode" :fetcher github :repo "gleam-lang/gleam-mode" :files ("gleam-ts-mode.el") :id gleam-ts-mode :type git :protocol https :inherit t))
(goto-chg :source "EaaLM pins" :directory "goto-chg"
 :recipe (:ref "72f556524b88e9d30dc7fc5b0dc32078c166fda7"
  :package "goto-chg" :repo "emacs-evil/goto-chg" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id goto-chg :type git :protocol https :inherit t))
(haskell-mode :source "EaaLM pins" :directory "haskell-mode"
 :recipe (:ref "8fe60e6bb8c80d05aea30c6254aecb3ca74b3fe8"
  :package "haskell-mode" :repo "haskell/haskell-mode" :fetcher github :files (:defaults "NEWS" "logo.svg") :id haskell-mode :type git :protocol https :inherit t))
(hcl-mode :source "EaaLM pins" :directory "hcl-mode"
 :recipe (:ref "1da895ed75d28d9f87cbf9b74f075d90ba31c0ed"
  :package "hcl-mode" :repo "hcl-emacs/hcl-mode" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id hcl-mode :type git :protocol https :inherit t))
(ht :source "EaaLM pins" :directory "ht"
 :recipe (:ref "1c49aad1c820c86f7ee35bf9fff8429502f60fef"
  :package "ht" :fetcher github :repo "Wilfred/ht.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id ht :type git :protocol https :inherit t))
(inheritenv :source "EaaLM pins" :directory "inheritenv"
 :recipe (:ref "b9e67cc20c069539698a9ac54d0e6cc11e616c6f"
  :package "inheritenv" :fetcher github :repo "purcell/inheritenv" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id inheritenv :type git :protocol https :inherit t))
(jellyfin :source "EaaLM pins" :directory "jellyfin"
 :recipe (:ref "921fd14eb549b4b9468161d9dd1d6780695f84de"
  :package "jellyfin" :id jellyfin :host github :repo "emacs-os/jellyfin.el" :type git :protocol https :inherit t))
(jellyfin-emms-mpv :source "EaaLM pins" :directory "jellyfin-emms-mpv"
 :recipe (:ref "a1a119c900ba0bee84b2a12fe0eac6f6ff46ee4f"
  :package "jellyfin-emms-mpv" :id jellyfin-emms-mpv :host github :repo "emacs-os/jellyfin-emms-mpv.el" :type git :protocol https :inherit t))
(jinx :source "EaaLM pins" :directory "jinx"
 :recipe (:ref "bccb08062a3372629015bcd2c197490b7d005f37"
  :package "jinx" :repo "minad/jinx" :files (:defaults "jinx-mod.c" "emacs-module.h") :fetcher github :id jinx :type git :protocol https :inherit t))
(julia-mode :source "EaaLM pins" :directory "julia-emacs"
 :recipe (:ref "1b5a4c2f5b7c3f842785985bf8778b8805cc6766"
  :package "julia-mode" :repo "JuliaEditorSupport/julia-emacs" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id julia-mode :type git :protocol https :inherit t))
(julia-repl :source "EaaLM pins" :directory "julia-repl"
 :recipe (:ref "7c818163388c732aeaee0b629b4559e5087c00ba"
  :package "julia-repl" :fetcher github :repo "tpapp/julia-repl" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id julia-repl :type git :protocol https :inherit t))
(julia-ts-mode :source "EaaLM pins" :directory "julia-ts-mode"
 :recipe (:ref "d53fb5b2c7e83223dcd8c7ae6bd5e1abf18665f6"
  :package "julia-ts-mode" :repo "JuliaEditorSupport/julia-ts-mode" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id julia-ts-mode :type git :protocol https :inherit t))
(just-mode :source "EaaLM pins" :directory "just-mode"
 :recipe (:ref "5513ab0350d2701a94deb8cafef57d3c369a5e9b"
  :package "just-mode" :repo "leon-barrett/just-mode.el" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id just-mode :type git :protocol https :inherit t))
(kotlin-ts-mode :source "EaaLM pins" :directory "emacs-kotlin-ts-mode"
 :recipe (:ref "292c9a05ff2243c39a48201b277840b1d25e1ea0"
  :package "kotlin-ts-mode" :fetcher gitlab :repo "bricka/emacs-kotlin-ts-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id kotlin-ts-mode :type git :protocol https :inherit t))
(kubed :source "EaaLM pins" :directory "kubed"
 :recipe (:ref "80fe51f8bb76533b04e2c26f29dbcab1aca07ea9"
  :package "kubed" :repo ("https://git.sr.ht/~eshel/kubed" . "kubed") :tar "0.7.1" :host gnu :files ("*" (:exclude ".git")) :id kubed :type git :protocol https :inherit t))
(llama :source "EaaLM pins" :directory "llama"
 :recipe (:ref "6850d0c91b629da14fdff2300c222289d1a0029a"
  :package "llama" :fetcher github :repo "tarsius/llama" :files ("llama.el" ".dir-locals.el") :id llama :type git :protocol https :inherit t))
(macrostep :source "EaaLM pins" :directory "macrostep"
 :recipe (:ref "d0928626b4711dcf9f8f90439d23701118724199"
  :package "macrostep" :fetcher github :repo "emacsorphanage/macrostep" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id macrostep :type git :protocol https :inherit t))
(magit :source "EaaLM pins" :directory "magit"
 :recipe (:ref "9829b14d4c138cdf5f804a9fccdc329994cdd37e"
  :package "magit" :fetcher github :repo "magit/magit" :files ("lisp/magit*.el" "lisp/git-*.el" "docs/magit.texi" "docs/AUTHORS.md" "LICENSE" ".dir-locals.el" ("githooks" "githooks/*") (:exclude "lisp/magit-section.el")) :id magit :type git :protocol https :inherit t))
(magit-section :source "EaaLM pins" :directory "magit"
 :recipe (:ref "9829b14d4c138cdf5f804a9fccdc329994cdd37e"
  :package "magit-section" :fetcher github :repo "magit/magit" :files ("lisp/magit-section.el" "docs/magit-section.texi") :id magit-section :type git :protocol https :inherit t))
(marginalia :source "EaaLM pins" :directory "marginalia"
 :recipe (:ref "381af583d2530796b9955ff2fe0cba3ad3119943"
  :package "marginalia" :fetcher github :repo "minad/marginalia" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id marginalia :type git :protocol https :inherit t))
(markdown-mode :source "EaaLM pins" :directory "markdown-mode"
 :recipe (:ref "6a3ba88f18e0b3d4a736e2490d795a9b03967d85"
  :package "markdown-mode" :fetcher github :repo "jrblevin/markdown-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id markdown-mode :type git :protocol https :inherit t))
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
(multiple-cursors :source "EaaLM pins" :directory "multiple-cursors"
 :recipe (:ref "a2babbea61afecb00db118c79d4afec5b0ead44d"
  :package "multiple-cursors" :fetcher github :repo "magnars/multiple-cursors.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id multiple-cursors :type git :protocol https :inherit t))
(nasm-mode :source "EaaLM pins" :directory "nasm-mode"
 :recipe (:ref "fab76d8e092419c341b6240fcc7123975db177e1"
  :package "nasm-mode" :repo "skeeto/nasm-mode" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nasm-mode :type git :protocol https :inherit t))
(neocaml :source "EaaLM pins" :directory "neocaml"
 :recipe (:ref "7f97cfe837f0083c390a565a79e158f76e169ffd"
  :package "neocaml" :repo "bbatsov/neocaml" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id neocaml :type git :protocol https :inherit t))
(nerd-icons :source "EaaLM pins" :directory "nerd-icons"
 :recipe (:ref "760ea462e5edd431ec530e4d3a6abb7a4e05f95b"
  :package "nerd-icons" :repo "rainstormstudio/nerd-icons.el" :fetcher github :files (:defaults "data") :id nerd-icons :type git :protocol https :inherit t))
(nerd-icons-completion :source "EaaLM pins" :directory "nerd-icons-completion"
 :recipe (:ref "a0ac2f84a83cc2fe003d7b265b49fcb6e0e8c1f6"
  :package "nerd-icons-completion" :repo "rainstormstudio/nerd-icons-completion" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nerd-icons-completion :type git :protocol https :inherit t))
(nerd-icons-dired :source "EaaLM pins" :directory "nerd-icons-dired"
 :recipe (:ref "104acd8879528b8115589f35f1bbcbe231ad732f"
  :package "nerd-icons-dired" :repo "rainstormstudio/nerd-icons-dired" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nerd-icons-dired :type git :protocol https :inherit t))
(nginx-mode :source "EaaLM pins" :directory "nginx-mode"
 :recipe (:ref "c4ac5de975d65c84893a130a470af32a48b0b66c"
  :package "nginx-mode" :fetcher github :repo "ajc/nginx-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nginx-mode :type git :protocol https :inherit t))
(nim-mode :source "EaaLM pins" :directory "nim-mode"
 :recipe (:ref "4502f83fbbd262a8a7e014db9affcbf05c8a1e79"
  :package "nim-mode" :fetcher github :repo "nim-lang/nim-mode" :old-names (nimrod-mode) :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nim-mode :type git :protocol https :inherit t))
(nix-ts-mode :source "EaaLM pins" :directory "nix-ts-mode"
 :recipe (:ref "09c89886a22b8e37ac0de9210ff5b2b79c520fd7"
  :package "nix-ts-mode" :fetcher github :repo "nix-community/nix-ts-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nix-ts-mode :type git :protocol https :inherit t))
(notmuch :source "EaaLM pins" :directory "notmuch"
 :recipe (:ref "cee41bccc054617b0cffe12759b209ff66066563"
  :package "notmuch" :fetcher git :url "https://git.notmuchmail.org/git/notmuch" :files ("emacs/*.el" "emacs/*.svg") :id notmuch :host github :repo "notmuch/notmuch" :branch "release" :type git :protocol https :inherit t))
(nov :source "EaaLM pins" :directory "nov"
 :recipe (:ref "ac62554d90a24939b980a3a43564c2bc093fcf2b"
  :package "nov" :fetcher git :url "https://depp.brause.cc/nov.el.git" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id nov :type git :protocol https :inherit t))
(oauth2 :source "EaaLM pins" :directory "oauth2"
 :recipe (:ref "9697975d6c2d721dfe9733f103eb4e5a6f491ad9"
  :package "oauth2" :repo ("https://gitlab.com/manphiz/oauth2" . "oauth2") :tar "0.19" :host gnu :files ("*" (:exclude ".git")) :id oauth2 :type git :protocol https :inherit t))
(olivetti :source "EaaLM pins" :directory "olivetti"
 :recipe (:ref "d2ccae56b442d9c5b06dd2481057abbd7eb82551"
  :package "olivetti" :fetcher github :repo "rnkn/olivetti" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id olivetti :type git :protocol https :inherit t))
(orderless :source "EaaLM pins" :directory "orderless"
 :recipe (:ref "4ca773f20884ce49d142bd9f45da067edb415473"
  :package "orderless" :repo "oantolin/orderless" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id orderless :type git :protocol https :inherit t))
(org-modern :source "EaaLM pins" :directory "org-modern"
 :recipe (:ref "5133c3ccbc494f51fd687a31166098f33d471c95"
  :package "org-modern" :repo "minad/org-modern" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id org-modern :type git :protocol https :inherit t))
(paredit :source "EaaLM pins" :directory "paredit"
 :recipe (:ref "af075775af91f2dbc63b915d762b4aec092946c4"
  :package "paredit" :fetcher git :url "https://paredit.org/paredit.git" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id paredit :type git :protocol https :inherit t))
(password-store :source "EaaLM pins" :directory "password-store"
 :recipe (:ref "f554f7974def2e25babfc4c5d15524acb01f42f7"
  :package "password-store" :fetcher git :url "https://git.zx2c4.com/password-store" :files ("contrib/emacs/password-store*.el") :id password-store :type git :protocol https :inherit t))
(pdf-tools :source "EaaLM pins" :directory "pdf-tools"
 :recipe (:ref "365f88238f46f9b1425685562105881800f10386"
  :package "pdf-tools" :fetcher github :repo "vedang/pdf-tools" :files (:defaults "README" ("build" "Makefile") ("build" "server")) :id pdf-tools :type git :protocol https :inherit t))
(plz :source "EaaLM pins" :directory "plz"
 :recipe (:ref "e2d07838e3b64ee5ebe59d4c3c9011adefb7b58e"
  :package "plz" :repo ("https://github.com/alphapapa/plz.el.git" . "plz") :tar "0.9.1" :host gnu :files ("*" (:exclude ".git" "LICENSE")) :id plz :type git :protocol https :inherit t))
(posframe :source "EaaLM pins" :directory "posframe"
 :recipe (:ref "1a6a25c58559ef43821a071c43b23de5cbc3cc3a"
  :package "posframe" :fetcher github :repo "tumashu/posframe" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id posframe :type git :protocol https :inherit t))
(pulsar :source "EaaLM pins" :directory "pulsar"
 :recipe (:ref "83d53271a0ec2728ef36b45704d47bafd170e814"
  :package "pulsar" :repo ("https://github.com/protesilaos/pulsar" . "pulsar") :tar "1.4.1" :host gnu :files ("*" (:exclude ".git" "COPYING" "doclicense.texi")) :id pulsar :type git :protocol https :inherit t))
(racket-mode :source "EaaLM pins" :directory "racket-mode"
 :recipe (:ref "e129a55709d5a00dbb13af72ba296061920c93aa"
  :package "racket-mode" :fetcher github :repo "greghendershott/racket-mode" :files (:defaults "*.rkt" ("racket" "racket/*") (:exclude "racket/example/*" "racket/test/*")) :id racket-mode :type git :protocol https :inherit t))
(reformatter :source "EaaLM pins" :directory "emacs-reformatter"
 :recipe (:ref "284a5e6df7d700082f96eac83a6cab9c2677dfa3"
  :package "reformatter" :repo "purcell/emacs-reformatter" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id reformatter :type git :protocol https :inherit t))
(s :source "EaaLM pins" :directory "s"
 :recipe (:ref "d7c04b84d03481a1ed62ee13dbe595224ccbe57c"
  :package "s" :fetcher github :repo "magnars/s.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id s :type git :protocol https :inherit t))
(scala-ts-mode :source "EaaLM pins" :directory "scala-ts-mode"
 :recipe (:ref "a1f25865a3c2772b91f5bf95457411b45244ea1e"
  :package "scala-ts-mode" :fetcher github :repo "KaranAhlawat/scala-ts-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id scala-ts-mode :type git :protocol https :inherit t))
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
  :package "spacious-padding" :repo ("https://github.com/protesilaos/spacious-padding" . "spacious-padding") :tar "0.9.1" :host gnu :files ("*" (:exclude ".git" "COPYING" "doclicense.texi")) :id spacious-padding :type git :protocol https :inherit t))
(sql-indent :source "EaaLM pins" :directory "sql-indent"
 :recipe (:ref "2ed4c6a26b8f3d651ac6231eaafb2565d77c918b"
  :package "sql-indent" :repo ("https://github.com/alex-hhh/emacs-sql-indent" . "sql-indent") :tar "1.7" :host gnu :files ("*" (:exclude ".git")) :id sql-indent :type git :protocol https :inherit t))
(swift-mode :source "EaaLM pins" :directory "swift-mode"
 :recipe (:ref "158abad032d2562e3736ff65a0fc7876a1bbbf73"
  :package "swift-mode" :repo "swift-emacs/swift-mode" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id swift-mode :type git :protocol https :inherit t))
(tablist :source "EaaLM pins" :directory "tablist"
 :recipe (:ref "01f065e387ffe6b7a41f180f257cd12551c7a9c2"
  :package "tablist" :fetcher github :repo "emacsorphanage/tablist" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id tablist :type git :protocol https :inherit t))
(tempel :source "EaaLM pins" :directory "tempel"
 :recipe (:ref "9299c5d0f35dbb02de2565404a082224c4d11654"
  :package "tempel" :repo "minad/tempel" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id tempel :type git :protocol https :inherit t))
(terraform-ts-mode :source "EaaLM pins" :directory "terraform-ts-mode"
 :recipe (:ref "7a4e5ab5fa005340af1e41455a7950bc5cd56653"
  :package "terraform-ts-mode" :id terraform-ts-mode :host codeberg :repo "ccbash-oss/terraform-ts-mode" :type git :protocol https :inherit t))
(toc-org :source "EaaLM pins" :directory "toc-org"
 :recipe (:ref "69165018974a82b397d0869f0c7f0bf7d3b4ee07"
  :package "toc-org" :fetcher github :repo "snosov1/toc-org" :old-names (org-toc) :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id toc-org :type git :protocol https :inherit t))
(treepy :source "EaaLM pins" :directory "treepy"
 :recipe (:ref "806c000bd40153d17dfa5709c6d19546d507a416"
  :package "treepy" :fetcher github :repo "volrath/treepy.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id treepy :type git :protocol https :inherit t))
(verb :source "EaaLM pins" :directory "verb"
 :recipe (:ref "8eca8cdb9eaebc49a7da068c74cfe52f2d37d76e"
  :package "verb" :repo "federicotdn/verb" :fetcher github :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id verb :type git :protocol https :inherit t))
(vertico :source "EaaLM pins" :directory "vertico"
 :recipe (:ref "9ab32eb91b55a07ab5c72d53578f3970a265fe95"
  :package "vertico" :repo "minad/vertico" :files (:defaults "extensions/vertico-*.el") :fetcher github :id vertico :type git :protocol https :inherit t))
(vertico-posframe :source "EaaLM pins" :directory "vertico-posframe"
 :recipe (:ref "bc0d9caf16ecf48605a3f156b8cc559c51959b15"
  :package "vertico-posframe" :repo ("https://github.com/tumashu/vertico-posframe" . "vertico-posframe") :tar "0.9.2" :host gnu :files ("*" (:exclude ".git")) :id vertico-posframe :type git :protocol https :inherit t))
(vundo :source "EaaLM pins" :directory "vundo"
 :recipe (:ref "21f12a71e415dce8959f8891398f7292807be79a"
  :package "vundo" :repo ("https://github.com/casouri/vundo" . "vundo") :tar "2.4.0" :host gnu :files ("*" (:exclude ".git" "test")) :id vundo :type git :protocol https :inherit t))
(wanderlust :source "EaaLM pins" :directory "wanderlust"
 :recipe (:ref "5ac0d0b44394a9aa09d6138fb245fbd0f42df83d"
  :package "wanderlust" :fetcher github :repo "emacsmirror/wanderlust" :files ("doc/wl.texi" "doc/wl-ja.texi" "elmo/*.el" "wl/*.el" "etc/icons" (:exclude "elmo/elmo-database.el" "elmo/utf7.el" "wl/wl-dnd.el" "wl/wl-mule.el" "wl/wl-xmas.el")) :id wanderlust :type git :protocol https :inherit t))
(with-editor :source "EaaLM pins" :directory "with-editor"
 :recipe (:ref "af3162ee9a996f415db10bf2ce8f79a1cd42f022"
  :package "with-editor" :fetcher github :repo "magit/with-editor" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id with-editor :type git :protocol https :inherit t))
(yaml :source "EaaLM pins" :directory "yaml"
 :recipe (:ref "5546f36bde24a9a8c1934e0f6ce205cd41d72537"
  :package "yaml" :fetcher github :repo "zkry/yaml.el" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id yaml :type git :protocol https :inherit t))
(zig-ts-mode :source "EaaLM pins" :directory "zig-ts-mode"
 :recipe (:ref "4c03d52bd1e7f1b5601c638bff109b6e763b1cab"
  :package "zig-ts-mode" :fetcher codeberg :repo "meow_king/zig-ts-mode" :files ("*.el" "*.el.in" "dir" "*.info" "*.texi" "*.texinfo" "doc/dir" "doc/*.info" "doc/*.texi" "doc/*.texinfo" "lisp/*.el" "docs/dir" "docs/*.info" "docs/*.texi" "docs/*.texinfo" (:exclude ".dir-locals.el" "test.el" "tests.el" "*-test.el" "*-tests.el" "LICENSE" "README*" "*-pkg.el")) :id zig-ts-mode :type git :protocol https :inherit t))
)
