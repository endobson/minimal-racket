#lang racket/base

(require
  (for-syntax
    racket/base
    racket/file
    racket/runtime-path))

(provide read-for-syntax-data)

(begin-for-syntax
  (define-runtime-path file1 "test-data1"))

(define-syntax (read-for-syntax-data stx)
  (datum->syntax stx (file->string file1)))
