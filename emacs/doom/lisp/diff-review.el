;;; diff-review.el --- Browse a Git comparison in two windows -*- lexical-binding: t; -*-

(require 'magit)
(require 'cl-lib)

(cl-defstruct (dr-session (:constructor dr-create))
  layout tree preview range label files current folded editor stats)
(defvar-local dr--session nil)

(defun dr--commit (name)
  (or (magit-git-string "rev-parse" "--verify" "--quiet" "--end-of-options"
                        (concat (if (equal name "") "HEAD" name) "^{commit}"))
      (user-error "Unknown commit: %s" name)))

(defun dr--range (input)
  "Resolve refs once so both panes compare the same commits."
  (if (string-match "\\.\\.\\.?" input)
      (let ((a (substring input 0 (match-beginning 0)))
            (b (substring input (match-end 0)))
            (sep (match-string 0 input)))
        (concat (dr--commit a) sep (dr--commit b)))
    (dr--commit input)))

(defun dr--files (range)
  "Return (PATH STATUS OLD-PATH) entries. Use NUL separators for unusual names."
  (let ((raw (magit-git-items "diff" "--name-status" "-z" "-M" "--no-ext-diff"
                              range "--"))
        files)
    (while raw
      (let* ((status (substring (pop raw) 0 1))
             (old (and (member status '("R" "C")) (pop raw))))
        (push (list (pop raw) status old) files)))
    (or (sort files (lambda (a b) (string< (car a) (car b))))
        (user-error "No tracked changes in this comparison"))))

(defun dr--stats (range)
  (let ((rows (magit-git-items "diff" "--numstat" "-z" "-M" "--no-ext-diff" range "--"))
        (added 0) (removed 0))
    (while rows
      (let ((row (pop rows)))
        ;; Renames add two NUL-separated paths. Binary counts are "-".
        (when (string-match "^\\([0-9-]+\\)\t\\([0-9-]+\\)\t" row)
          (cl-incf added (string-to-number (match-string 1 row)))
          (cl-incf removed (string-to-number (match-string 2 row)))
          (when (= (match-end 0) (length row)) (setq rows (cddr rows))))))
    (format "+%d -%d" added removed)))

(defun dr--label (s)
  (replace-regexp-in-string "[\n\r\t]" " " s))

(defun dr--row (id text)
  (insert (propertize text 'dr-path id) "\n"))

(defun dr--path ()
  (get-text-property (line-beginning-position) 'dr-path))

(defun dr--draw (selected)
  (let ((inhibit-read-only t)
        (seen (make-hash-table :test #'equal))
        (folded (dr-session-folded dr--session))
        target)
    (erase-buffer)
    (pcase-dolist (`(,path ,status ,old) (dr-session-files dr--session))
      (let* ((parts (split-string path "/"))
             (dir "") (indent "") hidden)
        (while (and (cdr parts) (not hidden))
          (let ((name (pop parts)))
            (setq dir (concat dir name "/")
                  hidden (member dir folded))
            (unless (gethash dir seen)
              (puthash dir t seen)
              (when (equal dir selected) (setq target (point)))
              (dr--row dir (concat indent (if hidden "▸ " "▾ ")
                                   (propertize (dr--label name) 'face 'font-lock-function-name-face)))))
          (setq indent (concat indent "  ")))
        (unless hidden
          (when (equal selected path) (setq target (point)))
          (dr--row path
                   (concat indent
                           (propertize status 'face (pcase status
                                                       ("A" 'success) ("D" 'error)
                                                       ("M" 'warning) (_ 'font-lock-keyword-face)))
                           " " (dr--label (car parts))
                           (when old (concat " ← " (dr--label old))))))))
    (delete-char -1)
    (goto-char (or target (point-min)))
    (setq header-line-format
          (format " %d files  %s  %s" (length (dr-session-files dr--session))
                  (dr-session-stats dr--session)
                  (replace-regexp-in-string "%" "%%" (dr-session-label dr--session))))))

(defun dr--window (buf)
  (or (get-buffer-window buf) (user-error "Review window closed. Press q to exit")))

(defun dr--review-sides (sides)
  "Resolve a single revision against the working tree for Magit syntax colors."
  ;; Magit splits A..B and A...B but returns two nil revisions for a lone A.
  (if (and dr--session (eq (current-buffer) (dr-session-preview dr--session))
           (null (caar sides)) (null (caadr sides))
           (not (string-search ".." (dr-session-range dr--session))))
      (list (cons (dr-session-range dr--session) (cdar sides))
            (cons "{worktree}" (cdadr sides)))
    sides))

(advice-add 'magit-diff-visit--sides :filter-return #'dr--review-sides)

(defun dr--preview ()
  (when-let* ((entry (assoc (dr--path) (dr-session-files dr--session))))
    (let* ((session dr--session)
           (win (dr--window (dr-session-preview session)))
           (path (car entry)))
      (with-selected-window win
        (let ((inhibit-read-only t))
          (erase-buffer)
          (setq-local magit-buffer-diff-range (dr-session-range session)
                      magit-buffer-diff-range-oids (magit-hash-range (dr-session-range session))
                      magit-buffer-diff-type 'committed
                      magit-buffer-diff-args '("-M" "--no-ext-diff")
                      magit-buffer-diff-files
                      (mapcar (lambda (f) (concat ":(literal)" f))
                              (delq nil (list (nth 2 entry) path))))
          (magit-insert-section (diffbuf) (magit-insert-diff))
          (goto-char (point-min))
          (when (eobp) (insert "No changes on disk. Press r to refresh."))
          (goto-char (point-min))
          (setq header-line-format (list " " (propertize (dr--label path) 'face 'bold)))
          (set-window-start win (point-min))
          (setf (dr-session-current session) path))))))

(defun dr--follow-point ()
  "Keep keyboard and mouse selection in sync with the preview."
  (when (and dr--session (get-buffer-window (dr-session-preview dr--session))
             (not (equal (dr--path) (dr-session-current dr--session))))
    (dr--preview)))

(defun dr--move (step)
  (let ((origin (point)) found)
    (while (and (not found) (zerop (forward-line step)))
      (let ((path (dr--path)))
        (when (and path (or (not (directory-name-p path))
                            (member path (dr-session-folded dr--session))))
          (setq found t))))
    (if found (dr--preview) (goto-char origin))))

(defun dr--toggle ()
  (interactive)
  (let ((path (dr--path)))
    (when (and path (not (directory-name-p path)))
      (setq path (file-name-directory path)))
    (when path
      (let ((folded (dr-session-folded dr--session)))
        (setf (dr-session-folded dr--session)
              (if (member path folded) (delete path folded) (cons path folded))))
      (dr--draw path))))

(defun dr--focus-tree ()
  (interactive)
  (select-window (dr--window (dr-session-tree dr--session))))

(defun dr--enter ()
  (interactive)
  (if (directory-name-p (dr--path))
      (dr--toggle)
    (dr--preview)
    (select-window (dr--window (dr-session-preview dr--session)))))

(defun dr--adjacent-file (direction)
  "Preview the adjacent file in review order and reveal it in the tree."
  (let* ((files (dr-session-files dr--session))
         (index (cl-position (dr-session-current dr--session) files
                             :key #'car :test #'equal))
         (next (and index (+ index direction)))
         (path (and next (>= next 0) (car (nth next files)))))
    (when path
      (with-selected-window (dr--window (dr-session-tree dr--session))
        ;; File rows carry the original path object from the session list.
        (if-let* ((pos (text-property-any (point-min) (point-max) 'dr-path path)))
            (goto-char pos)
          (setf (dr-session-folded dr--session)
                (cl-remove-if (lambda (dir) (string-prefix-p dir path))
                              (dr-session-folded dr--session)))
          (dr--draw path))
        (dr--preview))
      t)))

(defun dr--file (direction)
  "Change files without moving focus away from the active review pane."
  (unless (dr--adjacent-file direction)
    (message (if (> direction 0) "Last changed file" "First changed file"))))

(defun dr--hunk (direction)
  "Move by hunk across files, stopping once on changes without text hunks."
  (select-window (dr--window (dr-session-preview dr--session)))
  (let ((start (point)))
    (beginning-of-line)
    (when (> direction 0) (forward-line))
    (cond
     ((re-search-forward "^@@+ " nil t direction)
      (beginning-of-line))
     ((dr--adjacent-file direction)
      (goto-char (if (> direction 0) (point-min) (point-max)))
      (if (re-search-forward "^@@+ " nil t direction)
          (beginning-of-line)
        (goto-char (point-min))))
     (t
      (goto-char start)
      (message "No more changes in this direction")))))

(defun dr--carry-position (position)
  "Map (LINE . COLUMN) through the zero-context diff in this buffer."
  (let ((line (car position)) (offset 0))
    (goto-char (point-min))
    (catch 'mapped
      (while (re-search-forward
              "^@@ -\\([0-9]+\\)\\(?:,\\([0-9]+\\)\\)? [+]\\([0-9]+\\)\\(?:,\\([0-9]+\\)\\)? @@" nil t)
        (let ((old (string-to-number (match-string 1)))
              (removed (string-to-number (or (match-string 2) "1")))
              (new (string-to-number (match-string 3)))
              (added (string-to-number (or (match-string 4) "1"))))
          ;; A zero-length range names the line immediately before the gap.
          (cond ((< line (if (zerop removed) (1+ old) old))
                 (throw 'mapped (cons (+ line offset) (cdr position))))
                ((< line (+ old removed))
                 (throw 'mapped (cons (if (zerop added) (1+ new) new) 0)))
                (t (cl-incf offset (- added removed))))))
      (cons (+ line offset) (cdr position)))))

(defun dr--buffer-diff (buffer rev path args)
  "Insert a diff from REV or disk to BUFFER, including unsaved edits."
  (let ((output (current-buffer))
        (snapshot (when rev (make-temp-file "dr-revision-"))))
    (unwind-protect
        (progn
          (when snapshot
            (with-temp-buffer
              (set-buffer-multibyte nil)
              (let ((coding-system-for-read 'no-conversion)
                    (coding-system-for-write 'no-conversion))
                (unless (zerop (call-process "git" nil t nil "cat-file" "blob"
                                             (concat rev ":" path)))
                  (user-error "Cannot read reviewed revision of %s" path))
                (write-region (point-min) (point-max) snapshot nil 'silent))))
          (with-current-buffer buffer
            (save-restriction
              (widen)
              (let ((coding-system-for-write buffer-file-coding-system))
                ;; Git returns 1 when --no-index finds differences.
                (unless (memq (apply #'call-process-region
                                     (point-min) (point-max) "git" nil output nil
                                     "diff" "--no-index" (append args (list "--" (or snapshot buffer-file-name) "-")))
                              '(0 1))
                  (user-error "Cannot compare live buffer for %s" path))))))
      (when snapshot (delete-file snapshot)))))

(defun dr--live-position (range path position)
  "Translate POSITION from the reviewed right side to the live file."
  (let* ((rev (and (string-match "\\.\\.\\.?\\(.+\\)\\'" range)
                   (match-string 1 range)))
         (buffer (find-buffer-visiting (expand-file-name path)))
         (dirty (and buffer (buffer-modified-p buffer)))
         (args '("--histogram" "--no-ext-diff" "--no-textconv" "--no-color"
                 "--ignore-cr-at-eol" "-U0" "--inter-hunk-context=0")))
    (if (not (or dirty rev))
        position
      (with-temp-buffer
        (if dirty
            (dr--buffer-diff buffer rev path args)
          (unless (zerop (magit-git-insert "diff" args rev "--" path))
            (user-error "Cannot compare working tree for %s" path)))
        (dr--carry-position position)))))

(defun dr--target (session path)
  "Return the working-tree line and character offset for the preview point."
  (with-selected-window (dr--window (dr-session-preview session))
    (save-excursion
      (let ((column (max 0 (1- (- (point) (pos-bol))))))
        (beginning-of-line)
        (unless (looking-at "^[ +-]")
          (setq column 0)
          (when (re-search-forward "^[+-]" nil t) (beginning-of-line)))
        (if-let* ((hunk (magit-diff--hunk-section))
                  (line (magit-diff-hunk-line hunk nil)))
            (dr--live-position (dr-session-range session) path
                               (cons line (if (looking-at "-") 0 column)))
          '(1 . 0))))))

(defun dr--edit ()
  (interactive)
  (let* ((session dr--session)
         (path (if (eq (current-buffer) (dr-session-tree session))
                   (dr--path) (dr-session-current session)))
         (file (expand-file-name (or path "") default-directory)))
    (unless (and (file-regular-p file) (file-in-directory-p file default-directory)) (user-error "No working-tree file for this entry"))
    (unless (equal path (dr-session-current session)) (dr--preview))
    (let ((target (dr--target session path))
          (win (dr-session-editor session)))
      (unless (window-live-p win)
        (setq win (split-window (dr--window (dr-session-preview session)) nil 'below))
        (setf (dr-session-editor session) win))
      (select-window win)
      (find-file file)
      (widen)
      (goto-char (point-min))
      (forward-line (max 0 (1- (car target))))
      (when (and (eobp) (bolp)) (forward-line -1))
      (forward-char (min (cdr target) (- (pos-eol) (point))))
      (recenter))))

(defun dr--quit ()
  (interactive)
  (let ((session dr--session))
    (set-window-configuration (dr-session-layout session))
    (dolist (buf (list (dr-session-tree session) (dr-session-preview session)))
      (when (buffer-live-p buf) (kill-buffer buf)))))

(defun dr--refresh ()
  (interactive)
  (let ((session dr--session))
    (with-selected-window (dr--window (dr-session-tree session))
      (let* ((files (dr--files (dr-session-range session)))
             (current (dr-session-current session)))
        (setf (dr-session-files session) files
              (dr-session-stats session) (dr--stats (dr-session-range session))
              (dr-session-folded session) nil)
        (dr--draw (if (assoc current files) current (caar files)))
        (dr--preview)))))

(define-derived-mode dr-tree-mode special-mode "Changed files"
  (setq-local truncate-lines t)
  (display-line-numbers-mode -1)
  (add-hook 'post-command-hook #'dr--follow-point nil t)
  (hl-line-mode 1))

(evil-set-initial-state 'dr-tree-mode 'emacs)
(keymap-set dr-tree-mode-map "j" (lambda () (interactive) (dr--move 1)))
(keymap-set dr-tree-mode-map "k" (lambda () (interactive) (dr--move -1)))
(keymap-set dr-tree-mode-map "TAB" #'dr--toggle)
(keymap-set dr-tree-mode-map "<tab>" #'dr--toggle)
(keymap-set dr-tree-mode-map "RET" #'dr--enter)
(keymap-set dr-tree-mode-map "g g" (lambda () (interactive)
                                     (goto-char (point-min))
                                     (if (directory-name-p (dr--path)) (dr--move 1) (dr--preview))))
(keymap-set dr-tree-mode-map "G" (lambda () (interactive) (goto-char (point-max)) (beginning-of-line) (dr--preview)))

(defun dr--keys ()
  (dolist (pair (list (cons "q" #'dr--quit) (cons "r" #'dr--refresh)
                      (cons "df" #'dr--edit)
                      (cons "]f" (lambda () (interactive) (dr--file 1)))
                      (cons "[f" (lambda () (interactive) (dr--file -1)))
                      (cons "]c" (lambda () (interactive) (dr--hunk 1)))
                      (cons "[c" (lambda () (interactive) (dr--hunk -1)))))
    (if (derived-mode-p 'dr-tree-mode)
        (define-key dr-tree-mode-map (kbd (car pair)) (cdr pair))
      (evil-local-set-key 'normal (kbd (car pair)) (cdr pair)))))

(defvar dr--input-history nil)
(defvar vertico-preselect)

(defun dr--read-range ()
  "Read a revision or range, offering recent commits in Git log order."
  (when dr--session (user-error "Close this review with q first"))
  (let* ((default-directory (or (magit-toplevel) (user-error "Outside a Git repository")))
         (entries (magit-git-lines "log" "-n200" "--no-color" "--no-show-signature"
                                   "--format=%h  %cs  %an  %s" "HEAD" "--"))
         ;; Keep literal refs and ranges selectable even if they match a subject.
         (vertico-preselect 'prompt)
         (choice (completing-read
                  "Review revision vs worktree or A..B (C-n selects): "
                  (lambda (str pred action)
                    (if (eq action 'metadata)
                        '(metadata (display-sort-function . identity)
                                   (cycle-sort-function . identity))
                      (complete-with-action action entries str pred)))
                  nil nil nil 'dr--input-history "HEAD")))
    (if (member choice entries)
        (substring choice 0 (string-search " " choice))
      (string-trim choice))))

;;;###autoload
(defun diff-review (input)
  "Review tracked changes from a revision, or compare A..B or A...B."
  (interactive (list (dr--read-range)))
  (when dr--session (user-error "Close this review with q first"))
  (let* ((root (or (magit-toplevel) (user-error "Outside a Git repository")))
         (default-directory root)
         (range (dr--range input))
         (files (dr--files range))
         (session (dr-create :layout (current-window-configuration)
                             :range range :label (if (string-match-p "\\.\\." input)
                                                      input (concat input " → working tree"))
                             :files files :stats (dr--stats range)
                             :tree (generate-new-buffer "*Review files*")
                             :preview (generate-new-buffer "*Review diff*")))
         ready)
    (unwind-protect
        (progn
          (delete-other-windows)
          (let* ((width (min 48 (max 24 (/ (window-width) 4))))
                 (right (split-window-right width)))
            (switch-to-buffer (dr-session-tree session))
            (dr-tree-mode)
            (setq-local dr--session session default-directory root)
            (dr--keys)
            (dr--draw (caar files))
            (with-selected-window right
              (switch-to-buffer (dr-session-preview session))
              (magit-diff-mode)
              (setq-local dr--session session default-directory root)
              (evil-normal-state)
              (dr--keys)
              (evil-local-set-key 'normal (kbd "RET") #'dr--focus-tree)
              (evil-local-set-key 'normal [remap magit-diff-visit-worktree-file]
                                  #'dr--focus-tree))
            (dr--preview)
            (setq ready t)))
      (unless ready
        (let ((dr--session session)) (dr--quit))))))

(provide 'diff-review)
;;; diff-review.el ends here
