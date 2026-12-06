#lang racket/base

(require
  racket/port
  racket/runtime-path)

(provide read-foo-data)

(define-runtime-path data-file "foo-data.txt")

(define (read-foo-data)
  (call-with-input-file data-file port->string))
