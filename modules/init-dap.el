;;; init-dap.el --- debug adapters when installed, plain debuggers without -*- lexical-binding: t; no-byte-compile: t; -*-

;;; Commentary:
;;
;; F7 debugs this buffer's program.  If a debug adapter for its language
;; is on the machine, the session is dape's (the Debug Adapter
;; Protocol): breakpoints, stepping, locals, watches, the stack and a
;; REPL in side windows, and each variable's value inline as you step.
;; If the adapter is missing but can be fetched, F7 offers to fetch it,
;; into `dape-adapter-dir' (~/.emacs.d/debug-adapters, untracked).  Say
;; no, or with no adapter at all, F7 is the language's plain debugger
;; as before: gdb, rust-gdb, pdb, jdb, node inspect, ...  C-u F7 is the
;; plain debugger always, for those who'd rather not learn a new tool.
;;
;; The adapters looked for, in order (`eaalm-dape-adapters'), what F7 can
;; fetch (`eaalm-dape-fetchers', also M-x eaalm-dape-fetch), and the plain
;; debugger (`eaalm-debug-plain-debuggers'):
;;
;;   C, C++      gdb 14+ (gdb --interpreter=dap), lldb-dap       gdb
;;   Rust        rust-gdb (Rust's pretty printers), lldb-dap     rust-gdb
;;   Go          delve (fetched: go install), gdb                gdb
;;   Python      debugpy (fetched: pip, its own venv)            pdb
;;   JS, TS      js-debug (fetched; TS runs on node itself,      node inspect
;;               or tsx or ts-node when installed)
;;   Shell       bash-debug (fetched; bundles bashdb)            bash -x
;;   Lua         local-lua-debugger (fetched)                    none
;;   GDScript    the Godot editor's own (F7 offers to open it)   gdscript-mode's
;;   Ruby        rdbg (fetched: gem install debug)               rdbg console
;;   C#          netcoredbg (fetched)                            none
;;   Java        jdtls with java-debug (fetched; then restart    jdb
;;               jdtls: M-x eglot-reconnect)
;;   Elixir      ElixirLS's adapter (fetched)                    iex -S mix
;;
;; F7 fills in the command line and lets you edit it, as F5 does: the
;; adapter, the program, how to build it first (make, cc, cargo build),
;; and to stop at the start when no breakpoint is set.  RET runs it, and
;; the next F7 in the project offers it again.
;;
;; F9 sets or clears a breakpoint on this line, for the debugger in use:
;; GUD's in a GUD session, gdscript-mode's in its own, else dape's.
;;
;; Keys, under GUD's prefix: dape's are C-x C-a and a letter, GUD's
;; C-x C-a and a control letter, so both work.  repeat-mode: after
;; C-x C-a n, n steps again, s steps in, c continues.
;;
;;   C-x C-a d  debug (as F7)        C-x C-a b  breakpoint here
;;   C-x C-a n  next line            C-x C-a s  step in
;;   C-x C-a o  step out             C-x C-a c  continue
;;   C-x C-a u  run to point         C-x C-a r  restart
;;   C-x C-a x  evaluate             C-x C-a w  watch the expression
;;   C-x C-a e  conditional break    C-x C-a l  log point
;;   C-x C-a <  up the stack         C-x C-a >  down
;;   C-x C-a i  the info windows     C-x C-a R  the REPL
;;   C-x C-a B  remove breakpoints   C-x C-a q  quit

;;; Code:

;; Repeatable command groups: dape's stepping keys, and Emacs's own
;; (C-x o o, C-x u u).
(use-package repeat
  :ensure nil
  :defer 1
  :config
  (repeat-mode 1))

(use-package dape
  :ensure t
  :defer 1
  :preface
  (defvar dape-configs)
  (defvar dape-command)
  (defvar dape-history)
  (defvar dape-key-prefix)
  (defvar dape-global-map)
  (defvar dape-adapter-dir)
  (defvar dape--breakpoints)
  (defvar gud-global-map)
  (defvar eglot-autostart-servers)
  (declare-function gdscript-godot-open-project-in-editor "gdscript-godot" ())
  (declare-function gdscript-debug-toggle-breakpoint "gdscript-debug" ())
  (declare-function gud-break "gud" (arg))
  (declare-function gud-remove "gud" (arg))
  (defvar gud-comint-buffer)
  (defvar gud-minor-mode)
  (defvar gdb-breakpoints-list)
  (defvar eaalm-dape-adapters
    '(((c-mode c-ts-mode c++-mode c++-ts-mode) gdb lldb-dap)
      ((rust-mode rust-ts-mode) rust-gdb lldb-dap)
      ((go-mode go-ts-mode) dlv gdb-go)
      ((python-mode python-ts-mode) debugpy)
      ((js-mode js-ts-mode) js-debug-node)
      ((typescript-mode typescript-ts-mode tsx-ts-mode)
       js-debug-tsx js-debug-ts-node js-debug-node)
      ((sh-mode bash-ts-mode) bash-debug)
      ((lua-mode lua-ts-mode) lua-local)
      ((gdscript-mode gdscript-ts-mode) godot)
      ((ruby-mode ruby-ts-mode) rdbg)
      ((csharp-mode csharp-ts-mode) netcoredbg)
      ((java-mode java-ts-mode) jdtls)
      ((elixir-mode elixir-ts-mode) elixir-ls))
    "Debug adapters per language: (MODES CONFIGS...), the first usable used.
CONFIGS are names in `dape-configs'; one is usable when its adapter is
installed (its `ensure' passes).")
  (defvar eaalm-dape-fetchers
    '((debugpy :configs (debugpy debugpy-module) :needs ("python3")
               :prompt "Fetch debugpy for dape (pip, into its own venv)"
               :script "python3 -m venv %1$s && \
%1$s/bin/python -m pip install --upgrade debugpy")
      (dlv :configs (dlv) :needs ("go")
           :prompt "Fetch delve for dape (go install)"
           :script "GOBIN=%1$s/bin go install \
github.com/go-delve/delve/cmd/dlv@latest")
      (js-debug :configs (js-debug-node js-debug-ts-node js-debug-tsx
                                        js-debug-node-attach js-debug-chrome)
                :needs ("node" "curl" "tar")
                :prompt "Fetch js-debug for dape (its GitHub release)"
                :script "tag=$(curl -fsSLI -o /dev/null -w '%%{url_effective}' \
https://github.com/microsoft/vscode-js-debug/releases/latest) && \
tag=${tag##*/} && rm -rf %1$s && mkdir -p %1$s && \
curl -fsSL https://github.com/microsoft/vscode-js-debug/releases/download/\
$tag/js-debug-dap-$tag.tar.gz | tar -xz -C %1$s --strip-components=1")
      (bash-debug :configs (bash-debug) :needs ("node" "curl" "unzip")
                  :prompt "Fetch bash-debug for dape (Open VSX)"
                  :open-vsx "rogalmic/bash-debug")
      (lua-local :configs (lua-local) :needs ("node" "curl" "unzip")
                 :prompt "Fetch local-lua-debugger for dape (Open VSX)"
                 :open-vsx "tomblind/local-lua-debugger-vscode")
      (godot :configs (godot) :needs ("godot")
             :prompt "Open the Godot editor, for dape to attach to"
             :command gdscript-godot-open-project-in-editor
             :then "F7 again once the editor is up"
             :installed eaalm-dape-godot-running-p)
      (rdbg :configs (rdbg) :needs ("gem")
            :prompt "Fetch rdbg for dape (gem install --user-install debug)"
            :script "gem install --user-install debug"
            :installed eaalm-dape-rdbg-installed-p)
      (netcoredbg :configs (netcoredbg) :needs ("dotnet" "curl" "tar")
                  :prompt "Fetch netcoredbg for dape (its GitHub release)"
                  :script "rm -rf %1$s && mkdir -p %1$s && \
url=https://github.com/Samsung/netcoredbg/releases/latest/download && \
if [ \"$(uname)\" = Darwin ]; then curl -fsSL -o %1$s.zip \
$url/netcoredbg-osx-arm64.zip && tar -xf %1$s.zip -C %1$s \
--strip-components=1 netcoredbg && rm %1$s.zip; else curl -fsSL \
$url/netcoredbg-linux-%2$s.tar.gz | tar -xz -C %1$s --strip-components=1; fi")
      (java-debug :configs (jdtls) :needs ("jdtls" "curl")
                  :prompt "Fetch java-debug for dape and jdtls (Maven Central)"
                  :script "mkdir -p %1$s && v=$(curl -fsSL \
https://repo1.maven.org/maven2/com/microsoft/java/\
com.microsoft.java.debug.plugin/maven-metadata.xml | \
sed -n 's:.*<release>\\(.*\\)</release>.*:\\1:p') && \
curl -fsSL -o %1$s/java-debug.jar https://repo1.maven.org/maven2/com/\
microsoft/java/com.microsoft.java.debug.plugin/$v/\
com.microsoft.java.debug.plugin-$v.jar"
                  :done eaalm-dape-java-debug-register)
      (elixir-ls :configs (elixir-ls) :needs ("elixir" "curl" "unzip")
                 :prompt "Fetch ElixirLS for dape (its GitHub release)"
                 :script "tag=$(curl -fsSLI -o /dev/null -w '%%{url_effective}' \
https://github.com/elixir-lsp/elixir-ls/releases/latest) && \
tag=${tag##*/} && curl -fsSL -o %1$s.zip https://github.com/elixir-lsp/\
elixir-ls/releases/download/$tag/elixir-ls-$tag.zip && rm -rf %1$s && \
unzip -q %1$s.zip -d %1$s && rm %1$s.zip && chmod +x %1$s/*.sh"))
    "Debug adapters F7 can fetch: (ID . PLIST), into `dape-adapter-dir'/ID.
:configs   the configs in `dape-configs' it serves
:needs     programs that must be on PATH to fetch and run it
:prompt    what F7 asks, without the question mark
:script    a shell command line: %1$s is its directory, %2$s the CPU
           (amd64 or arm64)
:open-vsx  instead, an extension NAMESPACE/NAME on Open VSX
:command   instead, a command to run
:then      what to say once :command ran
:installed a predicate; by default, its directory exists
:done      a function to call once fetched")
  (defvar eaalm-debug-plain-debuggers
    '(((rust-mode rust-ts-mode) eaalm-rust-gdb "rust-gdb")
      ((python-mode python-ts-mode) pdb "pdb")
      ((java-mode java-ts-mode) jdb "jdb")
      ((js-mode js-ts-mode typescript-mode typescript-ts-mode tsx-ts-mode)
       eaalm-node-inspect "node inspect")
      ((sh-mode bash-ts-mode) eaalm-bash-trace "bash -x")
      ((ruby-mode ruby-ts-mode) eaalm-rdbg-console "the rdbg console")
      ((elixir-mode elixir-ts-mode) eaalm-iex-mix "iex -S mix")
      ((gdscript-mode gdscript-ts-mode) gdscript-godot-run-project-debug
       "gdscript-mode's debugger")
      ((c-mode c-ts-mode c++-mode c++-ts-mode go-mode go-ts-mode) gdb "gdb"))
    "Debuggers without an adapter, per language: (MODES COMMAND NAME).")
  (defvar eaalm-dape-commands nil
    "The last F7 command line per project: an alist (ROOT . STRING).")
  (defvar eaalm-dape-main-breakpoint nil
    "The breakpoint on Go's main.main that F7 set for this session, or nil.")
  (defvar eaalm-debug-prefix-map nil
    "The keymap on C-x C-a: dape's keys, then GUD's.")
  (defvar eaalm-dape-fetch-declined nil
    "Adapters (ids in `eaalm-dape-fetchers') F7 won't offer again this session.")

;;;; Which adapter

  (defun eaalm-dape-language ()
    "Return this buffer's entry in `eaalm-dape-adapters', or nil."
    (seq-find (lambda (entry) (apply #'derived-mode-p (car entry)))
              eaalm-dape-adapters))
  (defun eaalm-dape-usable-p (name)
    "Return t if the dape config NAME's adapter is installed."
    (when-let* ((config (alist-get name dape-configs)))
      (and (dape--config-ensure config) t)))
  (defun eaalm-dape-plain ()
    "Return this buffer's entry in `eaalm-debug-plain-debuggers', or nil."
    (seq-find (lambda (entry) (apply #'derived-mode-p (car entry)))
              eaalm-debug-plain-debuggers))

;;;; Fetching adapters

  (defun eaalm-dape-fetched (file)
    "Return FILE in `dape-adapter-dir' if it is executable, else nil."
    (let ((file (expand-file-name file dape-adapter-dir)))
      (and (file-executable-p file) file)))
  (defun eaalm-dape-fetcher-directory (id)
    "Return the directory the adapter ID is fetched into."
    (expand-file-name (symbol-name id) dape-adapter-dir))
  (defun eaalm-dape-fetcher-for (name)
    "Return the entry of `eaalm-dape-fetchers' serving the config NAME, or nil."
    (seq-find (lambda (fetcher) (memq name (plist-get (cdr fetcher) :configs)))
              eaalm-dape-fetchers))
  (defun eaalm-dape-fetcher-installed-p (fetcher)
    "Return t if FETCHER's adapter is already there."
    (let ((installed (plist-get (cdr fetcher) :installed)))
      (if installed
          (and (funcall installed) t)
        (file-directory-p (eaalm-dape-fetcher-directory (car fetcher))))))
  (defun eaalm-dape-fetcher-ready-p (fetcher)
    "Return t if FETCHER can run here: what it needs is on PATH."
    (seq-every-p #'executable-find (plist-get (cdr fetcher) :needs)))
  (defun eaalm-dape-fetch-script (fetcher)
    "Return the shell command line that fetches FETCHER's adapter."
    (let ((dir (shell-quote-argument
                (eaalm-dape-fetcher-directory (car fetcher))))
          (open-vsx (plist-get (cdr fetcher) :open-vsx)))
      (format (or (plist-get (cdr fetcher) :script)
                  (concat "url=$(curl -fsSL https://open-vsx.org/api/"
                          open-vsx " | node -pe 'JSON.parse(require(\"fs\")"
                          ".readFileSync(0)).files.download') && "
                          "curl -fsSL -o %1$s.vsix \"$url\" && rm -rf %1$s && "
                          "unzip -q %1$s.vsix -d %1$s && rm %1$s.vsix"))
              dir
              (if (string-prefix-p "aarch64" system-configuration)
                  "arm64"
                "amd64"))))
  (defun eaalm-dape-fetch (id)
    "Fetch the debug adapter ID (see `eaalm-dape-fetchers') for dape.
It goes in `dape-adapter-dir', away from the system and the projects."
    (interactive
     (list (intern (completing-read
                    "Fetch debug adapter: "
                    (mapcar (lambda (fetcher) (symbol-name (car fetcher)))
                            eaalm-dape-fetchers)
                    nil t))))
    (require 'dape)
    (let* ((fetcher (assq id eaalm-dape-fetchers))
           (plist (cdr fetcher))
           (missing (seq-remove #'executable-find (plist-get plist :needs))))
      (cond
       (missing
        (user-error "Fetching %s needs %s on PATH" id
                    (mapconcat #'identity missing ", ")))
       ((plist-get plist :command)
        (call-interactively (plist-get plist :command))
        (when-let* ((then (plist-get plist :then)))
          (message "%s" then)))
       (t
        (make-directory dape-adapter-dir t)
        (let* ((default-directory (expand-file-name "~/"))
               (name (format "*fetch %s*" id))
               (buffer (compilation-start (eaalm-dape-fetch-script fetcher) nil
                                          (lambda (_mode) name))))
          (with-current-buffer buffer
            (add-hook 'compilation-finish-functions
                      (lambda (buffer status)
                        (if (not (string-prefix-p "finished" status))
                            (message "Fetching %s failed (see %s)" id name)
                          (quit-windows-on buffer t)
                          (when-let* ((done (plist-get plist :done)))
                            (funcall done))
                          (message "%s fetched: F7 debugs with dape" id)))
                      nil t)))))))
  (defun eaalm-dape-otherwise (name)
    "Return what F7 debugs with if the config NAME is out, to tell the user."
    (let ((next (seq-find #'eaalm-dape-usable-p
                          (cdr (memq name (cdr (eaalm-dape-language)))))))
      (cond (next (format "dape with %s" next))
            ((nth 2 (eaalm-dape-plain)))
            (t "no debugger"))))
  (defun eaalm-dape-offer-fetch (name)
    "Offer to fetch the adapter of config NAME; return t if fetching.
Only when it is missing, can be fetched here, and wasn't declined this
session: a no means the next adapter, or the plain debugger."
    (when-let* ((fetcher (eaalm-dape-fetcher-for name))
                ((not (memq (car fetcher) eaalm-dape-fetch-declined)))
                ((not (eaalm-dape-fetcher-installed-p fetcher)))
                ((eaalm-dape-fetcher-ready-p fetcher)))
      (if (y-or-n-p (format "%s? (no: %s) "
                            (plist-get (cdr fetcher) :prompt)
                            (eaalm-dape-otherwise name)))
          (progn (eaalm-dape-fetch (car fetcher)) t)
        (push (car fetcher) eaalm-dape-fetch-declined)
        nil)))
  (defun eaalm-dape-choose ()
    "Return the dape config to debug this buffer with, or `fetching'.
The first usable config of its language wins; on the way, F7 offers
to fetch a missing adapter (`fetching' if it does).  nil means none."
    (require 'dape)
    (catch 'done
      (dolist (name (cdr (eaalm-dape-language)))
        (cond ((eaalm-dape-usable-p name) (throw 'done name))
              ((eaalm-dape-offer-fetch name) (throw 'done 'fetching))))))

;;;; Where the fetched adapters are

  (defun eaalm-dape-debugpy-python ()
    "Return the Python that runs debugpy: the fetched one, else python3."
    (or (eaalm-dape-fetched "debugpy/bin/python")
        (executable-find "python3")
        "python"))
  (defun eaalm-dape-dlv ()
    "Return the delve to run: the fetched one, else dlv on PATH."
    (or (eaalm-dape-fetched "dlv/bin/dlv") "dlv"))
  (defun eaalm-dape-netcoredbg ()
    "Return the netcoredbg to run: the fetched one, else netcoredbg on PATH."
    (or (eaalm-dape-fetched "netcoredbg/netcoredbg") "netcoredbg"))
  (defun eaalm-dape-rdbg ()
    "Return the rdbg to run: on PATH, else in the user's gem directory."
    (or (executable-find "rdbg")
        (when (executable-find "ruby")
          (let ((file (expand-file-name
                       "bin/rdbg"
                       (shell-command-to-string
                        "ruby -e 'print Gem.user_dir'"))))
            (and (file-executable-p file) file)))
        "rdbg"))
  (defun eaalm-dape-lua ()
    "Return the Lua for local-lua-debugger: the newest it supports, 5.4 down.
Its debugger assigns to loop variables, which Lua 5.5 made constant."
    (or (seq-some #'executable-find
                  '("lua5.4" "lua54" "lua5.3" "lua53" "lua5.2" "lua5.1"
                    "lua51" "luajit"))
        "lua"))
  (defun eaalm-dape-rdbg-installed-p ()
    "Return t if rdbg is installed."
    (not (equal (eaalm-dape-rdbg) "rdbg")))
  (defun eaalm-dape-elixir-ls ()
    "Return the fetched ElixirLS debug adapter."
    (expand-file-name "elixir-ls/debug_adapter.sh" dape-adapter-dir))
  (defun eaalm-dape-godot-running-p ()
    "Return t if a Godot editor's debug adapter listens on port 6006."
    (condition-case nil
        (progn (delete-process
                (make-network-process :name "godot-probe" :host "127.0.0.1"
                                      :service 6006 :noquery t))
               t)
      (error nil)))
  (defun eaalm-dape-java-debug-register ()
    "Make jdtls load the fetched java-debug, which dape's jdtls config uses.
A jdtls already running needs a restart (\\[eglot-reconnect])."
    (let ((jar (expand-file-name "java-debug/java-debug.jar" dape-adapter-dir)))
      (when (and (file-exists-p jar) (boundp 'eglot-autostart-servers))
        (setf (alist-get '(java-ts-mode java-mode) eglot-autostart-servers
                         nil nil #'equal)
              (list (list "jdtls" :initializationOptions
                          (list :bundles (vector jar))))))))

;;;; The command line F7 offers

  (defun eaalm-dape-compiled-p (file)
    "Return t if FILE is a program a compiler wrote: an ELF or a Mach-O."
    (and (file-regular-p file)
         (with-temp-buffer
           (set-buffer-multibyte nil)
           (insert-file-contents-literally file nil 0 4)
           (member (buffer-string)
                   '("\177ELF" "\317\372\355\376" "\312\376\272\276")))
         t))
  (defun eaalm-dape-c-program (file)
    "Return the file to build a C or C++ program as: FILE, or FILE.debug.
FILE when nothing has that name, or a program a compiler wrote, which
a build may replace.  Anything else called FILE (a launcher script, a
directory) is the project's own, and the build must not overwrite it."
    (let ((program file)
          (n 0))
      (while (and (file-exists-p program) (not (eaalm-dape-compiled-p program)))
        (setq n (1+ n)
              program (format "%s.debug%s" file (if (= n 1) "" n))))
      program))
  (defun eaalm-dape-c-options ()
    "Return dape options to build and debug this C or C++ file's program.
A Makefile in the project builds it with make; otherwise every source
file of this one's language in its directory, compiled with -g -O0
into a file that is not the project's (`eaalm-dape-c-program').  File
names are quoted for the shell: a directory may have a space in it."
    (let* ((root (dape-command-cwd))
           (makefile (seq-some (lambda (file)
                                 (file-exists-p (expand-file-name file root)))
                               '("GNUmakefile" "makefile" "Makefile")))
           (name (expand-file-name (file-name-base buffer-file-name)))
           (program (file-relative-name
                     (if makefile name (eaalm-dape-c-program name))
                     root))
           (dir (file-relative-name default-directory root)))
      (list :program (if (file-name-directory program)
                         program
                       (concat "./" program))
            'compile (if makefile
                         "make"
                       (format "%s -g -O0 -Wall -o %s %s*.%s"
                               (if (derived-mode-p 'c++-mode 'c++-ts-mode)
                                   "c++"
                                 "cc")
                               (shell-quote-argument program)
                               (if (equal dir "./")
                                   ""
                                 (shell-quote-argument dir))
                               (shell-quote-argument
                                (file-name-extension buffer-file-name)))))))
  (defun eaalm-dape-cargo-root ()
    "Return the Cargo package's directory, for dape, or signal an error."
    (or (when-let* ((root (eaalm-cargo-root))) (expand-file-name root))
        (user-error "Not in a Cargo package")))
  (defun eaalm-dape-cargo-binary ()
    "Return the Cargo package's debug binary, for dape."
    (or (eaalm-cargo-binary (eaalm-dape-cargo-root))
        (user-error "No binary target in this Cargo package")))
  (defun eaalm-dape-project-python ()
    "Return the Python to run the program: the project's venv's, else python3."
    (let ((root (dape-command-cwd)))
      (or (seq-find #'file-executable-p
                    (mapcar (lambda (venv)
                              (expand-file-name (concat venv "/bin/python") root))
                            '(".venv" "venv")))
          (executable-find "python3")
          "python")))
  (defun eaalm-dape-no-breakpoints-p ()
    "Return t if no breakpoint is set: on a line or a function.
Exception filters do not count."
    (not (seq-some (lambda (breakpoint)
                     (or (dape--source-breakpoint-p breakpoint)
                         (dape--function-breakpoint-p breakpoint)))
                   dape--breakpoints)))
  (defun eaalm-dape-break-at-main ()
    "Break at Go's main.main for this session, as F7 stops at main elsewhere.
delve's own stopOnEntry stops in the runtime, before any Go code.  The
breakpoint shows with the others and goes when the session ends."
    (setq eaalm-dape-main-breakpoint
          (make-dape--function-breakpoint :name "main.main"))
    (push eaalm-dape-main-breakpoint dape--breakpoints)
    (add-hook 'dape-active-mode-hook #'eaalm-dape-main-breakpoint-remove))
  (defun eaalm-dape-main-breakpoint-remove (&optional now)
    "Remove the breakpoint `eaalm-dape-break-at-main' set, once dape is done.
With NOW non-nil, remove it even while a session runs."
    (when (or now (not (bound-and-true-p dape-active-mode)))
      ;; Dropped from the list, without dape's UI update: the session's
      ;; connection may be closing, and a function breakpoint has no
      ;; overlay to remove.
      (setq dape--breakpoints (delq eaalm-dape-main-breakpoint dape--breakpoints)
            eaalm-dape-main-breakpoint nil)
      (remove-hook 'dape-active-mode-hook #'eaalm-dape-main-breakpoint-remove)))
  (defun eaalm-dape-options (name)
    "Return the options F7 offers for the dape config NAME in this buffer.
Each stops at the start of the program when no breakpoint is set; Go
does through `eaalm-dape-break-at-main'.  Configs not named here run with
dape's defaults."
    (let ((stop (eaalm-dape-no-breakpoints-p)))
      (pcase name
        ('gdb (append (eaalm-dape-c-options)
                      (list :stopAtBeginningOfMainSubprogram stop)))
        ('lldb-dap (if (derived-mode-p 'rust-mode 'rust-ts-mode)
                       (list :program (eaalm-dape-cargo-binary)
                             'compile "cargo build"
                             'command-cwd (eaalm-dape-cargo-root))
                     (eaalm-dape-c-options)))
        ('rust-gdb (list :program (eaalm-dape-cargo-binary)
                         'compile "cargo build"
                         :stopAtBeginningOfMainSubprogram stop))
        ('gdb-go (list :stopAtBeginningOfMainSubprogram stop))
        ('debugpy (list :program (dape-buffer-default)
                        :python (eaalm-dape-project-python)
                        :stopOnEntry stop))
        ((or 'js-debug-node 'js-debug-ts-node 'js-debug-tsx)
         (list :program (dape-buffer-default) :stopOnEntry stop))
        ('lua-local (list :stopOnEntry stop))
        ('netcoredbg (list :stopAtEntry stop))
        ('elixir-ls (list :stopOnEntry stop)))))
  (defun eaalm-dape-remembered (name)
    "Return the last F7 command for config NAME in this project, as dape's.
The value is (NAME . OPTIONS), for `dape-command'; nil if there is none."
    (when-let* ((string (cdr (assoc (dape-command-cwd) eaalm-dape-commands)))
                (form (ignore-errors (car (read-from-string
                                           (concat "(" string ")")))))
                ((eq (car form) name))
                ((cl-evenp (length (cdr form)))))
      (cons name (eaalm-dape-refresh-stop (cdr form) (eaalm-dape-options name)))))
  (defun eaalm-dape-refresh-stop (options fresh)
    "Return OPTIONS with its stop-at-the-start option as in FRESH.
A remembered line keeps what was typed, but whether to stop at the start
depends on the breakpoints set now."
    (let ((keys '(:stopAtBeginningOfMainSubprogram :stopOnEntry :stopAtEntry))
          (result (copy-sequence options)))
      (dolist (key keys)
        (cl-remf result key))
      (dolist (key keys result)
        (when (plist-member fresh key)
          (setq result (append result (list key (plist-get fresh key))))))))
  (defun eaalm-dape-compile-done (buffer)
    "Close the build BUFFER that succeeded, window and all.
For `dape-compile-hook'."
    (quit-windows-on buffer t))
  (defun eaalm-dape-start (name)
    "Start dape with config NAME, its command line filled in to edit."
    ;; A launch that never became a session (a build that failed) may
    ;; have left its breakpoint on main.main; this launch decides anew.
    (when (and eaalm-dape-main-breakpoint
               (not (bound-and-true-p dape-active-mode)))
      (eaalm-dape-main-breakpoint-remove t))
    (let ((root (dape-command-cwd))
          (dape-command (or (eaalm-dape-remembered name)
                            (cons name (eaalm-dape-options name)))))
      (when (and (eq name 'dlv) (eaalm-dape-no-breakpoints-p))
        (eaalm-dape-break-at-main))
      ;; A prompt left with C-g, or answered with what dape refuses (no
      ;; such adapter): no session comes to take the breakpoint away.
      (condition-case err
          (call-interactively #'dape)
        ((quit error)
         (eaalm-dape-main-breakpoint-remove t)
         (signal (car err) (cdr err))))
      (when (car dape-history)
        (setf (alist-get root eaalm-dape-commands nil nil #'equal)
              (car dape-history)))))

;;;; Without an adapter: the plain debuggers

  (defun eaalm-debug-comint (name command)
    "Run COMMAND, a shell command line, in a comint buffer *NAME*.
From this buffer's directory.  A debugger still running in *NAME* would
be shown in place of COMMAND, so it is ended first, after asking."
    (let* ((args (split-string-shell-command command))
           (directory default-directory)
           (buffer (get-buffer-create (format "*%s*" name)))
           (process (get-buffer-process buffer)))
      (when (process-live-p process)
        (unless (y-or-n-p (format "A %s session is running; end it? " name))
          (user-error "Still debugging in %s" (buffer-name buffer)))
        (delete-process process))
      ;; The buffer may be left from another project.
      (with-current-buffer buffer
        (setq default-directory directory))
      (pop-to-buffer
       (apply #'make-comint-in-buffer name buffer (car args) nil (cdr args)))))
  (defun eaalm-debug-file ()
    "Return this buffer's file, relative to its directory, for a command line."
    (shell-quote-argument (file-name-nondirectory buffer-file-name)))
  (defun eaalm-node-inspect (command)
    "Debug a JavaScript or TypeScript file with COMMAND, node's own debugger."
    (interactive (list (read-shell-command "Run node inspect (like this): "
                                           (concat "node inspect "
                                                   (eaalm-debug-file)))))
    (eaalm-debug-comint "node inspect" command))
  (defun eaalm-bash-trace (command)
    "Trace a shell script with COMMAND, each line shown as it runs."
    (interactive (list (read-shell-command "Trace (like this): "
                                           (concat "bash -x " (eaalm-debug-file)))))
    (compile command t))
  (defun eaalm-rdbg-console (command)
    "Debug a Ruby file with COMMAND, the rdbg console."
    (interactive (list (read-shell-command "Run rdbg (like this): "
                                           (concat "rdbg " (eaalm-debug-file)))))
    (eaalm-debug-comint "rdbg" command))
  (defun eaalm-iex-mix (command)
    "Run the Mix project under COMMAND, IEx, where IEx.break! breaks."
    (interactive (list (read-shell-command "Run IEx (like this): "
                                           "iex -S mix")))
    (let ((default-directory (if-let* ((project (project-current)))
                                 (project-root project)
                               default-directory)))
      (eaalm-debug-comint "iex" command)))
  (defun eaalm-gud-live-p ()
    "Return t if a GUD session (gdb, pdb, jdb, ...) is running."
    (and (boundp 'gud-comint-buffer)
         (buffer-live-p gud-comint-buffer)
         (get-buffer-process gud-comint-buffer)
         t))
  (defun eaalm-gdb-breakpoint-here-p ()
    "Return t if gdb has a breakpoint on this line."
    (let ((file (and buffer-file-name (file-truename buffer-file-name)))
          (line (number-to-string (line-number-at-pos))))
      (and file
           (boundp 'gdb-breakpoints-list)
           (seq-some (lambda (entry)
                       (let ((fullname (alist-get 'fullname (cdr entry))))
                         (and fullname
                              (equal (file-truename fullname) file)
                              (equal (alist-get 'line (cdr entry)) line))))
                     gdb-breakpoints-list)
           t)))
  (defun eaalm-gdscript-debug-live-p ()
    "Return t if gdscript-mode's own debugger has a game connected."
    (and (bound-and-true-p gdscript-server-clients) t))
  (defun eaalm-debug-breakpoint (&optional clear)
    "Set or clear a breakpoint on this line, for the debugger in use.
In a GUD session, GUD's: gdb toggles; pdb, jdb and the rest set it, and
CLEAR (\\[universal-argument]) clears it.  In gdscript-mode's own
debugger, its breakpoint.  Otherwise dape's, set before or during a
session: the next \\[eaalm-debug] uses it."
    (interactive "P")
    (cond
     ((eaalm-gud-live-p)
      (if (or clear
              (and (eq (buffer-local-value 'gud-minor-mode gud-comint-buffer)
                       'gdbmi)
                   (eaalm-gdb-breakpoint-here-p)))
          (gud-remove 1)
        (gud-break 1)))
     ((and (eaalm-gdscript-debug-live-p)
           (derived-mode-p 'gdscript-mode 'gdscript-ts-mode))
      (gdscript-debug-toggle-breakpoint))
     (t (call-interactively #'dape-breakpoint-toggle))))
  (defun eaalm-debug-plain-start ()
    "Debug this buffer's program in its language's plain debugger."
    (if-let* ((entry (eaalm-dape-plain)))
        (call-interactively (nth 1 entry))
      (let ((names (cdr (eaalm-dape-language))))
        (user-error "No debugger for %s without an adapter%s" major-mode
                    (cond ((seq-some #'eaalm-dape-fetcher-for names)
                           " (M-x eaalm-dape-fetch fetches one)")
                          (names (format " (install one for %s)"
                                         (mapconcat #'symbol-name names " or ")))
                          (t ""))))))
  (defun eaalm-debug (&optional plain)
    "Debug this buffer's program: in dape when an adapter is installed.
Offer to fetch a missing adapter first.  Without one, or with PLAIN
\(\\[universal-argument]), in the language's plain debugger: gdb,
rust-gdb, pdb, jdb, node inspect, ..."
    (interactive "P")
    (let ((name (and (not plain) (eaalm-dape-language) (eaalm-dape-choose)))
          (mode major-mode)
          (names (cdr (eaalm-dape-language))))
      (cond
       ((eq name 'fetching))
       (name (eaalm-dape-start name))
       (t
        (eaalm-debug-plain-start)
        (when (and names (not plain))
          (message "No debug adapter here for %s (dape looks for %s)"
                   mode (mapconcat #'symbol-name names ", ")))))))
  :bind (("<f7>" . eaalm-debug)
         ("<f9>" . eaalm-debug-breakpoint))
  :config
  ;; GUD and dape both take C-x C-a, and the last loaded wins: bind it
  ;; to both maps, dape's first, so C-x C-a C-b breaks in GUD and C-x C-a
  ;; b in dape.  Composed, not parented: dape's map is also its repeat
  ;; map, and GUD's C-n there would steal next-line after C-x C-a b.
  (require 'gud)
  (setq eaalm-debug-prefix-map
        (make-composed-keymap (list dape-global-map gud-global-map)))
  (when dape-key-prefix
    (global-set-key dape-key-prefix eaalm-debug-prefix-map))
  (keymap-set dape-global-map "d" #'eaalm-debug)
  ;; A build that succeeds gets out of the way, window and all (a failed
  ;; one stays; warnings are in the code anyway, from the server).
  (add-hook 'dape-compile-hook #'eaalm-dape-compile-done)
  ;; Rust through gdb's own adapter, with Rust's pretty printers.
  (setf (alist-get 'rust-gdb dape-configs)
        `(modes (rust-mode rust-ts-mode)
          ensure ,(plist-get (alist-get 'gdb dape-configs) 'ensure)
          command "rust-gdb"
          command-args ("--interpreter=dap")
          command-cwd eaalm-dape-cargo-root
          compile "cargo build"
          :request "launch"
          :program eaalm-dape-cargo-binary
          :args []
          :stopAtBeginningOfMainSubprogram nil))
  ;; Lua through local-lua-debugger, on the newest Lua it supports.
  (let ((dir (expand-file-name "lua-local/extension" dape-adapter-dir)))
    (setf (alist-get 'lua-local dape-configs)
          `(modes (lua-mode lua-ts-mode)
            ensure ,(lambda (config)
                      (dape-ensure-command config)
                      (unless (file-exists-p (car (plist-get config 'command-args)))
                        (user-error "local-lua-debugger is not fetched")))
            command "node"
            command-args (,(expand-file-name "extension/debugAdapter.js" dir))
            :type "lua-local"
            :request "launch"
            :cwd dape-cwd
            :program (:lua eaalm-dape-lua :file dape-buffer-default)
            :extensionPath ,dir
            :stopOnEntry nil)))
  ;; Elixir through ElixirLS's adapter, running the Mix project.
  (setf (alist-get 'elixir-ls dape-configs)
        '(modes (elixir-mode elixir-ts-mode)
          ensure dape-ensure-command
          command eaalm-dape-elixir-ls
          command-cwd dape-command-cwd
          :type "mix_task"
          :request "launch"
          :task "run"
          :taskArgs []
          :projectDir dape-command-cwd
          :stopOnEntry nil))
  ;; Godot's adapter is the editor: usable only while it runs.
  (when-let* ((config (alist-get 'godot dape-configs)))
    (setf (alist-get 'godot dape-configs)
          (plist-put (copy-sequence config) 'ensure
                     (lambda (_config)
                       (unless (eaalm-dape-godot-running-p)
                         (user-error "The Godot editor is not running"))))))
  ;; Fetched copies first, when there are.
  (dolist (pair '((debugpy . eaalm-dape-debugpy-python)
                  (debugpy-module . eaalm-dape-debugpy-python)
                  (dlv . eaalm-dape-dlv)
                  (netcoredbg . eaalm-dape-netcoredbg)
                  (rdbg . eaalm-dape-rdbg)))
    (when-let* ((config (alist-get (car pair) dape-configs)))
      (setf (alist-get (car pair) dape-configs)
            (plist-put (copy-sequence config) 'command (cdr pair)))))
  (eaalm-dape-java-debug-register))

(provide 'init-dap)

;;; init-dap.el ends here
