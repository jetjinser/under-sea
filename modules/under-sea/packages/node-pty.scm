;;; Source-built node-pty binding for REA.
(define-module (under-sea packages node-pty)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (guix download)
  #:use-module (guix base16)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system gnu)
  #:use-module (gnu packages node)
  #:use-module (gnu packages web)
  #:use-module (under-sea packages node-esbuild)
  #:use-module (under-sea packages node-addon-api-lock))

(define-public node-pty-source
  (package
    (name "node-pty-source")
    (version "1.1.0")
    (source
     (origin
       (method url-fetch)
       (uri "https://codeload.github.com/microsoft/node-pty/tar.gz/refs/tags/v1.1.0")
       (file-name "node-pty-1.1.0.tar.gz")
       (sha256 (base16-string->bytevector
                "22351cf7fc9fbc3d87863a47d95810d696af25b354e6a65ed44846e4f47a847d"))))
    (build-system gnu-build-system)
    (native-inputs (list node esbuild-node-0.28.1))
    (inputs (list node))
    (arguments
     (list
      #:phases
      #~(modify-phases %standard-phases
          (delete 'bootstrap)
          (delete 'configure)
          (delete 'check)
          (replace 'build
            (lambda _
              (mkdir "addon-source")
              (invoke "tar" "xf"
                      #$%node-addon-api-source
                      "-C" "addon-source")
              (mkdir-p "build/Release")
              (invoke "g++" "-std=c++17" "-shared" "-fPIC" "-Wall" "-O2"
                      "-D_FORTIFY_SOURCE=2" "-DNAPI_CPP_EXCEPTIONS"
                      "-DNODE_GYP_MODULE_NAME=pty"
                      (string-append "-I" #$(file-append node "/include/node"))
                      "-Iaddon-source/package" "src/unix/pty.cc"
                      "-o" "build/Release/pty.node" "-lutil")
              (apply invoke
                     (append '("esbuild") (find-files "src" "\\.ts$")
                             '("--outdir=lib" "--outbase=src" "--platform=node"
                               "--format=cjs" "--target=node24")))))
          (replace 'install
            (lambda _
              (let ((directory (string-append #$output "/lib/node_modules/node-pty")))
                (mkdir-p directory)
                (copy-recursively "lib" (string-append directory "/lib"))
                (copy-recursively "build/Release" (string-append directory "/build/Release"))
                (copy-recursively "typings" (string-append directory "/typings"))
                (install-file "package.json" directory)
                (install-file "LICENSE" directory)))))))
    (home-page "https://github.com/microsoft/node-pty")
    (synopsis "Source-built pseudoterminal binding for Node.js")
    (description "Builds node-pty's Unix C++ binding using Guix Node headers
and the locked node-addon-api headers. TypeScript sources are compiled locally;
npm prebuild download scripts are not executed.")
    (license license:expat)))
