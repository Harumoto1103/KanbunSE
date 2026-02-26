#lang racket

(provide class instance method function
         make-class make-instance make-method make-function
         get-instance-attr set-instance-attr! get-instance-method
         class? instance? method? function?
         class-name class-attributes class-methods class-parent
         instance-class-ref instance-attr-values)

(struct function (params body env))

(struct class (name attributes methods parent))

(struct instance (class-ref attr-values))

(struct method (params body class-ref))

(define (make-function params body env)
  (lambda args
    (unless (= (length params) (length args))
      (if (= (length params) 1)
          (set! args (list args))
          (error (~a "參數之數不合乎法度。需" params "而得" args))))
    (define new-env (make-env env))
    (for ([p params] [a args])
      (hash-set! (env-bindings new-env) p a))
    (eval body new-env)))

(define (make-method params body class-ref env)
  (lambda (instance-obj . args)
    (unless (= (length params) (length args))
      (error (~a "方法參數不合。需" (length params) "而得" (length args))))
    (define new-env (make-env env))  ; 使用傳入的環境作為父環境
    (hash-set! (env-bindings new-env) "此" instance-obj)
    (for ([p params] [a args])
      (hash-set! (env-bindings new-env) p a))
    (eval body new-env)))


(define (make-class name attributes methods parent)
  (class name attributes methods parent))

(define (make-instance class-ref)
  (define attr-hash (make-hash))
  
  (define (collect-attributes class-obj)
    (cond
      [(not class-obj) '()]
      [else
       (append (class-attributes class-obj)
               (if (class-parent class-obj)
                   (collect-attributes (class-parent class-obj))
                   '()))]))
  
  (define all-attributes (collect-attributes class-ref))
  
  (for ([attr all-attributes])
    (hash-set! attr-hash attr #f))
  
  (instance class-ref attr-hash))

(define (get-instance-attr inst attr-name)
  (define (find-attr-in-class class-obj attr-name)
    (cond
      [(not class-obj) #f]
      [(member attr-name (class-attributes class-obj)) #t]
      [(class-parent class-obj)
       (find-attr-in-class (class-parent class-obj) attr-name)]
      [else #f]))
  
  (define class-obj (instance-class-ref inst))
  (define attr-exists? (find-attr-in-class class-obj attr-name))
  
  (unless attr-exists?
    (error (~a "屬性 " attr-name " 不存在於此實體及其父類")))
  
  (hash-ref (instance-attr-values inst) attr-name 
            (lambda () #f))) 

(define (set-instance-attr! inst attr-name value)
  (define (find-attr-in-class class-obj attr-name)
    (cond
      [(not class-obj) #f]
      [(member attr-name (class-attributes class-obj)) #t]
      [(class-parent class-obj)
       (find-attr-in-class (class-parent class-obj) attr-name)]
      [else #f]))
  
  (define class-obj (instance-class-ref inst))
  (define attr-exists? (find-attr-in-class class-obj attr-name))
  
  (unless attr-exists?
    (error (~a "屬性 " attr-name " 不存在於此實體及其父類")))
  
  (hash-set! (instance-attr-values inst) attr-name value))

(define (get-instance-method inst method-name)
  (define (find-method-in-class class-obj method-name)
    (cond
      [(not class-obj) #f]  
      [else
       (define methods (class-methods class-obj))
       (define method-proc (hash-ref methods method-name #f))
       (cond
         [method-proc method-proc]  
         [(class-parent class-obj)  
          (find-method-in-class (class-parent class-obj) method-name)]
         [else #f])]))  
  
  (define class-obj (instance-class-ref inst))
  (define method-proc (find-method-in-class class-obj method-name))
  
  (unless method-proc
    (error (~a "方法 " method-name " 不存在於此類及其父類")))
  
  (lambda args
    (apply method-proc inst args)))


(define make-env #f)
(define env-bindings #f)  
(define eval #f)

(provide set-oo-dependencies!)
(define (set-oo-dependencies! make-env-proc env-bindings-proc eval-proc)
  (set! make-env make-env-proc)
  (set! env-bindings env-bindings-proc)
  (set! eval eval-proc))