#lang racket/base

(require
  (for-template
    racket/base
    "runtime-data-lib.rkt"))

(provide make-runtime-read-stx)

(define (make-runtime-read-stx)
  #'(read-runtime-data))
