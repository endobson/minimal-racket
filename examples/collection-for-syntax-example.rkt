#lang racket/base

(require
  (for-syntax
    racket/base
    foo-data-collection/foo-data))

(define-syntax (get-coll-data stx)
  (datum->syntax stx (read-foo-data)))

(define data (get-coll-data))
(unless (equal? data "collection data\n")
  (error 'collection-for-syntax-example "Expected \"collection data\\n\", got ~s" data))
