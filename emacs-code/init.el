;;; init.el --- coding profile: evil, eglot, treesit, Magit -*- lexical-binding: t -*-
;; Start with: emacs --init-directory ~/.config/emacs-code
;; Keys follow nvim/init.lua so the same muscle memory works in both.

;;; Packages
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)
(require 'use-package)
(setq use-package-always-ensure t)

;;; Basics
(set-language-environment "UTF-8")
(prefer-coding-system 'utf-8)
(let ((cache (expand-file-name "~/.cache/emacs-code/")))
  (make-directory cache t)
  (setq backup-directory-alist `(("." . ,cache))
        auto-save-file-name-transforms `((".*" ,cache t))
        custom-file (concat cache "custom.el")))
(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)
(global-auto-revert-mode 1)
(electric-pair-mode 1)
(setq ring-bell-function #'ignore
      use-short-answers t
      scroll-margin 8
      scroll-conservatively 101
      display-line-numbers-type 'relative)
(setq-default indent-tabs-mode nil
              tab-width 4)

(add-hook 'prog-mode-hook
          (lambda ()
            (display-line-numbers-mode 1)
            (hl-line-mode 1)
            (setq truncate-lines t
                  show-trailing-whitespace t)))

;;; Look
;; The theme lives in the writing profile; load it from there instead of copying it.
(add-to-list 'custom-theme-load-path
             (expand-file-name "../emacs/themes" (file-truename user-emacs-directory)))
(load-theme 'celeste t)
(set-face-attribute 'default nil :family "JetBrainsMono Nerd Font" :height 115)

(use-package nerd-icons
  :config
  (when (display-graphic-p) (nerd-icons-set-font))
  (add-hook 'server-after-make-frame-hook #'nerd-icons-set-font))

(use-package doom-modeline
  :init (doom-modeline-mode 1)
  :custom (doom-modeline-height 28) (doom-modeline-buffer-encoding nil))

(use-package dashboard
  :custom
  (dashboard-startup-banner 'logo)
  (dashboard-banner-logo-title "code")
  (dashboard-center-content t)
  (dashboard-vertically-center-content t)
  (dashboard-icon-type 'nerd-icons)
  (dashboard-set-heading-icons t)
  (dashboard-set-file-icons t)
  (dashboard-items '((projects . 6) (recents . 8)))
  (dashboard-projects-backend 'project-el)
  (dashboard-footer-messages '("SPC h h  keybinds   ·   SPC p p  open project   ·   SPC f f  find file"))
  :config (dashboard-setup-startup-hook))

(use-package which-key
  :ensure nil
  :init (which-key-mode)
  :custom (which-key-idle-delay 0.3))

(use-package hl-todo :init (global-hl-todo-mode))        ; TODO FIXME HACK NOTE
(use-package rainbow-mode :hook (prog-mode . rainbow-mode)) ; #rrggbb shown in its color

;;; Vim keys
(use-package evil
  :init
  (setq evil-want-keybinding nil   ; evil-collection handles the other modes
        evil-want-C-u-scroll t
        evil-undo-system 'undo-redo
        evil-lookup-func #'eldoc-doc-buffer   ; K = hover docs
        evil-normal-state-cursor '(box "#7fb2ff")
        evil-insert-state-cursor '(bar "#e05fd0")
        evil-visual-state-cursor '(hollow "#9a6bff"))
  :config
  (evil-mode 1)
  ;; Insert state would steal C-w, C-r... from the shell.
  (evil-set-initial-state 'eat-mode 'emacs))

(use-package evil-collection
  :after evil
  :config (evil-collection-init))

(use-package evil-surround :after evil :config (global-evil-surround-mode 1)) ; ys cs ds
(use-package evil-commentary :after evil :config (evil-commentary-mode))     ; gc gcc
(use-package avy)

(use-package general
  :demand t
  :config
  (general-create-definer my/leader
    :states '(normal visual motion emacs insert)
    :keymaps 'override
    :prefix "SPC"
    :non-normal-prefix "M-SPC"))

;;; Menus, search and completion
(use-package vertico
  :init (vertico-mode)
  :config (add-hook 'minibuffer-setup-hook #'vertico-repeat-save))
(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion)))))
(use-package marginalia :init (marginalia-mode))
(use-package nerd-icons-completion
  :after marginalia
  :config (nerd-icons-completion-mode)
  :hook (marginalia-mode . nerd-icons-completion-marginalia-setup))
(use-package consult
  :init (setq xref-show-xrefs-function #'consult-xref
              xref-show-definitions-function #'consult-xref))

;; C-. on any menu entry or search hit lists actions. In a grep: C-. E exports the hits
;; to a buffer; i there makes it editable, edit every hit, then C-c C-c writes the files.
(use-package embark
  :general (:keymaps 'override "C-." #'embark-act))
(use-package embark-consult :after (embark consult))
(use-package wgrep :custom (wgrep-auto-save-buffer t))

(use-package corfu
  :init (global-corfu-mode)
  :custom (corfu-auto t) (corfu-auto-prefix 2) (corfu-cycle t)
  :bind (:map corfu-map ("TAB" . corfu-next) ("<backtab>" . corfu-previous)))

(use-package yasnippet :init (yas-global-mode 1)) ; eglot uses it for argument snippets too
(use-package yasnippet-snippets)

;;; Tree-sitter
(setq c-ts-mode-indent-offset 4
      c-ts-mode-indent-style 'k&r
      js-indent-level 2
      typescript-ts-mode-indent-offset 2
      json-ts-mode-indent-offset 2
      lua-ts-indent-offset 2)

(use-package treesit-auto
  :custom (treesit-auto-install 'prompt)   ; asks once per language, then builds the grammar
  :config
  (setq treesit-auto-langs '(c cpp cmake rust javascript typescript tsx lua json toml))
  (treesit-auto-add-to-auto-mode-alist treesit-auto-langs)
  (global-treesit-auto-mode)
  (add-to-list 'auto-mode-alist '("\\.h\\'" . c-ts-mode)))   ; .h is C, not C++

;;; LSP
(defun my/clangd (_interactive)
  "clangd with the nvim flags. fallbackFlags only apply without compile_commands.json:
they add include/ and inc/ so \"foo.h\" still resolves."
  (let* ((root (if-let* ((p (project-current))) (project-root p) default-directory))
         (flags (seq-keep (lambda (d)
                            (let ((path (expand-file-name d root)))
                              (when (file-directory-p path) (concat "-I" path))))
                          '("include" "inc"))))
    `("clangd" "--background-index" "--clang-tidy" "--header-insertion=iwyu"
      "--completion-style=detailed" "--function-arg-placeholders=0"
      :initializationOptions (:fallbackFlags ,(vconcat flags)))))

(use-package eglot
  :ensure nil
  :hook ((c-ts-mode c++-ts-mode rust-ts-mode js-ts-mode typescript-ts-mode tsx-ts-mode lua-ts-mode)
         . eglot-ensure)
  :custom (eglot-autoshutdown t)
  :config (add-to-list 'eglot-server-programs '((c-ts-mode c++-ts-mode c-mode c++-mode) . my/clangd)))

(use-package consult-eglot :after eglot)

(with-eval-after-load 'flymake
  (general-def 'normal flymake-mode-map
    "]d" #'flymake-goto-next-error "[d" #'flymake-goto-prev-error))

;;; Compile
;; Errors in *compilation* are links: RET (or ]q style M-g n / M-g p) jumps to the line.
(setq compilation-scroll-output 'first-error
      compilation-ask-about-save nil)
(add-hook 'compilation-filter-hook #'ansi-color-compilation-filter)

(defun my/compile-db ()
  "Write compile_commands.json so clangd sees the real build flags, then reconnect it.
CMake -> build/compile_commands.json (clangd finds it there); Make -> bear."
  (interactive)
  (let* ((server (and (featurep 'eglot) (eglot-current-server)))
         (default-directory (if-let* ((p (project-current))) (project-root p) default-directory))
         (cmd (cond ((file-exists-p "CMakeLists.txt")
                     "cmake -S . -B build -DCMAKE_EXPORT_COMPILE_COMMANDS=ON")
                    ((or (file-exists-p "Makefile") (file-exists-p "makefile"))
                     (unless (executable-find "bear") (user-error "my/compile-db: install bear first"))
                     "bear -- make -B")   ; -B rebuilds everything so every file gets recorded
                    (t (user-error "No CMakeLists.txt or Makefile in %s" default-directory)))))
    ;; Buffer-local, so the next compile (which resets the buffer) doesn't run it again.
    (with-current-buffer (compile cmd)
      (add-hook 'compilation-finish-functions
                (lambda (_buf status)
                  (when (and server (string-prefix-p "finished" status))
                    (eglot-reconnect server)))
                nil t))))

;;; Git
(use-package magit)
(use-package diff-hl
  :init (global-diff-hl-mode)
  :config
  (diff-hl-flydiff-mode)   ; signs update while typing, not only on save
  (add-hook 'magit-pre-refresh-hook #'diff-hl-magit-pre-refresh)
  (add-hook 'magit-post-refresh-hook #'diff-hl-magit-post-refresh)
  (general-def 'normal "]h" #'diff-hl-next-hunk "[h" #'diff-hl-previous-hunk))

;;; Debugger: gdb for C, lldb-dap / codelldb for Rust. Build with -g first.
(use-package dape
  :custom (dape-buffer-window-arrangement 'right))

;;; Terminal: one shell in a bottom split, hidden and shown with the same key
(use-package eat)
(add-to-list 'display-buffer-alist
             '("\\*eat\\*" (display-buffer-in-side-window) (side . bottom) (window-height . 15)))

(defun my/toggle-term ()
  "Hide the bottom terminal if it is showing, else show it (same shell every time)."
  (interactive)
  (if-let* ((win (get-buffer-window "*eat*")))
      (delete-window win)
    (if (get-buffer "*eat*") (pop-to-buffer "*eat*") (eat))))

;; In the override map so it also works inside the terminal itself.
(general-def :keymaps 'override "M-t" #'my/toggle-term)

;;; Explorer
(use-package nerd-icons-dired :hook (dired-mode . nerd-icons-dired-mode))
(setq dired-dwim-target t dired-listing-switches "-alh --group-directories-first")

;;; Keybind help (SPC h h)
(defconst my/keys-text "
Leader is SPC (M-SPC while typing or in the terminal). which-key shows the rest.

  SPC f   find      f files · g grep · w grep word · b buffers · o recent
                    r resume last search · d diagnostics · k keys · h help
  SPC l   lsp       f format · r rename · a code action · d diagnostics list
                    s symbols here · S symbols in project · R references · i implementation
  SPC g   git       g Magit status · b blame · l log · f this file's log · h show hunk
  SPC c   compile   c compile · r again · p in project root · d compile_commands.json · k stop
  SPC d   debug     d start · b breakpoint · n next · s step in · o step out
                    c continue · r restart · q quit
  SPC p   project   p switch · f file · g grep · c compile
  SPC e / SPC E     folder of this file / project root    SPC t (M-t)  terminal
  SPC w  save   SPC q  close window   SPC x  strip trailing spaces   SPC j  jump

Code
  gd  definition    K  docs         gc  comment (gcc line)    ys/cs/ds  surround
  ]d [d  diagnostic    ]h [h  git hunk    C-o  jump back

Search results (SPC f g)
  C-. E    export hits to a buffer    i  edit them    C-c C-c  write all files

Magit (SPC g g)
  s / u   stage / unstage   c c  commit   P p  push   F p  pull   ?  every key
")

(defun my/keys ()
  "Show the keybind help."
  (interactive)
  (pop-to-buffer-same-window (get-buffer-create "*keys*"))
  (let ((inhibit-read-only t))
    (erase-buffer)
    (insert my/keys-text))
  (goto-char (point-min))
  (special-mode))

;;; Leader keys
(my/leader
  "SPC" '(consult-buffer :which-key "switch buffer")
  ":"   '(execute-extended-command :which-key "command")

  "f"  '(:ignore t :which-key "find")
  "ff" '(consult-fd :which-key "files")
  "fg" '(consult-ripgrep :which-key "grep")
  "fw" `(,(lambda () (interactive) (consult-ripgrep nil (thing-at-point 'symbol t))) :which-key "grep word")
  "fb" '(consult-buffer :which-key "buffers")
  "fh" '(describe-symbol :which-key "help")
  "fr" '(vertico-repeat :which-key "resume")
  "fo" '(consult-recent-file :which-key "recent files")
  "fk" '(embark-bindings :which-key "keys")
  "fd" '(consult-flymake :which-key "diagnostics")

  "e"  '(dired-jump :which-key "explorer (file)")
  "E"  '(project-dired :which-key "explorer (project)")

  "b"  '(:ignore t :which-key "buffer")
  "bb" '(consult-buffer :which-key "switch")
  "bd" '(kill-current-buffer :which-key "delete")

  "l"  '(:ignore t :which-key "lsp")
  "lf" '(eglot-format :which-key "format")
  "lr" '(eglot-rename :which-key "rename")
  "la" '(eglot-code-actions :which-key "code action")
  "ld" '(flymake-show-buffer-diagnostics :which-key "diagnostics list")
  "ls" '(consult-imenu :which-key "document symbols")
  "lS" '(consult-eglot-symbols :which-key "workspace symbols")
  "lR" '(xref-find-references :which-key "references")
  "li" '(eglot-find-implementation :which-key "implementations")

  "g"  '(:ignore t :which-key "git")
  "gg" '(magit-status :which-key "status")
  "gb" '(magit-blame-addition :which-key "blame")
  "gl" '(magit-log-current :which-key "log")
  "gf" '(magit-log-buffer-file :which-key "file log")
  "gh" '(diff-hl-show-hunk :which-key "show hunk")

  "c"  '(:ignore t :which-key "compile")
  "cc" '(compile :which-key "compile")
  "cr" '(recompile :which-key "again")
  "cp" '(project-compile :which-key "in project root")
  "cd" '(my/compile-db :which-key "compile_commands.json")
  "ck" '(kill-compilation :which-key "stop")

  "d"  '(:ignore t :which-key "debug")
  "dd" '(dape :which-key "start")
  "db" '(dape-breakpoint-toggle :which-key "breakpoint")
  "dn" '(dape-next :which-key "next")
  "ds" '(dape-step-in :which-key "step in")
  "do" '(dape-step-out :which-key "step out")
  "dc" '(dape-continue :which-key "continue")
  "dr" '(dape-restart :which-key "restart")
  "dq" '(dape-quit :which-key "quit")

  "p"  '(:ignore t :which-key "project")
  "pp" '(project-switch-project :which-key "switch")
  "pf" '(project-find-file :which-key "file")
  "pg" '(consult-ripgrep :which-key "grep")
  "pc" '(project-compile :which-key "compile")

  "h"  '(:ignore t :which-key "help")
  "hh" '(my/keys :which-key "keybinds")
  "hk" '(describe-key :which-key "what's this key")
  "hf" '(describe-function :which-key "function")
  "hv" '(describe-variable :which-key "variable")

  "t"  '(my/toggle-term :which-key "terminal")
  "j"  '(avy-goto-char-timer :which-key "jump")
  "w"  '(save-buffer :which-key "save")
  "q"  '(evil-quit :which-key "close window")
  "x"  '(delete-trailing-whitespace :which-key "trim trailing space"))
