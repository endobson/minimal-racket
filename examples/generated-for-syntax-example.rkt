#lang racket/base

(require
  (for-syntax
    racket/base
    "generated-data-lib.rkt"))

(define-syntax (get-gen-data stx)
  (datum->syntax stx (read-generated-data)))

(define data (get-gen-data))
(unless (equal? data "generated data\n")
  (error 'generated-for-syntax-example "Expected \"generated data\\n\", got ~s" data))
