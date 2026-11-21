;;; Source-built Python build plugin used by pinned uv projects.
(define-module (under-sea packages python-uv-build-tools)
  #:use-module (guix packages)
  #:use-module (guix download)
  #:use-module (guix base16)
  #:use-module (guix gexp)
  #:use-module ((guix licenses) #:prefix license:)
  #:use-module (guix build-system pyproject)
  #:use-module (gnu packages python-build)
  #:use-module (gnu packages python-xyz))

(define-public python-uv-dynamic-versioning
  (package
    (name "python-uv-dynamic-versioning")
    (version "0.8.2")
    (source
     (origin
       (method url-fetch)
       (uri "https://files.pythonhosted.org/packages/9a/9e/1cf1ddf02e5459076b6fe0e90e1315df461b94c0db6c09b07e5730a0e0fb/uv_dynamic_versioning-0.8.2.tar.gz")
       (sha256 (base16-string->bytevector "a9c228a46f5752d99cfead1ed83b40628385cbfb537179488d280853c786bf82"))))
    (build-system pyproject-build-system)
    (arguments '(#:tests? #f))
    (native-inputs (list python-hatchling))
    (propagated-inputs (list python-dunamai python-hatchling python-jinja2
                             python-pydantic python-tomlkit))
    (home-page "https://github.com/ninoseki/uv-dynamic-versioning")
    (synopsis "Dynamic version build plugin for Python projects")
    (description "This Hatch plugin derives package versions from VCS metadata
and supports the published source archives used by Python projects.")
    (license license:expat)))

