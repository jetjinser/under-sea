;;; Pinned node-addon-api source required by the native node-pty binding.
(define-module (under-sea packages node-addon-api-lock)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix base16))

(define-public %node-addon-api-source
  (origin
    (method url-fetch)
    (uri "https://registry.npmjs.org/node-addon-api/-/node-addon-api-7.1.1.tgz")
    (file-name "node-addon-api-7.1.1.tgz")
    (sha256 (base16-string->bytevector
             "b10455d15a977c0cd17a1cb0eb679e03d939f8ef8d4302eb33e1f78dacc71f82"))))
