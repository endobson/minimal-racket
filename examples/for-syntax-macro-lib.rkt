#lang racket/base

(require
  (for-syntax
    racket/base
    "runtime-data-lib.rkt"))

(provide read-compile-time-data)

(define-syntax (read-compile-time-data stx)
  (datum->syntax stx (read-runtime-data)))
