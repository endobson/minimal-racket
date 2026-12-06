#lang racket/base

(require
  "for-syntax-data-lib.rkt")

(define data (read-for-syntax-data))
(unless (equal? data "test one\n")
  (error 'for-syntax-data-example "Expected \"test one\\n\", got ~s" data))
