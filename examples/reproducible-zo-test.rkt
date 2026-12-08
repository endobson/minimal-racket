#lang racket/base

(require
  (only-in racket make-base-namespace)
  bazel-tools/racket-compiler
  racket/file
  racket/runtime-path)

(define-runtime-path for-syntax-data-lib-zo "compiled/for-syntax-data-lib_rkt.zo")
(define-runtime-path for-syntax-data-example-zo "compiled/for-syntax-data-example_rkt.zo")

(define (assert-equal! label actual expected)
  (unless (equal? actual expected)
    (error 'reproducible-zo-test "~a: expected ~s, got ~s" label expected actual)))

(define (assert-no-leak! label zo-bytes)
  (when (regexp-match? #rx#"racket-compile-|repro-work-" zo-bytes)
    (error 'reproducible-zo-test "~a: found temporary staging path in .zo output" label)))

(define (compile-case work-dir pkg-rel src-name src-content extra-data-entries)
  (define src-rel (if pkg-rel (build-path pkg-rel src-name) (build-path src-name)))
  (define base-name (regexp-replace #rx"\\.rkt$" src-name ""))
  (define zo-rel
    (if pkg-rel
        (build-path pkg-rel "compiled" (string-append base-name "_rkt.zo"))
        (build-path "compiled" (string-append base-name "_rkt.zo"))))
  (define full-src (build-path work-dir src-rel))
  (define full-out (build-path work-dir "out" zo-rel))
  (make-parent-directory* full-src)
  (make-parent-directory* full-out)
  (call-with-output-file full-src #:exists 'replace
    (lambda (out) (display src-content out)))
  (parameterize ([current-directory work-dir])
    (run-single-compile
      (list "--links" "()"
            "--zo_files" "()"
            "--data_files" (format "~s" extra-data-entries)
            "--source_file" (path->string src-rel)
            "--output_file" (path->string (build-path "out" zo-rel))
            "--output_rel_path" (path->string zo-rel))))
  (file->bytes full-out))

(define (load-and-check zo-bytes pkg-rel mod-file-name runtime-data proc)
  (define run-dir (make-temporary-file "repro-run-~a" 'directory))
  (dynamic-wind
    void
    (lambda ()
      (define pkg-dir (if pkg-rel (build-path run-dir pkg-rel) run-dir))
      (define compiled-dir (build-path pkg-dir "compiled"))
      (make-directory* compiled-dir)
      (when runtime-data
        (for ([entry (in-list runtime-data)])
          (define p (build-path run-dir (car entry)))
          (make-parent-directory* p)
          (call-with-output-file p #:exists 'replace
            (lambda (out) (display (cdr entry) out)))))
      (define base-name (regexp-replace #rx"\\.rkt$" mod-file-name ""))
      (call-with-output-file (build-path compiled-dir (string-append base-name "_rkt.zo"))
        (lambda (out) (write-bytes zo-bytes out)))
      (parameterize ([current-namespace (make-base-namespace)])
        (proc (build-path pkg-dir mod-file-name))))
    (lambda ()
      (delete-directory/files run-dir #:must-exist? #f))))

(define (with-work-dirs proc)
  (define d1 (make-temporary-file "repro-work-1-~a" 'directory))
  (define d2 (make-temporary-file "repro-work-2-~a" 'directory))
  (dynamic-wind
    void
    (lambda () (proc d1 d2))
    (lambda ()
      (delete-directory/files d1 #:must-exist? #f)
      (delete-directory/files d2 #:must-exist? #f))))

(define (write-work-file dir rel content)
  (define p (build-path dir rel))
  (make-parent-directory* p)
  (call-with-output-file p #:exists 'replace
    (lambda (out) (display content out))))

;; 1. Verify Bazel-built staged .zo outputs do not embed temporary staging paths.
(assert-no-leak! "bazel for-syntax-data-lib_rkt.zo" (file->bytes for-syntax-data-lib-zo))
(assert-no-leak! "bazel for-syntax-data-example_rkt.zo" (file->bytes for-syntax-data-example-zo))

;; 2. Case A: Phase-1 (begin-for-syntax (define-runtime-path ...)) used in macro expansion.
(define phase1-self-source
  #<<RKT
#lang racket/base
(require (for-syntax racket/base racket/file racket/runtime-path))
(begin-for-syntax
  (define-runtime-path p "data.txt"))
(define-syntax (get-data stx)
  (datum->syntax stx (file->string p)))
(define expanded-val (get-data))
(provide expanded-val)
RKT
  )

(define phase1-zo
  (with-work-dirs
    (lambda (d1 d2)
      (for ([d (in-list (list d1 d2))])
        (write-work-file d "inputs/data.txt" "staged-data"))
      (define data-entries '(("pkg/data.txt" "inputs/data.txt")))
      (define b1 (compile-case d1 "pkg" "self-phase1.rkt" phase1-self-source data-entries))
      (define b2 (compile-case d2 "pkg" "self-phase1.rkt" phase1-self-source data-entries))
      (assert-no-leak! "phase1-self b1" b1)
      (assert-equal! "phase1-self reproducibility" b1 b2)
      b1)))

(load-and-check phase1-zo "pkg" "self-phase1.rkt" #f
  (lambda (mod-path)
    (assert-equal! "phase1-self runtime value"
                   (dynamic-require mod-path 'expanded-val)
                   "staged-data")))

;; 3. Case B: Phase-0 define-runtime-path compiled with non-empty compile-time data.
(define phase0-staged-source
  #<<RKT
#lang racket/base
(require racket/file racket/runtime-path)
(define-runtime-path p "data.txt")
(define (read-data) (file->string p))
(provide read-data)
RKT
  )

(define phase0-zo
  (with-work-dirs
    (lambda (d1 d2)
      (for ([d (in-list (list d1 d2))])
        (write-work-file d "inputs/data.txt" "unused-at-compile-time"))
      (define data-entries '(("pkg/data.txt" "inputs/data.txt")))
      (define b1 (compile-case d1 "pkg" "phase0-staged.rkt" phase0-staged-source data-entries))
      (define b2 (compile-case d2 "pkg" "phase0-staged.rkt" phase0-staged-source data-entries))
      (assert-no-leak! "phase0-staged b1" b1)
      (assert-equal! "phase0-staged reproducibility" b1 b2)
      b1)))

(load-and-check phase0-zo "pkg" "phase0-staged.rkt" '(("pkg/data.txt" . "runtime-data"))
  (lambda (mod-path)
    (define read-data (dynamic-require mod-path 'read-data))
    (assert-equal! "phase0-staged runtime read" (read-data) "runtime-data")))

;; 4. Case C: Root-package module (compiled/<mod>_rkt.zo) with both phase-1 and phase-0 define-runtime-path.
(define root-mod-source
  #<<RKT
#lang racket/base
(require
  (for-syntax racket/base racket/file racket/runtime-path)
  racket/file
  racket/runtime-path)
(begin-for-syntax
  (define-runtime-path p1 "data.txt"))
(define-runtime-path p0 "data.txt")
(define-syntax (get-staged stx)
  (datum->syntax stx (file->string p1)))
(define staged-val (get-staged))
(define (read-runtime) (file->string p0))
(provide staged-val read-runtime)
RKT
  )

(define root-zo
  (with-work-dirs
    (lambda (d1 d2)
      (for ([d (in-list (list d1 d2))])
        (write-work-file d "inputs/data.txt" "root-staged"))
      (define data-entries '(("data.txt" "inputs/data.txt")))
      (define b1 (compile-case d1 #f "root-mod.rkt" root-mod-source data-entries))
      (define b2 (compile-case d2 #f "root-mod.rkt" root-mod-source data-entries))
      (assert-no-leak! "root-mod b1" b1)
      (assert-equal! "root-mod reproducibility" b1 b2)
      b1)))

(load-and-check root-zo #f "root-mod.rkt" '(("data.txt" . "root-runtime"))
  (lambda (mod-path)
    (assert-equal! "root-mod staged value"
                   (dynamic-require mod-path 'staged-val)
                   "root-staged")
    (define read-runtime (dynamic-require mod-path 'read-runtime))
    (assert-equal! "root-mod runtime read" (read-runtime) "root-runtime")))

;; 5. Case D: Source file itself also present in --data_files.
(with-work-dirs
  (lambda (d1 d2)
    (for ([d (in-list (list d1 d2))])
      (write-work-file d "inputs/data.txt" "staged-data"))
    (define data-entries
      '(("pkg/data.txt" "inputs/data.txt")
        ("pkg/self-phase1.rkt" "pkg/self-phase1.rkt")))
    (define b1 (compile-case d1 "pkg" "self-phase1.rkt" phase1-self-source data-entries))
    (define b2 (compile-case d2 "pkg" "self-phase1.rkt" phase1-self-source data-entries))
    (assert-no-leak! "staged-self-source b1" b1)
    (assert-equal! "staged-self-source reproducibility" b1 b2)
    (assert-equal! "staged-self-source matches Case A" b1 phase1-zo)))
