;;; org-b64.el --- Base64-encode files into Org for easy sharing -*- lexical-binding: t -*-

;; SPDX-FileCopyrightText: © flandrew <https://flandrew.srht.site/listful>

;;---------------------------------------------------------------------------
;; Author:    flandrew
;; Created:   2021-06-09
;; Updated:   2025-03-17
;; Keywords:  files, outlines
;; Homepage:  <https://flandrew.srht.site/listful/software.html>
;;---------------------------------------------------------------------------
;; Package-Version:  0.5-git
;; Package-Requires: ((emacs "25.1"))
;;---------------------------------------------------------------------------

;; SPDX-License-Identifier: GPL-3.0-or-later

;; This file is free software; you can redistribute it and/or modify
;; it under the terms of the GNU General Public License as published
;; by the Free Software Foundation, either version 3 of the License,
;; or (at your option) any later version.
;;
;; This file is distributed in the hope that it will be useful,
;; but WITHOUT ANY WARRANTY; without even the implied warranty of
;; MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
;; GNU General Public License for more details.
;;
;; You should have received a copy of the GNU General Public License
;; along with this file. If not, see <https://www.gnu.org/licenses/>.

;;; Commentary:
;;
;; With Org B64 you can easily Base64-encode files into an org file. This
;; makes possible the easy embedding as plain text of binaries such as images,
;; audio, and compressed files for later extraction or sharing with friends.
;;
;;;; For all the details, please do see the README
;;
;; Open it easily with:
;;   (find-file-read-only "README.org")   <--- C-x C-e here¹
;;
;; or from any buffer:
;;   M-x org-b64-see-readme
;;
;; or read it online:
;;   <https://flandrew.srht.site/listful/sw-emacs-org-b64.html>
;;
;; ¹ or the key that ‘eval-last-sexp’ is bound to, if not C-x C-e.
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;

;;; Acknowledgments:
;;
;; Function ‘org-b64--f-read-bytes’ was copied verbatim from f.el's
;; ‘f-read-bytes’, so that there would be no external dependencies for
;; *creating* org-b64 blocks.
;;
;; About f.el:
;;   SPDX-FileCopyrightText:  © 2013 Johan Andersson
;;   SPDX-License-Identifier: GPL-3.0-or-later
;;   Author:                  Johan Andersson
;;   Homepage:                <https://github.com/rejeep/f.el>
;;
;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;;



;;; Code:
;;;; Libraries

(require 'seq)       ; ‘seq-position’
(require 'org)       ; ‘org-previous-block’, ‘org-cycle’
(require 'org-macs)  ; ‘org-with-wide-buffer’
(require 'lisp-mnt)  ; ‘lm-summary’, ‘lm-homepage’, ‘lm-version’, ‘lm-header’
(eval-when-compile
  (require 'subr-x)) ; ‘string-join’


;;;; Package metadata

(defvar org-b64--name "Org B64")

(defvar org-b64--dot-el
  (format "%s.el" (file-name-sans-extension (eval-and-compile
                                              (or load-file-name
                                                  buffer-file-name)))))
(defvar org-b64--readme-org
  (expand-file-name "README.org" (file-name-directory org-b64--dot-el)))

(defvar org-b64--summary  (lm-summary   org-b64--dot-el))
(defvar org-b64--homepage (lm-homepage  org-b64--dot-el))
(defvar org-b64--version  (lm-with-file org-b64--dot-el
                            (or (lm-header "package-version")
                                (lm-version))))


;;;; Customizable variables

(defgroup org-b64 nil
  (format "%s." org-b64--summary)
  :group 'files
  :group 'org
  :link  '(emacs-library-link :tag "Lisp file" "org-b64.el")
  :link  `(file-link :tag "README.org" ,org-b64--readme-org)
  :link  `(url-link  :tag "Homepage"   ,org-b64--homepage))

(defcustom org-b64-hide-blocks-on-startup t
  "When on (non-nil), add a ‘#+startup’ line to make blocks show up folded."
  :package-version '(org-b64 "0.3.0")
  :type 'boolean)

(defcustom org-b64-add-instruction-p t
  "Whether to ever add instruction on how to batch-save."
  :package-version '(org-b64 "0.3.0")
  :type 'boolean)

(defcustom org-b64-min-files-to-add-instruction 3
  "Minimum number of files needed to add instruction on how to batch-save.
Only considered when ‘org-b64-add-instruction-p’ is non-nil."
  :package-version '(org-b64 "0.3.0")
  :type 'natnum)

(defcustom org-b64-rec-path "~/org-b64/"
  "The suggested path for files to be decoded+saved later.
This is what your recipients will see, and where it will be saved, if they
don’t change it."
  :package-version '(org-b64 "0.3.0")
  :type 'directory)

(defcustom org-b64-save-file-function :bash
  "Choice of function to use for the decoding block.
Bash:  requires that the recipients have Bash in their system.
Elisp: requires that the recipients have the f.el library in their Emacs."
  :package-version '(org-b64 "0.3.0")
  :type '(choice (const :tag "Bash"  :bash)
                 (const :tag "Elisp" :elisp)))


;;;; Other variables

(defvar org-b64--save-file-elisp-b64d  "
KGFuZCAob3JnLXN0cmluZy1udy1wIGQpCiAgICAgKG9yZy1zdHJpbmctbnctcCBmKQogICAgIChv
cmctc3RyaW5nLW53LXAgKHN1YnN0cmluZyBmNjQgMCAzKSkgOyBtdWNoIGZhc3RlcgogICAgIChp
ZiAobm90IChyZXF1aXJlICdmIG5pbCB0KSkKICAgICAgICAgKG1lc3NhZ2UgIldlIG5lZWQgdGhl
IGYuZWwgbGlicmFyeSIpCiAgICAgICAobGV0ICgoZmlsZSAoY29uY2F0IGQgZikpCiAgICAgICAg
ICAgICAoZXJyLW1zZyAiYnV0IGRvZXMgbm90IHNlZW0gdG8gbWF0Y2ggdGhlIG9yaWdpbmFsLiBW
ZXJpZnkuIikpCiAgICAgICAgICh3aGVuIChpZiAoZmlsZS1yZWd1bGFyLXAgZmlsZSkKICAgICAg
ICAgICAgICAgICAgICh5ZXMtb3Itbm8tcCAoY29uY2F0ICJGaWxlICIgZiAiIGV4aXN0cy4gT3Zl
cndyaXRlPyIpKQogICAgICAgICAgICAgICAgIHQpCiAgICAgICAgICAgKG1rZGlyIGQgIi1wIikK
ICAgICAgICAgICAoZi13cml0ZS1ieXRlcyAoYmFzZTY0LWRlY29kZS1zdHJpbmcgZjY0KSBmaWxl
KQogICAgICAgICAgIChpZiAobGV0ICgoY2FzZS1mb2xkLXNlYXJjaCAnaWdub3JlLWNhc2UpCiAg
ICAgICAgICAgICAgICAgICAgIChyZSAocmVnZXhwLXF1b3RlIChzZWN1cmUtaGFzaCAnc2hhMjU2
IChmLXJlYWQgZmlsZSkpKSkpCiAgICAgICAgICAgICAgICAgKHN0cmluZy1tYXRjaC1wIHJlIHNo
YSkpCiAgICAgICAgICAgICAgIChtZXNzYWdlICJGaWxlICVzIGhhcyBiZWVuIHNhdmVkIGNvcnJl
Y3RseS4iIGYpCiAgICAgICAgICAgICAobWVzc2FnZSAiRmlsZSAlcyBoYXMgYmVlbiBzYXZlZCwg
JXMiIGYgZXJyLW1zZykpKSkpKQo="
  "Elisp function block to be inserted.
It will later be used to decode and write files when the user wants it.

Parameters ‘d’, ‘f’ and ‘f64’ will be passed by the ‘#+call:’ line.

It’s base-64’d here for convenience: it preserves indentation. Please do
decode and verify it with (org-b64--verify-save-file-function :elisp).")

(defvar org-b64--save-file-bash-b64d  "
KFtbIC16ICIkZCIgXV0gfHwgW1sgLXogIiRmIiBdXSB8fCBbWyAteiAiJGY2NCIgXV0pICYmIGV4
aXQKZGlyPSIkKHNlZCAic3xefnwkSE9NRXwiIDw8PCAiJGQiKSI7IGZkPSIkZGlyLyRmIgpta2Rp
ciAtcCAiJGRpciIgJiYgY2QgIiRkaXIiIHx8IGV4aXQKW1sgLWYgIiRmZCIgXV0gJiYgeyBlY2hv
ICJGaWxlICRmIGV4aXN0cyBhbmQgd2FzIE5PVCBvdmVyd3JpdHRlbiI7IGV4aXQgO30gfHwKICAg
IHsgYmFzZTY0IC1kID4gIiRmZCIgPDw8ICIkZjY0IiAmJiBlY2hvIC1uICJGaWxlICRmIGhhcyBi
ZWVuIHNhdmVkICIKICAgICAgcz0iJChzaGEyNTZzdW0gIiRmIikiCiAgICAgIFxncmVwIC1xICIk
e3MvLyAqL30gICokZiIgPDw8ICIkc2hhIiAmJgogICAgICAgICAgZWNobyAiY29ycmVjdGx5LiIg
fHwKICAgICAgICAgIGVjaG8gImJ1dCBkb2VzIG5vdCBzZWVtIHRvIG1hdGNoIHRoZSBvcmlnaW5h
bC4gRXJyb3I/IFZlcmlmeS4iIDt9Cg=="
  "Bash function block to be inserted.
It will later be used to decode and write files when the user wants it.

Parameters ‘d’, ‘f’ and ‘f64’ will be passed by the ‘#+call:’ line.

It’s base-64’d here for convenience: it avoids multiple escapings. Please do
decode and verify it with (org-b64--verify-save-file-function :bash).")


;;;; Functions
;;;;; Borrowed

;; Copied verbatim from the f.el library. Added "org-b64-" prefix.
(defun org-b64--f-read-bytes (path)
  "Read binary data from PATH.
Return the binary data as unibyte string."
  (with-temp-buffer
    (set-buffer-multibyte nil)
    (setq buffer-file-coding-system 'binary)
    (insert-file-contents-literally path)
    (buffer-substring-no-properties (point-min) (point-max))))


;;;;; Auxiliary

(defun org-b64--verify-save-file-function (opt)
  "Decodes a save-file-function function for verification and editing.
Options OPT for FUN are: ‘:bash’ and ‘:elisp’."
  (let* ((mode (pcase opt
                 (:bash  'shell-script-mode)
                 (:elisp 'emacs-lisp-mode)))
         (bfb  (pcase opt
                 (:bash  'org-b64--save-file-bash-b64d)
                 (:elisp 'org-b64--save-file-elisp-b64d)))
         (buf  (get-buffer-create (concat "*" (symbol-name bfb) "*")))
         (dec  (base64-decode-string (symbol-value bfb))))
    (switch-to-buffer buf)   (funcall mode)   (insert dec)))

(defun org-b64--only-files (directory &optional full)
  "Given a DIRECTORY, return list with its regular files. Non-recursive.
If FULL is non-nil, return absolute filenames instead of relative."
  (remove 'nil (mapcar (lambda (elt) (when (file-regular-p elt) elt))
                       (directory-files directory full))))

(defun org-b64--listify-and-expand-filenames (path)
  "Given a PATH, return a list of all valid regular files.
If PATH is a file, make a list with it. If a directory, make a list of all
regular files in it, non-recursively. If it doesn’t exist, return error.
An empty string is the same as ‘default-directory’, so it returns a list of
all files in it."
  (or (file-exists-p path)
      (user-error "File or directory %s doesn’t exist" path))
  (cond ((file-directory-p path)   (org-b64--only-files path t))
        ((file-regular-p path)    (list (expand-file-name path)))
        (:otherwise  (error "Not a file or directory: %s" path))))

(defun org-b64--select-src-files (path)
  "Given a PATH, return a list with selected files."
  (org-b64--listify-and-expand-filenames
   (or path
       (read-file-name "File or directory to base64-encode: "
                       default-directory)
       (user-error "No file or directory was selected"))))

(defun org-b64--hide-last-block ()
  "Collapse the last block inserted.
You can toggle a block’s visibility with \\[org-cycle]."
  (org-previous-block 1) (org-cycle) (next-logical-line))

(defun org-b64--stringer (src-files str-format separator)
  "Make strings for block headers and contents.
You need SRC-FILES, a STR-FORMAT and a SEPARATOR."
  (string-join (mapcar (lambda (f)
                         (let ((fname (file-name-nondirectory f)))
                           (format str-format
                                   (seq-position src-files f)
                                   fname)))
                       src-files)
               separator))

(defun org-b64--make-hideblocks-line ()
  "Add a line to hide blocks’ contents, so that they show up nicely folded."
  (when org-b64-hide-blocks-on-startup (insert "#+startup: hideblocks\n\n")))

(defun org-b64--make-bash-expert-block (src-files rec-path)
  "Given a list of full-path SRC-FILES, create Bash \"expert\" block.
REC-PATH is the path suggested for the recipient."
  (insert "\n#+name: org-b64-save-files"
          "\n#+header: "
          (org-b64--stringer src-files
                             ":var f%.2d=%s.b64"
                             " ")
          "\n#+begin_src bash :results table :var sha=sha256"
          "\nmkdir -p " rec-path " && cd \"$_\" || exit\n"
          (org-b64--stringer src-files
                             "<<< \"$f%.2d\"  base64 -d  > \"%s\""
                             "\n")
          "\n<<< \"$sha\"  sha256sum -c | tr -d :"
          "\n#+end_src\n")
  (org-b64--hide-last-block))

(defun org-b64--make-sha256-list-block (src-files)
  "Given a list of full-path SRC-FILES, create a block with their sha256."
  (insert "\n#+name: sha256"
          "\n#+begin_example\n"
          (string-join (mapcar (lambda (f)
                                 (shell-command-to-string
                                  (concat "sha256sum \"" f "\" | "
                                          "sed 's|  .*/|  |'")))
                               src-files))
          "#+end_example\n")
  (org-b64--hide-last-block))

(defun org-b64--make-encoded-blocks (src-files)
  "Given a list of full-path SRC-FILES, create base64-encoded blocks."
  (dolist (file src-files)
    (insert "\n#+name: " (file-name-nondirectory file) ".b64"
            "\n#+begin_example\n"
            (base64-encode-string (org-b64--f-read-bytes file))
            "\n#+end_example\n")
    (org-b64--hide-last-block)))

(defun org-b64--make-instructions (src-files rec-path)
  "Given a list of full-path SRC-FILES, create instructions text.
REC-PATH is the path suggested for the recipient."
  (insert "Pressing =C-c C-c= over a =#+call= line will save the file "
          "in this folder: [[" rec-path "]].\n")
  (and org-b64-add-instruction-p
       (>= (length src-files) org-b64-min-files-to-add-instruction)
       (insert "=C-c C-v C-s= evaluates the subtree. "
               "=C-c C-v C-b= evaluates the buffer. "
               "Use one to save many at once.\n"
               "If you then press undo (usually =C-/=), the results messages "
               "disappear, but you keep the effects.\n"))
  (insert "\n"))

(defun org-b64--make-call-lines (src-files rec-path)
  "Given a list of full-path SRC-FILES, create #+call: lines.
REC-PATH is the path suggested for the recipient."
  (dolist (file  src-files)
    (let ((fname (file-name-nondirectory file)))
      (insert "#+call: org-b64-save-file("
              "d=\""  rec-path "\", "
              "f=\""  fname    "\", "
              "f64="  fname    ".b64)\n"))))

(defun org-b64--make-src-block (dec-fun)
  "Given a chosen decoding function (DEC-FUN), create src block."
  (insert "\n#+name: org-b64-save-file\n"
          "#+header: :var d=\"\" :var f=\"\" :var f64=\"\" :var sha=sha256\n"
          ;; remove the ":"
          "#+begin_src " (substring (symbol-name dec-fun) 1) "\n"
          (base64-decode-string (pcase dec-fun
                                  (:bash  org-b64--save-file-bash-b64d)
                                  (:elisp org-b64--save-file-elisp-b64d)
                                  (_      (error "Function missing"))))
          "#+end_src\n")
  (org-b64--hide-last-block))


;;;;; Core

;;;###autoload
(defun org-b64-add-files (&optional dec-fun src-path rec-path)
  "Base64-encode files and insert into the current org buffer.
Read a source path from the minibuffer; then create org-babel
blocks which, when executed, save the corresponding files in the
recipient’s computer. The saved files’ SHA256 hashes are verified
against the provided ones.

To save a file, press \\[org-ctrl-c-ctrl-c] on the block.

DEC-FUN is the decoding function to be used. When nil, it defaults
to ‘org-b64-save-file-function’. Note that this refers to the
function that will be inserted and shown to the recipient. With one
\\[universal-argument], it uses the other function (Elisp if the
default is Bash, and vice-versa).

SRC-PATH is a file or directory to encode. If you provide a
directory, all regular files in it (non-recursive) will be encoded
individually. If nil, you’ll be prompted to choose.

REC-PATH is the suggested path for files to be decoded+saved later.
This is what your recipient will see, and where it would be saved,
if they don’t change it. If nil, it uses the value from
‘org-b64-rec-path’."
  (interactive "P")
  (setq dec-fun  (pcase dec-fun
                   ('()  org-b64-save-file-function)
                   ('(4) (if (equal :bash org-b64-save-file-function)
                             :elisp
                           :bash))
                   (_    dec-fun))
        rec-path (file-name-as-directory (or rec-path org-b64-rec-path)))
  (let ((src-files (org-b64--select-src-files src-path)))
    ;; 0. Instructions :: how the recipient can save it.
    ;; 1. The #+call :: calls function with encoded data’s name as argument.
    ;; 2. The #+src bash|elisp  :: function used to decode and write the file.
    ;; 3. An #+example block    :: sha256 list
    ;; 4. More #+example blocks :: base-64’d data
    (org-with-wide-buffer
     (org-b64--make-hideblocks-line)
     (org-b64--make-instructions      src-files rec-path)
     (org-b64--make-call-lines        src-files rec-path)
     (org-b64--make-src-block         dec-fun)
     (org-b64--make-sha256-list-block src-files)
     (org-b64--make-encoded-blocks    src-files))))

;;;###autoload
(defun org-b64-add-files-expert (&optional _ src-path rec-path)
  "Make Base64 blocks from files. No warnings, no frills.
Less safeguards, but cleaner. *Use responsibly*.

It assumes that no explanation is needed; that the recipients know what
they’re doing; that they will look at the code before executing; that they
will modify paths and names as desired; etc.

To use this function, you need Bash. The recipient, too, needs Bash
to decode.

See ‘org-b64-add-files’ for explanation on SRC-PATH and REC-PATH."
  (interactive)
  (setq rec-path (file-name-as-directory (or rec-path org-b64-rec-path)))
  (let ((src-files (org-b64--select-src-files src-path)))
    ;; 1. The #+src bash block  :: decode and save files
    ;; 2. An #+example block    :: sha256 list
    ;; 3. More #+example blocks :: base-64’d data
    (org-with-wide-buffer
     (org-b64--make-hideblocks-line)
     (insert "[[" rec-path "]]\n")  ; link to destination directory
     (org-b64--make-bash-expert-block src-files rec-path)
     (org-b64--make-sha256-list-block src-files)
     (org-b64--make-encoded-blocks    src-files))))

;;;###autoload
(defun org-b64-add-file-minimal (&optional _ src-path rec-path)
  "Make Base64 block from a file. Minimalist version.
No safeguards. A simple src block. One file only."
  (interactive)
  (setq rec-path (file-name-as-directory (or rec-path org-b64-rec-path))
        src-path (or src-path (read-file-name
                               "File to base64-encode: ")))
  (let* ((filename (file-name-nondirectory src-path))
         (b64-text (base64-encode-string
                    (org-b64--f-read-bytes src-path)))
         (template "\
#+name: %s
#+begin_src bash :results silent
mkdir -p %s; cd \"$_\"\ || exit
base64 -d > %s <<<\"
%s\"
#+end_src"))
    (insert (format template filename rec-path filename b64-text))
    (org-previous-block 1) (org-cycle)))


;;;;; See README

;;;###autoload
(defun org-b64-see-readme (&optional heading narrow)
  "Open org-b64's README.org file.
Search for the file in org-b64.el's directory.

If found, open it read-only.

If optional argument HEADING is passed, try to navigate to the
heading after opening it. HEADING should be a string.

If optional argument NARROW is non-nil, narrow to that heading.
This argument has no effect if HEADING is nil or not found."
  (interactive)
  (let ((readme org-b64--readme-org))
    (if (file-exists-p readme)
        (let ((pr (make-progress-reporter
                   (format "Opening %s ... "
                           (abbreviate-file-name readme)))))
          (find-file-read-only readme)
          (when heading
            (org-b64--goto-org-heading heading narrow))
          (progress-reporter-done pr))
      (message "Couldn't find %s's README.org" org-b64--name))))

(defun org-b64--goto-org-heading (heading &optional narrow)
  "Navigate to org HEADING and optionally NARROW to it."
  (let* ((hrx (format "^[*]+ %s" heading))
         (pos (save-match-data
                (save-excursion
                  (save-restriction
                    (widen)
                    (goto-char (point-max))
                    (re-search-backward hrx nil t 1))))))
    (when pos
      (widen)
      (goto-char pos)
      (if (and narrow (fboundp 'org-narrow-to-subtree))
          (org-narrow-to-subtree)
        (recenter-top-bottom 1))
      (when (fboundp 'outline-show-subtree)
        (outline-show-subtree))
      (when (fboundp 'org-flag-drawer)
        (save-excursion
          (forward-line 1)
          (org-flag-drawer t))))))

;;;###autoload
(defun org-b64-see-news ()
  "See the News in org-b64's README.org file."
  (interactive)
  (org-b64-see-readme "News" 'narrow)
  (org-b64--display-org-subtree))

(defun org-b64--display-org-subtree ()
  "Selectively display org subtree."
  (let ((cmds '(outline-hide-subtree
                outline-show-children
                outline-next-heading
                outline-show-branches)))
    (and (fboundp (nth 0 cmds))
         (fboundp (nth 1 cmds))
         (fboundp (nth 2 cmds))
         (fboundp (nth 3 cmds))
         (mapc #'funcall cmds))))


;;;; Wrapping up

(provide 'org-b64)

;; Local Variables:
;; coding:                     utf-8
;; indent-tabs-mode:           nil
;; sentence-end-double-space:  nil
;; outline-regexp:             ";;;;* "
;; End:

;;; org-b64.el ends here
