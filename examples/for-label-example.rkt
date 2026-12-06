#lang racket/base

(require
  (for-label
    "runtime-data-lib.rkt"))

(unless (identifier? #'read-runtime-data)
  (error 'for-label-example "Expected identifier"))
