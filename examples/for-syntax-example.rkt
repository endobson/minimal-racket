#lang racket/base

(require
  "for-syntax-macro-lib.rkt")

(define data (read-compile-time-data))
(unless (equal? data "test one\n")
  (error 'for-syntax-example "Expected \"test one\\n\", got ~s" data))
