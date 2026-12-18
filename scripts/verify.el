;;; verify.el --- Check the live TUI after startup -*- lexical-binding: t; -*-
(run-with-timer
 2 nil
 (lambda ()
   (let ((ok nil))
     (condition-case err
         (progn
           (evil-normal-state)
           (dotimes (_ 100)
             (unless (bound-and-true-p eglot--managed-mode) (sit-for 0.5)))
           (setq ok
                 (and (featurep 'doom)
                      (bound-and-true-p evil-mode)
                      (bound-and-true-p corfu-mode)
                      (eq (key-binding (kbd "SPC s s")) 'consult-imenu)
                      (eq (key-binding (kbd "SPC s S")) 'consult-eglot-symbols)
                      (eglot-managed-p)
                      (string-match-p
                       (if (derived-mode-p 'java-mode 'java-ts-mode) "jdtls" "clangd")
                       (car (process-command (jsonrpc--process (eglot-current-server)))))
                      (eglot-server-capable :completionProvider))))
       (error (princ (format "%S" err) 'external-debugging-output)))
     (princ (if ok "DOTFILES_PASS" "DOTFILES_FAIL") 'external-debugging-output)
     (kill-emacs (if ok 0 1)))))
