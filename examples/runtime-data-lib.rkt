#lang racket/base

(require
  racket/port
  racket/runtime-path)

(provide read-runtime-data)

(define-runtime-path file1 "test-data1")

(define (read-runtime-data)
  (call-with-input-file file1 port->string))
