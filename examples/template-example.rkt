#lang racket/base

(require
  "template-macro-lib.rkt")

(define data (emit-runtime-read))
(unless (equal? data "test one\n")
  (error 'template-example "Expected \"test one\\n\", got ~s" data))
