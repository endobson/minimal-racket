#lang racket/base

(require
  racket/port
  racket/runtime-path)

(provide read-generated-data)

(define-runtime-path gen-file "generated-data.txt")

(define (read-generated-data)
  (call-with-input-file gen-file port->string))
