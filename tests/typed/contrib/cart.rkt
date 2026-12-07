#lang racket/base

;; A shopping cart.

(require racket/list
         racket/match
         (for-syntax racket/base))

(provide total
         (struct-out item))

(struct item (name price count)
  #:transparent)

(define limit 1000)

(define (total items)
  (for/sum ([i (in-list items)])
    (* (item-price i)
       (item-count i))))

(define-syntax-rule (with-cart (name items) body ...)
  (let ([name items])
    body ...))

(define (describe items #:verbose? [verbose? #f])
  (let loop ([items items]
             [n 0])
    (match items
      ['() n]
      [(cons first rest)
       (cond
         [(> (item-price first) limit)
          (printf "dear: ~a\n" (item-name first))]
         [verbose?
          (printf "~a\n" (item-name first))]
         [else
          (void)])
       (loop rest (add1 n))])))

(define (report items)
  (with-handlers ([exn:fail? (lambda (e)
                               (displayln (exn-message e)))])
    (define-values (good bad)
      (partition item? items))
    (unless (null? bad)
      (error 'report
             "not an item: ~v"
             (first bad)))
    (parameterize ([current-output-port (current-error-port)])
      (displayln (total good)))
    (hash 'good good
          'bad bad)))

(module+ test
  (define tea (item "tea" 3 4))
  (report (list tea)))
