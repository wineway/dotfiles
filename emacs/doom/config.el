;;; $DOOMDIR/config.el -*- lexical-binding: t; -*-

;; Place your private configuration here! Remember, you do not need to run 'doom
;; sync' after modifying this file!


;; Some functionality uses this to identify you, e.g. GPG configuration, email
;; clients, file templates and snippets. It is optional.
;; (setq user-full-name "John Doe"
;;       user-mail-address "john@doe.com")

;; Doom exposes five (optional) variables for controlling fonts in Doom:
;;
;; - `doom-font' -- the primary font to use
;; - `doom-variable-pitch-font' -- a non-monospace font (where applicable)
;; - `doom-big-font' -- used for `doom-big-font-mode'; use this for
;;   presentations or streaming.
;; - `doom-symbol-font' -- for symbols
;; - `doom-serif-font' -- for the `fixed-pitch-serif' face
;;
;; See 'C-h v doom-font' for documentation and more examples of what they
;; accept. For example:
;;
;;(setq doom-font (font-spec :family "Fira Code" :size 12 :weight 'semi-light)
;;      doom-variable-pitch-font (font-spec :family "Fira Sans" :size 13))
;;
;; If you or Emacs can't find your font, use 'M-x describe-font' to look them
;; up, `M-x eval-region' to execute elisp code, and 'M-x doom/reload-font' to
;; refresh your font settings. If Emacs still can't find your font, it likely
;; wasn't installed correctly. Font issues are rarely Doom issues!

;; There are two ways to load a theme. Both assume the theme is installed and
;; available. You can either set `doom-theme' or manually load a theme with the
;; `load-theme' function. This is the default:
(setq doom-theme 'doom-solarized-dark)
;; Specify both a dark and light theme, like so and Doom will choose which one
;; to load based on your system light/dark setting:
;;
;;   (setq doom-theme '(doom-one   . doom-one-light))   ; (DARK . LIGHT)
;;
;; If you want more pro-active theme switching based on OS light/dark mode, look
;; up the `auto-dark' package.

;; This determines the style of line numbers in effect. If set to `nil', line
;; numbers are disabled. For relative line numbers, set this to `relative'.
(setq display-line-numbers-type t)

;; If you use `org' and don't want your org files in the default location below,
;; change `org-directory'. It must be set before org loads!
(setq org-directory "~/org/")


;; Whenever you reconfigure a package, make sure to wrap your config in an
;; `with-eval-after-load' block, otherwise Doom's defaults may override your
;; settings. E.g.
;;
;;   (with-eval-after-load 'PACKAGE
;;     (setq x y))
;;
;; The exceptions to this rule:
;;
;;   - Setting file/directory variables (like `org-directory')
;;   - Setting variables which explicitly tell you to set them before their
;;     package is loaded (see 'C-h v VARIABLE' to look them up).
;;   - Setting doom variables (which start with 'doom-' or '+').
;;
;; Here are some additional functions/macros that will help you configure Doom.
;;
;; - `load!' for loading external *.el files relative to this one
;; - `add-load-path!' for adding directories to the `load-path', relative to
;;   this file. Emacs searches the `load-path' when you load packages with
;;   `require' or `use-package'.
;; - `map!' for binding new keys
;;
;; To get information about any of these functions/macros, move the cursor over
;; the highlighted symbol at press 'K' (non-evil users must press 'C-c c k').
;; This will open documentation for it, including demos of how they are used.
;; Alternatively, use `C-h o' to look up a symbol (functions, variables, faces,
;; etc).
;;
;; You can also try 'gd' (or 'C-c c d') to jump to their definition and see how
;; they are implemented.

(map! :leader :desc "Toggle Treemacs" "e" #'+treemacs/toggle)

;; Match Vim's forward jump for both terminal representations of Tab.
(map! :map general-override-mode-map
      :n "C-i"   #'better-jumper-jump-forward
      :n "<tab>" #'better-jumper-jump-forward)

;; LazyVim navigation, with the region operator on gX.
(map! :n "gr" #'+lookup/references
      :n "gD" #'eglot-find-declaration
      :n "gX" #'+eval:region)

(defun my-eglot-signature-help ()
  "Show the active call signature at point in the echo area."
  (interactive)
  (unless (and (bound-and-true-p eglot--managed-mode)
               (eglot-signature-eldoc-function
                (lambda (text &rest props)
                  (message "%s" (or (plist-get props :echo) text
                                    "No signature here; place point inside a call")))))
    (user-error "No Eglot signature provider in this buffer")))

(map! :n "gy" #'eglot-find-typeDefinition
      :n "gK" #'my-eglot-signature-help)

;; Call hierarchy in Normal state. Character information stays on g8.
(map! :n "ga" nil
      :desc "Incoming calls" :n "gai" (cmd! (eglot-show-call-hierarchy 'incoming))
      :desc "Outgoing calls" :n "gao" (cmd! (eglot-show-call-hierarchy 'base)))

;; Keep buffer text search on SPC s b.
(map! :leader
      :desc "Document symbols" "s s" #'consult-imenu
      :desc "Workspace symbols" "s S" #'consult-eglot-symbols
      :desc "Search symbol at point" "s w" #'+vertico/search-symbol-at-point)

;; Doom's Java module only auto-starts lsp-mode. Use Eglot for JDT LS.
(after! eglot
  (add-to-list 'eglot-server-programs '((java-mode java-ts-mode) . ("jdtls"))))
(add-hook! '(java-mode-local-vars-hook java-ts-mode-local-vars-hook) :append #'eglot-ensure)

;; Compact chains of single-child directories in the project tree.
(after! treemacs
  (setq treemacs-collapse-dirs 10))

;; Use interactive Bash and its normal startup files in Ghostel.
(when-let* ((bash (executable-find "bash")))
  (setq ghostel-shell bash))

;; Set before Magit defines its diff faces so syntax colors remain visible.
(setq magit-diff-fontify-hunk 'all
      magit-diff-specify-hunk-foreground nil
      magit-diff-use-indicator-faces t)

;; Load the review UI only when requested.
(autoload 'diff-review (expand-file-name "lisp/diff-review" doom-user-dir) nil t)
(map! :leader :desc "Review Git diff" "g d" #'diff-review)
