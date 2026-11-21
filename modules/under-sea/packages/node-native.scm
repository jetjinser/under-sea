;;; Source-built native Node binding used by Pi.
(define-module (under-sea packages node-native)
  #:export (native-binding lightningcss-node)
  #:use-module (guix packages)
  #:use-module (guix gexp)
  #:use-module (under-sea gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system gnu)
  #:use-module (gnu packages rust)
  #:use-module (gnu packages python)
  #:use-module (gnu packages pkg-config)
  #:use-module (gnu packages cmake)
  #:use-module (gnu packages llvm)
  #:use-module (under-sea packages pi-native-lock))

(define (native-binding name version source crates cargo-package library node-name license)
  (package
    (name name)
    (version version)
    (source source)
    (build-system gnu-build-system)
    (native-inputs (list rust-1.95 (list rust-1.95 "cargo") python-minimal
                         pkg-config cmake-minimal clang-15))
    (arguments
     (list
      #:modules '((guix build gnu-build-system) (guix build utils) (ice-9 match))
      #:phases
      #~(modify-phases %standard-phases
          (delete 'bootstrap)
          (delete 'configure)
          (delete 'check)
          (add-before 'build 'prepare-native-sources
            (lambda _
              (setenv "CARGO_HOME" (string-append (getcwd) "/cargo-home"))
              (setenv "CARGO_BUILD_JOBS" (number->string (min 2 (parallel-job-count))))
              (setenv "CARGO_PROFILE_RELEASE_DEBUG" "0")
              (setenv "CARGO_PROFILE_RELEASE_LTO" "false")
              (setenv "CC" "gcc")
              (setenv "CXX" "g++")
              (setenv "LIBCLANG_PATH" #$(file-append clang-15 "/lib"))
              (setenv "RUSTFLAGS" "-C linker=gcc")
              (call-with-output-file "crate-sources.tsv"
                (lambda (port)
                  (for-each (match-lambda
                              ((name checksum source)
                               (format port "~a\t~a\t~a~%" name checksum source)))
                            '#$crates)))
              (invoke "python3" #$(under-sea-script "prepare-node-native.py"))))
          (replace 'build
            (lambda _
              (invoke "cargo" "build" "--release" "--offline" "--locked"
                      "-p" #$cargo-package)))
          (replace 'install
            (lambda _
              (let ((directory (string-append #$output "/lib/node_modules/" #$node-name)))
                (mkdir-p directory)
                (copy-file (string-append "target/release/" #$library)
                           (string-append directory "/binding.node"))
                (call-with-output-file (string-append directory "/package.json")
                  (lambda (port)
                    (format port "{\"name\":\"~a\",\"version\":\"~a\",\"main\":\"binding.node\"}~%"
                            #$node-name #$version)))))))))
    (supported-systems '("x86_64-linux"))
    (properties '((max-silent-time . 7200)))
    (home-page "https://github.com/parcel-bundler/lightningcss")
    (synopsis "Source-built native Node binding")
    (description "Builds a pinned native Node binding offline from its exact
Rust crate sources, replacing the npm platform binary package.")
    (license license)))

(define-public lightningcss-node
  (native-binding "lightningcss-node" "1.32.0"
                  %pi-lightningcss-source %pi-lightningcss-crates
                  "lightningcss_node" "liblightningcss_node.so"
                  "lightningcss-linux-x64-gnu" license:mpl2.0))
