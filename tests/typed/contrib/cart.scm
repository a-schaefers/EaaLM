;;; A shopping cart, for Guile.

(define-module (shop cart)
  #:use-module (srfi srfi-1)
  #:use-module (srfi srfi-9)
  #:use-module (ice-9 match)
  #:export (make-item total describe with-cart))

(define-record-type <item>
  (make-item name price count)
  item?
  (name item-name)
  (price item-price set-item-price!)
  (count item-count))

(define limit 1000)

(define (total items)
  "Return what ITEMS cost."
  (fold (lambda (item sum)
          (+ sum
             (* (item-price item)
                (item-count item))))
        0
        items))

(define-syntax with-cart
  (syntax-rules ()
    ((_ (name items) body ...)
     (let ((name items))
       body ...))))

(define* (describe items #:key (verbose? #f))
  (let loop ((items items)
             (n 0))
    (match items
      (() n)
      ((first . rest)
       (cond
        ((> (item-price first) limit)
         (format #t "dear: ~a~%" (item-name first)))
        (verbose?
         (format #t "~a~%" (item-name first)))
        (else
         #f))
       (loop rest (+ n 1))))))

(define (report items)
  (catch 'wrong-type-arg
    (lambda ()
      (when (null? items)
        (display "Nothing here\n"))
      (call-with-values
          (lambda () (partition item? items))
        (lambda (good bad)
          (do ((i 0 (+ i 1)))
              ((= i 3))
            (display i))
          (total good))))
    (lambda (key . args)
      (case (length args)
        ((0 1) 'few)
        (else 'many)))))
