;;; Pinned, source-built Go esbuild executables for Node package builds.
(define-module (under-sea packages node-esbuild)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix base16)
  #:use-module (guix gexp)
  #:use-module (guix utils)
  #:use-module (gnu packages web))

(define-public (esbuild-node-version version hash)
  (package
    (inherit esbuild)
    (name (string-append "esbuild-node-" version))
    (version version)
    (source
     (origin
       (method url-fetch)
       (uri (string-append "https://codeload.github.com/evanw/esbuild/tar.gz/refs/tags/v"
                           version))
       (file-name (string-append "esbuild-" version ".tar.gz"))
       (sha256 (base16-string->bytevector hash))
       (modules '((guix build utils)))
       (snippet #~(delete-file-recursively "npm"))))
    ;; Retain the exact x/sys input selected by the pinned Guix channel.
    (arguments
     (substitute-keyword-arguments (package-arguments esbuild)
       ((#:tests? tests? #t) #f)))))

(define-public esbuild-node-0.28.1
  (esbuild-node-version
   "0.28.1" "65c756fa87d43178ac4a5242454c2bd0fde325f8ecf77997f8fa4b88f94d5cd2"))

(define-public esbuild-node-0.28.2
  (esbuild-node-version
   "0.28.2" "300162f899361d9f0263065f8728ef9086dcfc1a3d36bcbc4e0abe5de9c58bf8"))
