;;; telega-url-shorten-nerd.el --- short telega url use nerd icons  -*- lexical-binding: t; -*-

;; Copyright (C) 2025  lizqwer scott

;; Author: lizqwer scott <lizqwerscott@gmail.com>
;; Keywords: lisp

;; This program is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published by
;; the Free Software Foundation, either version 3 of the License, or
;; (at your option) any later version.

;; This program is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
;; GNU General Public License for more details.

;; You should have received a copy of the GNU General Public License
;; along with this program.  If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:

;;; ellit-org:
;; ** /telega-url-shorten-nerd.el/ -- Makes urls look nicer
;;
;; source form [[https://github.com/zevlg/telega.el/blob/master/contrib/telega-url-shorten.el][telega-url-shorten]]
;;
;; Depends on
;; [[https://github.com/rainstormstudio/nerd-icons.el][nerd-icons]]

;;; Code:
(require 'cl-lib)
(require 'telega)

(require 'nerd-icons)

(defgroup telega-url-shorten-nerd nil
  "Customization for `telega-url-shorten-nerd' minor mode."
  :prefix "telega-url-shorten-nerd"
  :group 'telega-modes)

;;; ellit-org:
;; Customizable options:
;;
;; - {{{user-option(telega-url-shorten-nerd-use-images, 2)}}}
(defcustom telega-url-shorten-nerd-use-images telega-use-images
  "*Non-nil to use images on graphics display."
  :type 'boolean
  :group 'telega-url-shorten-nerd)

;;; ellit-org:
;; - User Option: ~telega-url-shorten-nerd-regexps~
;;   {{{vardoc1(telega-url-shorten-nerd-regexps)}}}
;;
;;   To change ~:symbol~ or ~:svg-icon~ property for existing url
;;   shortening pattern use something like:
;;   #+begin_src
;;   (plist-put (cdr (assq '<LABEL> telega-url-shorten-nerd-regexps))
;;              :<PROP> <VALUE>)
;;   #+end_src
(defcustom telega-url-shorten-nerd-regexps
  (list
   `(github-issue
     :regexp "^https?://github.com/\\(.+\\)/issues/\\([0-9]+\\)"
     :symbol ,(nerd-icons-faicon "nf-fa-github")
     :replace "\\1#\\2"
     :svg-icon ("fa-brands/github-octocat.svg" :scale 0.72))
   `(github-repo
     :regexp "^https?://github.com/\\(.+\\)/\\(.*\\)"
     :symbol ,(nerd-icons-faicon "nf-fa-github")
     :replace "\\1/\\2"
     :svg-icon ("fa-brands/github-octocat.svg" :scale 0.72))
   `(gitlab-issue
     :regexp "^https?://gitlab.com/\\(.+\\)/issues/\\([0-9]+\\)"
     :symbol ,(nerd-icons-faicon "nf-fa-gitlab")
     :replace "\\1#\\2"
     :svg-icon ("fa-brands/gitlab-rgb.svg" :scale 0.75))
   `(gitlab-repo
     :regexp "^https?://gitlab.com/\\(.+\\)/\\(.*\\)"
     :symbol ,(nerd-icons-faicon "nf-fa-gitlab")
     :replace "\\1/\\2"
     :svg-icon ("fa-brands/gitlab-rgb.svg" :scale 0.75))
   `(youtube
     :regexp "^https?://\\(www\\.\\)?youtube.com/watch.*[?&]v=\\([^&]+\\).+"
     :symbol ,(nerd-icons-faicon "nf-fa-youtube_play")
     :replace "\\2"
     :svg-icon ("fa-brands/youtube-rgb.svg" :scale 0.6))
   `(youtube-shorts
     :regexp "^https?://\\(www\\.\\)?youtube.com/\\(shorts/[^&]+\\).+"
     :symbol ,(nerd-icons-faicon "nf-fa-youtube_play")
     :replace "\\2"
     :svg-icon ("fa-brands/youtube-rgb.svg" :scale 0.6))
   `(youtu-be
     :regexp "^https?://youtu.be/\\(.+\\)"
     :symbol ,(nerd-icons-faicon "nf-fa-youtube_play")
     :replace "\\1"
     :svg-icon ("fa-brands/youtube-rgb.svg" :scale 0.6))
   `(wikipedia
     :regexp "^https?://\\(\\w+.\\)\\{0,2\\}wikipedia.org/wiki/\\(.+\\)"
     :symbol ,(nerd-icons-faicon "nf-fa-wikipedia_w")
     :replace "wiki#\\2"
     :svg-icon ("fa-brands/wikipedia.svg" :scale 0.85))
   `(instagram
     :regexp "^https?://\\(www\\.\\)?instagram.com/\\(.+\\)"
     :symbol ,(nerd-icons-faicon "nf-fa-instagram")
     :replace "Instagram#\\2"
     :svg-icon ("fa-brands/instagram-rgb.svg" :scale 0.85))
   `(tiktok
     :regexp "^https?://\\(www\\|vm\\)\\.tiktok.com/\\(.+\\)"
     :symbol "♪"
     :replace "TikTok#\\2"
     :svg-icon ("fa-brands/tiktok-rgb.svg" :scale 0.85))
   )
  "Alist of patterns for URL shortening."
  :type 'alist
  :group 'telega-url-shorten-nerd)

;;; ellit-org:
;; - {{{user-option(telega-url-shorten-nerd-mode-for, 2)}}}
(defcustom telega-url-shorten-nerd-mode-for 'all
  "*Chat filter for `global-telega-url-shorten-nerd-mode'.
`global-telega-url-shorten-nerd-mode' enables urls shortening only for
chats matching this chat filter."
  :type 'list
  :group 'telega-url-shorten-nerd)

(defun telega-url-shorten-nerd--svg-icon (icon-name &rest props)
  (telega-create-image (telega-etc-file icon-name) nil nil
    :scale 1.0
    :ascent 'center
    :mask 'heuristic
    :max-height (telega-ch-height 0.8)
    :max-width (telega-cw-width 2)))

(defun telega-url-shorten-nerd--text-entity-apply (ent &optional object)
  "Change resulting `telega-display' property by shortening URL."
  (when (and telega-url-shorten-nerd-mode
           (eq 'textEntityTypeUrl (telega--tl-type (plist-get ent :type)))
           (not (telega--inhibit-telega-display-p 'telega-url-shorten-nerd)))
    (let* ((beg (plist-get ent :offset))
           (end (+ (plist-get ent :offset) (plist-get ent :length)))
           (ent-text (telega--desurrogate-apply
                      (if object
                          (substring object beg end)
                        (buffer-substring beg end))))
           (su-spec (cdr (cl-find ent-text telega-url-shorten-nerd-regexps
                                  :test (lambda (res pattern)
                                          (string-match
                                           (plist-get pattern :regexp) res))
                                  :key #'cdr))))
      (when su-spec
        (put-text-property
         beg end 'telega-display-by 'telega-url-shorten-nerd object)
        (put-text-property
         beg end 'telega-display
         (concat (propertize
                  (plist-get su-spec :symbol)
                  'display (when (and telega-use-images
                                    telega-url-shorten-nerd-use-images
                                    (plist-get su-spec :svg-icon))
                             (apply #'telega-url-shorten-nerd--svg-icon
                                    (plist-get su-spec :svg-icon))))
                 (replace-match (plist-get su-spec :replace)
                                t nil ent-text))
         object)))))

;;;###autoload
(define-minor-mode telega-url-shorten-nerd-mode
  "Toggle URLs shortening mode."
  :init-value nil :group 'telega-modes
  (if telega-url-shorten-nerd-mode
      (advice-add 'telega--text-entity-apply
                  :after #'telega-url-shorten-nerd--text-entity-apply)
    (advice-remove 'telega--text-entity-apply
                   #'telega-url-shorten-nerd--text-entity-apply)))

(defun telega-url-shorten-nerd-mode--maybe (&optional arg)
  (when (telega-chat-match-p telega-chatbuf--chat telega-url-shorten-nerd-mode-for)
    (telega-url-shorten-nerd-mode arg)))

;;;###autoload
(define-minor-mode global-telega-url-shorten-nerd-mode
  "Global mode to shorten the URLs."
  :init-value nil :global t :group 'telega-modes
  (if global-telega-url-shorten-nerd-mode
      (progn
        (add-hook 'telega-chat-mode-hook 'telega-url-shorten-nerd-mode--maybe)
        (dolist (buf (telega-chat-buffers))
          (with-current-buffer buf
            (telega-url-shorten-nerd-mode--maybe 1))))

    (remove-hook 'telega-chat-mode-hook 'telega-url-shorten-nerd-mode--maybe)
    (dolist (buf (telega-chat-buffers))
      (with-current-buffer buf
        (telega-url-shorten-nerd-mode -1)))))

(provide 'telega-url-shorten-nerd)
;;; telega-url-shorten-nerd.el ends here
