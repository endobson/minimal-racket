#lang racket/base

(require
  (for-syntax
    racket/base)
  (for-meta 2
    racket/base
    "runtime-data-lib.rkt"))

(begin-for-syntax
  (define-syntax (m2 stx)
    (datum->syntax stx (read-runtime-data)))
  (define val (m2)))

(define-syntax (get-val stx)
  (datum->syntax stx val))

(define data (get-val))
(unless (equal? data "test one\n")
  (error 'meta2-example "Expected \"test one\\n\", got ~s" data))
