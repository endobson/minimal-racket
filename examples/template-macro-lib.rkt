#lang racket/base

(require
  (for-syntax
    racket/base
    "template-helper.rkt"))

(provide emit-runtime-read)

(define-syntax (emit-runtime-read stx)
  (make-runtime-read-stx))
