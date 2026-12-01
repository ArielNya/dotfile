;;; init.el --- notes & writing, Vim keys, Celeste look -*- lexical-binding: t -*-

;;; Packages
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)
(require 'use-package)
(setq use-package-always-ensure t)

;;; Basics
(set-language-environment "UTF-8")
(prefer-coding-system 'utf-8)
(let ((cache (expand-file-name "~/.cache/emacs/")))
  (make-directory cache t)
  (setq backup-directory-alist `(("." . ,cache))
        auto-save-file-name-transforms `((".*" ,cache t))
        custom-file (concat cache "custom.el")))
(auto-save-visited-mode 1)
(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)
(setq ring-bell-function #'ignore
      use-short-answers t)
(setq-default line-spacing 0.15)

;;; Look
(add-to-list 'custom-theme-load-path (expand-file-name "themes" user-emacs-directory))
(load-theme 'celeste t)
(set-face-attribute 'default nil :family "JetBrainsMono Nerd Font" :height 115)

;; Icons need "Symbols Nerd Font Mono" (ttf-nerd-fonts-symbols-mono, or M-x nerd-icons-install-fonts).
(use-package nerd-icons
  :config
  (when (display-graphic-p) (nerd-icons-set-font))
  (add-hook 'server-after-make-frame-hook #'nerd-icons-set-font))

(use-package doom-modeline
  :init (doom-modeline-mode 1)
  :custom
  (doom-modeline-height 28)
  (doom-modeline-buffer-encoding nil)
  (doom-modeline-enable-word-count t)
  (doom-modeline-continuous-word-count-modes '(org-mode markdown-mode gfm-mode text-mode)))

(use-package dashboard
  :custom
  (dashboard-startup-banner (expand-file-name "banner.txt" user-emacs-directory))
  (dashboard-banner-logo-title "notes & writing")
  (dashboard-center-content t)
  (dashboard-vertically-center-content t)
  (dashboard-icon-type 'nerd-icons)
  (dashboard-set-heading-icons t)
  (dashboard-set-file-icons t)
  (dashboard-items '((projects . 5) (recents . 6) (bookmarks . 4) (agenda . 5)))
  (dashboard-projects-backend 'project-el)
  (dashboard-item-names '(("Projects:" . "Stories:")))
  (dashboard-footer-messages '("SPC h h  keybinds   ·   SPC n n  new note   ·   SPC n f  find a note"))
  :config
  (dashboard-setup-startup-hook)
  ;; Also show it in new emacsclient frames.
  (setq initial-buffer-choice (lambda () (get-buffer-create dashboard-buffer-name))))

(use-package which-key
  :init (which-key-mode)
  :custom
  (which-key-idle-delay 0.3)
  (which-key-separator " → ")            ; points each key at its own label
  (which-key-add-column-padding 3))      ; gap between entries

;;; Vim keys
(use-package evil
  :init
  (setq evil-want-keybinding nil   ; evil-collection handles the other modes
        evil-want-C-u-scroll t
        evil-undo-system 'undo-redo
        evil-respect-visual-line-mode t
        evil-normal-state-cursor '(box "#7fb2ff")
        evil-insert-state-cursor '(bar "#e05fd0")
        evil-visual-state-cursor '(hollow "#9a6bff"))
  :config (evil-mode 1))

(use-package evil-collection
  :after evil
  :config (evil-collection-init))

(use-package evil-org
  :hook (org-mode . evil-org-mode)
  :config
  (require 'evil-org-agenda)
  (evil-org-agenda-set-keys))

(use-package general
  :demand t
  :config
  (general-create-definer my/leader
    :states '(normal visual motion emacs insert)
    :keymaps 'override
    :prefix "SPC"
    :non-normal-prefix "M-SPC"))

;;; Menus and completion
(use-package vertico :init (vertico-mode))
(use-package orderless
  :custom
  (completion-styles '(orderless basic))
  (completion-category-overrides '((file (styles partial-completion)))))
(use-package marginalia :init (marginalia-mode))
(use-package nerd-icons-completion
  :after marginalia
  :config (nerd-icons-completion-mode)
  :hook (marginalia-mode . nerd-icons-completion-marginalia-setup))
(use-package nerd-icons-dired :hook (dired-mode . nerd-icons-dired-mode))
(use-package consult)
(use-package corfu
  :init (global-corfu-mode)
  :custom (corfu-auto t) (corfu-auto-prefix 3) (corfu-cycle t))

;;; Accents
;; The ABNT layout and its dead keys (~ ´ ` ^ ¨ ç) come from Hyprland (kb_layout = "br").
;; SPC w a (or C-\) is a fallback without dead keys: type ~a -> ã, 'e -> é, ,c -> ç.
(setq default-input-method "portuguese-prefix")

;;; Spelling, English + Brazilian Portuguese at the same time
(use-package jinx
  :hook (emacs-startup . global-jinx-mode)
  :custom (jinx-languages "pt_BR en_US")
  :config
  (general-def 'normal jinx-mode-map
    "z=" #'jinx-correct "]s" #'jinx-next "[s" #'jinx-previous))

;;; Grammar: LanguageTool running locally through ltex-ls-plus
(defvar my/ltex-lang "pt-BR")
;; Each story folder sets its own language in .dir-locals.el (see my/new-story).
(put 'my/ltex-lang 'safe-local-variable (lambda (v) (member v '("en-US" "pt-BR"))))
(with-eval-after-load 'eglot
  (add-to-list 'eglot-server-programs
               '(((org-mode :language-id "org")
                  (markdown-mode :language-id "markdown")
                  (text-mode :language-id "plaintext"))
                 . ("ltex-ls-plus")))
  (setq-default eglot-workspace-configuration
                (lambda (_server) `(:ltex (:language ,my/ltex-lang)))))

(defun my/grammar ()
  (when (and buffer-file-name (executable-find "ltex-ls-plus"))
    (eglot-ensure)))

(defun my/ltex-lang ()
  "Switch grammar checking between Portuguese and English."
  (interactive)
  (setq-default my/ltex-lang (if (equal (default-value 'my/ltex-lang) "pt-BR") "en-US" "pt-BR"))
  (when-let* ((server (and (featurep 'eglot) (eglot-current-server))))
    (eglot-signal-didChangeConfiguration server))
  (message "Grammar outside stories: %s (stories keep their own language)"
           (default-value 'my/ltex-lang)))

(with-eval-after-load 'flymake
  (general-def 'normal flymake-mode-map
    "]g" #'flymake-goto-next-error "[g" #'flymake-goto-prev-error))

;;; Writing
(use-package olivetti :custom (olivetti-body-width 80))
(use-package focus)
(use-package markdown-mode)
(use-package powerthesaurus)
(setq dictionary-server "dict.org")

(defvar-local my/word-goal nil)
(put 'my/word-goal 'safe-local-variable #'integerp)
(defun my/set-word-goal (goal)
  "Set a word goal for this buffer; 0 removes it."
  (interactive "nWord goal (0 = none): ")
  (setq my/word-goal (and (> goal 0) goal)))
(add-to-list 'mode-line-misc-info
             '(:eval (when my/word-goal
                       (format "%d%% of %d words "
                               (/ (* 100 (count-words (point-min) (point-max))) my/word-goal)
                               my/word-goal))))

(add-hook 'text-mode-hook
          (lambda ()
            (visual-line-mode 1)
            (olivetti-mode 1)
            (setq-local corfu-auto nil)   ; no popups while writing prose
            (my/grammar)))

;;; Notes
(setq org-directory "~/notes/"
      org-default-notes-file (concat org-directory "inbox.org")
      org-agenda-files (list org-directory)
      org-hide-emphasis-markers t
      org-pretty-entities t
      org-ellipsis " ▾"
      org-capture-templates
      '(("n" "Quick note (inbox)" entry (file "") "* %?\n%U\n")
        ("d" "New linked note (Denote)" plain (file denote-last-path) #'denote-org-capture
         :no-save t :immediate-finish nil :kill-buffer t :jump-to-captured t)))
(make-directory org-directory t)

(use-package org-modern
  :hook ((org-mode . org-modern-mode)
         (org-agenda-finalize . org-modern-agenda)))

(use-package denote
  :custom
  (denote-directory org-directory)
  (denote-known-keywords '("ideia" "escrita" "diario" "projeto" "personagem"))
  :hook (dired-mode . denote-dired-mode)
  :config (denote-rename-buffer-mode 1))

(defun my/search-notes ()
  "Search the text of every note."
  (interactive)
  (consult-ripgrep org-directory))

;;; Stories: one folder each, with story.org, bible/ and chapters/
(defvar my/stories-dir (expand-file-name "stories/" org-directory))
(setq project-vc-extra-root-markers '("story.org")   ; a story folder is a project
      project-switch-commands #'project-find-file)

(defun my/story-root ()
  (locate-dominating-file default-directory "story.org"))

(defun my/slug (title)
  (string-trim (replace-regexp-in-string "[^[:alnum:]]+" "-" (downcase title)) "-" "-"))

(defun my/new-story (title lang)
  "Create a story folder with an overview, a bible and a chapters folder."
  (interactive (list (read-string "Story title: ")
                     (completing-read "Story language: " '("en-US" "pt-BR") nil t)))
  (let ((dir (expand-file-name (my/slug title) my/stories-dir)))
    (when (file-exists-p dir) (user-error "%s already exists" dir))
    (make-directory (expand-file-name "bible" dir) t)
    (make-directory (expand-file-name "chapters" dir) t)
    (with-temp-file (expand-file-name ".dir-locals.el" dir)
      (prin1 `((nil . ((my/ltex-lang . ,lang)))) (current-buffer)))
    (dolist (f '("characters" "places" "timeline" "lore"))
      (with-temp-file (expand-file-name (format "bible/%s.org" f) dir)
        (insert "#+title: " (capitalize f) "\n\n")))
    (with-temp-file (expand-file-name "story.org" dir)
      (insert "#+title: " title "\n\n* Summary\n\n* AO3\n- Fandom:\n- Rating:\n- Warnings:\n"
              "- Relationships:\n- Characters:\n- Tags:\n\n* Chapter plan\n"))
    (find-file (expand-file-name "story.org" dir))
    (project-remember-project (project-current))))

(defun my/new-chapter (title)
  "Create the next numbered chapter in this story."
  (interactive "sChapter title: ")
  (let* ((root (or (my/story-root) (user-error "Not inside a story folder")))
         (dir (expand-file-name "chapters" root))
         (n (progn (make-directory dir t)
                   (1+ (length (directory-files dir nil "\\`[0-9]+.*\\.org\\'"))))))
    (find-file (expand-file-name (format "%02d-%s.org" n (my/slug title)) dir))
    (insert (format "#+title: Chapter %d: %s\n\n" n title))
    (save-buffer)))   ; saved right away so the next chapter gets the next number

(defun my/story-file (name)
  (find-file (expand-file-name name (or (my/story-root) (user-error "Not inside a story folder")))))

(defun my/search-story (&optional initial)
  "Search the text of this story, or of all notes outside a story."
  (interactive)
  (consult-ripgrep (or (my/story-root) org-directory) initial))

(defun my/search-word ()
  "Search this story for the word under the cursor."
  (interactive)
  (my/search-story (thing-at-point 'word t)))

(defun my/ao3-copy ()
  "Copy this chapter as HTML for AO3's HTML editor."
  (interactive)
  (require 'ox-html)
  (let ((org-export-with-toc nil)
        (org-export-with-section-numbers nil))
    (kill-new (org-export-as 'html nil nil t)))
  (message "Chapter copied as HTML. Paste it into AO3's HTML editor."))

;;; Keybind help (SPC h h)
(defconst my/keys-text "
Vim basics
  i / a / o      insert before / after / new line     Esc   back to normal mode
  h j k l        move                                 w b   next / previous word
  gg / G         top / bottom                         0 $   start / end of line
  x / dd / yy    delete char / line, copy line        p     paste
  u / C-r        undo / redo                          v V   select / select lines
  /  n  N        search, next, previous               .     repeat last change
  :w  :q         save, close                          C-w   window commands

Leader (SPC, or M-SPC while typing). which-key shows the rest as you type.
  SPC SPC   switch buffer             SPC :     run a command by name
  SPC f     files    f find · r recent · s save · d folder
  SPC b     buffers  b switch · k close · n/p next/previous
  SPC p     story    o overview · c new chapter · f find file · b bible
                     p switch story · (SPC n S makes a new story)
  SPC s     search   s in this file · h headings · n all notes
                     p this story · w word under cursor · b this bible
  SPC n     notes    n new · f find · l link · b backlinks · r rename
                     c capture · i inbox note · a agenda · d notes folder
  SPC w     writing  w column · f focus · g word goal · t synonyms
                     d dictionary · l grammar pt-BR/en-US · a accents
                     e copy chapter as AO3 HTML
  SPC h     help     h this screen · k key · b all keys · t tutorial
  SPC q     quit     q quit · r restart

Spelling & grammar
  z=        fix spelling             ]s [s   next / previous misspelling
  SPC w L   spell-check languages    ]g [g   next / previous grammar issue

Org
  TAB / S-TAB   fold heading / everything     M-RET      new heading
  M-h / M-l     promote / demote              C-c C-t    cycle TODO
  C-c C-l       insert link                   C-c C-c    toggle checkbox
  C-c C-o       open link under cursor        M-j / M-k  move heading down / up
")

(defun my/keys ()
  "Show the keybind help."
  (interactive)
  (pop-to-buffer-same-window (get-buffer-create "*keys*"))
  (let ((inhibit-read-only t))
    (erase-buffer)
    (insert my/keys-text))
  (goto-char (point-min))
  (special-mode)
  (olivetti-mode 1))

;;; Leader keys
(my/leader
  "SPC" '(consult-buffer :which-key "switch buffer")
  ":"   '(execute-extended-command :which-key "command")

  "f"  '(:ignore t :which-key "files")
  "ff" '(find-file :which-key "find file")
  "fr" '(consult-recent-file :which-key "recent")
  "fs" '(save-buffer :which-key "save")
  "fd" '(dired-jump :which-key "this folder")

  "b"  '(:ignore t :which-key "buffers")
  "bb" '(consult-buffer :which-key "switch")
  "bk" '(kill-current-buffer :which-key "close")
  "bn" '(next-buffer :which-key "next")
  "bp" '(previous-buffer :which-key "previous")

  "s"  '(:ignore t :which-key "search")
  "ss" '(consult-line :which-key "this file")
  "sh" '(consult-outline :which-key "headings")
  "sn" '(my/search-notes :which-key "all notes")
  "sp" '(my/search-story :which-key "this story")
  "sw" '(my/search-word :which-key "word under cursor")
  "sb" `(,(lambda () (interactive) (consult-ripgrep (expand-file-name "bible" (or (my/story-root) (user-error "Not inside a story folder")))))
         :which-key "this story's bible")

  "p"  '(:ignore t :which-key "story")
  "po" `(,(lambda () (interactive) (my/story-file "story.org")) :which-key "overview")
  "pc" '(my/new-chapter :which-key "new chapter")
  "pf" '(project-find-file :which-key "find file")
  "pb" `(,(lambda () (interactive) (my/story-file "bible/")) :which-key "bible folder")
  "pp" '(project-switch-project :which-key "switch story")

  "n"  '(:ignore t :which-key "notes")
  "nn" '(denote :which-key "new note")
  "nf" '(denote-open-or-create :which-key "find note")
  "nl" '(denote-link-or-create :which-key "link note")
  "nb" '(denote-backlinks :which-key "backlinks")
  "nr" '(denote-rename-file :which-key "rename / retag")
  "nc" '(org-capture :which-key "capture")
  "ni" `(,(lambda () (interactive) (org-capture nil "n")) :which-key "inbox note")
  "na" '(org-agenda :which-key "agenda")
  "nS" '(my/new-story :which-key "new story")
  "nd" `(,(lambda () (interactive) (dired org-directory)) :which-key "notes folder")

  "w"  '(:ignore t :which-key "writing")
  "ww" '(olivetti-mode :which-key "centered column")
  "wf" '(focus-mode :which-key "focus")
  "wg" '(my/set-word-goal :which-key "word goal")
  "wt" '(powerthesaurus-lookup-synonyms-dwim :which-key "synonyms")
  "wd" '(dictionary-lookup-definition :which-key "dictionary")
  "wl" '(my/ltex-lang :which-key "grammar language")
  "ws" '(jinx-correct :which-key "fix spelling")
  "wL" '(jinx-languages :which-key "spelling languages")
  "wa" '(toggle-input-method :which-key "accent input")
  "we" '(my/ao3-copy :which-key "copy for AO3")

  "h"  '(:ignore t :which-key "help")
  "hh" '(my/keys :which-key "keybinds")
  "hk" '(describe-key :which-key "what's this key")
  "hb" '(describe-bindings :which-key "all keys")
  "hf" '(describe-function :which-key "function")
  "hv" '(describe-variable :which-key "variable")
  "ht" '(help-with-tutorial :which-key "tutorial")

  "q"  '(:ignore t :which-key "quit")
  "qq" '(save-buffers-kill-terminal :which-key "quit")
  "qr" '(restart-emacs :which-key "restart"))
