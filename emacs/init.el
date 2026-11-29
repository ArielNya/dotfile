;;; init.el --- minimal notes & writing setup -*- lexical-binding: t -*-

;;; Packages
(require 'package)
(add-to-list 'package-archives '("melpa" . "https://melpa.org/packages/") t)
(package-initialize)
(require 'use-package)
(setq use-package-always-ensure t)

;;; Look (Celeste palette, same as quickshell/Theme.qml)
(setq modus-themes-common-palette-overrides
      '((bg-main "#0d0b1a") (bg-dim "#1a1530") (bg-active "#2a2350")
        (fg-main "#e6e1ff") (fg-dim "#8a84b0")
        (blue "#4a6cf7") (cyan "#7fb2ff") (magenta "#e05fd0")
        (magenta-cooler "#9a6bff") (red "#ff5c8a")
        (cursor magenta) (bg-region bg-active)))
(load-theme 'modus-vivendi t)
(set-face-attribute 'default nil :family "JetBrainsMono Nerd Font" :height 115)

;;; Keyboard & accents
;; The ABNT layout and its dead keys (~ ´ ` ^ ¨ ç) come from Hyprland (kb_layout = "br").
;; C-\ is a fallback for keyboards/terminals without dead keys: type ~a -> ã, 'e -> é.
(set-language-environment "UTF-8")
(prefer-coding-system 'utf-8)
(setq default-input-method "portuguese-prefix")

;;; Spelling, English + Brazilian Portuguese at the same time
(use-package jinx
  :hook (emacs-startup . global-jinx-mode)
  :bind (("M-$" . jinx-correct) ("C-M-$" . jinx-languages))
  :custom (jinx-languages "pt_BR en_US"))

;;; Grammar: LanguageTool running locally through ltex-ls-plus
(defvar my/ltex-lang "pt-BR")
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
  (setq my/ltex-lang (if (equal my/ltex-lang "pt-BR") "en-US" "pt-BR"))
  (when-let ((server (and (featurep 'eglot) (eglot-current-server))))
    (eglot-signal-didChangeConfiguration server))
  (message "Grammar: %s" my/ltex-lang))

(with-eval-after-load 'flymake
  (define-key flymake-mode-map (kbd "M-n") #'flymake-goto-next-error)
  (define-key flymake-mode-map (kbd "M-p") #'flymake-goto-prev-error))

;;; Writing
(use-package olivetti
  :custom (olivetti-body-width 80))

(add-hook 'text-mode-hook
          (lambda () (visual-line-mode 1) (olivetti-mode 1) (my/grammar)))

;;; Notes
(setq org-directory "~/notes/"
      org-default-notes-file (concat org-directory "inbox.org")
      org-agenda-files (list org-directory)
      org-startup-indented t
      org-hide-emphasis-markers t
      org-capture-templates
      '(("n" "Note" entry (file "") "* %?\n%U\n")))
(make-directory org-directory t)

(global-set-key (kbd "C-c c") #'org-capture)
(global-set-key (kbd "C-c a") #'org-agenda)
(global-set-key (kbd "C-c n") (lambda () (interactive) (dired org-directory)))
(global-set-key (kbd "C-c w") #'olivetti-mode)
(global-set-key (kbd "C-c g") #'my/ltex-lang)

;;; Don't lose work, remember things
(let ((cache (expand-file-name "~/.cache/emacs/")))
  (make-directory cache t)
  (setq backup-directory-alist `(("." . ,cache))
        auto-save-file-name-transforms `((".*" ,cache t))
        custom-file (concat cache "custom.el")))
(auto-save-visited-mode 1)
(recentf-mode 1)
(savehist-mode 1)
(save-place-mode 1)
(setq ring-bell-function #'ignore)
