#lang racket

(require racket/system)
(require "oo-module.rkt")

(define (arity-eq1? f)
  (let ([arity (procedure-arity f)])
    (and (number? arity) (= arity 1))))

; 轉值為字串，依類型處理
(define (stringify val)
  (cond
    [(number? val)
     (call-python (format "python3 \"~a\" --to-chinese ~a" py-script-path val))]
    [(list? val)
     (define elements (map stringify val))
     (format "【~a】" (string-join elements "、"))]
    [(string-literal? val)
     (string-literal-value val)]
    [(boolean? val)
     (if val "陽" "陰")]
    [(instance? val)
     (format "【~a之實體】" (class-name (instance-class-ref val)))]
    [(class? val)
     (format "【~a之類】" (class-name val))]
    [else
     (format "~a" val)]))

; 輔助函數：查找字符在字符串中的位置
(define (string-index-of str char)
  (let loop ([i 0])
    (cond
      [(>= i (string-length str)) #f]
      [(char=? (string-ref str i) (string-ref char 0)) i]
      [else (loop (+ i 1))])))

; 去代碼中註解
(define (remove-comments code)
  (string-join
   (map (lambda (line)
          (let ([semicolon-pos (string-index-of line ";")])
            (if semicolon-pos
                (substring line 0 semicolon-pos)
                line)))
        (string-split code "\n"))
   "\n"))

(define (tokenize code)
  ; 預處理，去註並於括號周添空
  (define preprocessed
    (string-replace
     (string-replace (remove-comments code) "(" " ( ")
     ")" " ) "))
  ; 匹配：括號、中文引號包圍的字串、以及任何非空白非括號的字符序列
  (filter (lambda (token) (not (equal? token "")))
          (regexp-match* #px"\\(|\\)|「[^」]*」|[^\\s()]+" preprocessed)))

(struct env (parent bindings))

(define (make-env [parent #f])
  (env parent (make-hash)))

(define (env-lookup e var)
  (hash-ref (env-bindings e) var
            (lambda ()
              (if (env-parent e)
                  (env-lookup (env-parent e) var)
                  (begin
                    (printf "查找變數 ~a 失敗，當前環境變數：~a\n" var (hash-keys (env-bindings e)))
                    (error (~a var " 者、未聞其名也。")))))))

(struct string-literal (value) #:transparent)

; 取腳本所在目錄
(define script-dir
  (let* ([here (resolved-module-path-name
                (module-path-index-resolve
                 (variable-reference->module-path-index
                  (#%variable-reference))))])
    (if (path? here)
        (let ([dir (path-only here)])
          (if dir (path->string dir) (path->string (current-directory))))
        (path->string (current-directory)))))

; Python 腳本路徑
(define py-script-path (path->string (build-path script-dir "chinese_number.py")))

(define (call-python command)
  (string-trim
   (with-output-to-string
     (lambda ()
       (system command)))))

(define (atom token)
  (cond
    [(string->number token) => identity]
    ; 中文數字轉換
    [(let ([result (call-python (format "python3 \"~a\" --from-chinese ~s" py-script-path token))])
       (define trimmed-result (string-trim result))
       (if (string=? trimmed-result "#f")
           #f
           (string->number trimmed-result)))]
    [(regexp-match? #px"^「.*」$" token)
     (string-literal (substring token 1 (- (string-length token) 1)))]
    ; 其他情況返回原 token
    [else token]))

(define (parse tokens)
  (if (empty? tokens)
      '()
      (let-values ([(expr rest) (parse-one tokens)])
        (cons expr (parse rest)))))

(define (parse-one tokens)
  (cond
    [(empty? tokens)
     (error 'parse "其既終乎、未見始也。")]
    [else
     (define first-token (first tokens))
     (define rest-tokens (rest tokens))
     (case first-token
       [("(")
        (let loop ([remaining rest-tokens]
                   [lst '()])
          (cond
            [(empty? remaining)
             (error 'parse "括未合、終無所見。")]
            [(equal? (first remaining) ")")
             (values (reverse lst) (rest remaining))]
            [else
             (let-values ([(parsed new-remaining) (parse-one remaining)])
               (loop new-remaining (cons parsed lst)))]))]
       [(")")
        (error 'parse "右括盈、左闕如也。")]
       [else
        (values (atom first-token) rest-tokens)])]))

(define (eval expr env)
  (match expr
    [(? string? s) 
     (cond
       [(member s '("書" "加" "減" "乘" "除" "若" "則" "否" "大衍" "為" "施" "於" "夫" "立" "承" "具" "能" "造" "之" "令" "者" "也" "名" "以" "等於" "大於" "小於" "且" "或" "非" "充" "卦" "而" "為列以"))
        (error (~a "「" s "」為語法關鍵字，不可單獨使用。"))]
       [else
        (env-lookup env s)])]
    [(? string-literal? expr) (string-literal-value expr)] ; 字串字面量
    [(? number? n) n] ; 數字
    ['() #f] ; 空表為假
    [(list var "者" value "也") ; 定義變數
     (define val (eval value env))
     (hash-set! (env-bindings env) var val)
     val]
    [(list "名" value "以" var) ; 另式定義變數
     (define val (eval value env))
     (hash-set! (env-bindings env) var val)
     val]
    ; 定義類別 (立 類名 承 父類 具 (屬性列) 能 (方法列))
    [(list "立" class-name "承" parent-name "具" attributes "能" methods)
     (define parent-class (if (equal? parent-name "無") #f (env-lookup env parent-name)))
     (define method-hash (make-hash))
     ; 處理方法定義 - 傳遞當前環境
     (for ([method-def methods])
       (match method-def
         [(list method-name params body)
          (hash-set! method-hash method-name (make-method params body #f env))]  ; 傳遞環境
         [_ (error "方法定義不明")]))
     (define new-class (make-class class-name attributes method-hash parent-class))
     (hash-set! (env-bindings env) class-name new-class)
     new-class]
    ; 簡化類別定義 (立 類名 具 (屬性列) 能 (方法列))
    [(list "立" class-name "具" attributes "能" methods)
     (define method-hash (make-hash))
     ; 處理方法定義 - 傳遞當前環境
     (for ([method-def methods])
       (match method-def
         [(list method-name params body)
          (hash-set! method-hash method-name (make-method params body #f env))]  ; 傳遞環境
         [_ (error "方法定義不明")]))
     (define new-class (make-class class-name attributes method-hash #f))
     (hash-set! (env-bindings env) class-name new-class)
     new-class]
    ; 造實體 (造 類名 之實體)
    [(list "造" class-name "之實體")
     (define class-obj (env-lookup env class-name))
     (unless (class? class-obj) (error (~a class-name " 非類也")))
     (make-instance class-obj)]
    ; 設置屬性 (令 實體 之 屬性名 為 值)
    [(list "令" instance-expr "之" attr-name "為" value-expr)
     (define inst (eval instance-expr env))
     (define val (eval value-expr env))
     (unless (instance? inst) (error "非實體不可設屬性"))
     (set-instance-attr! inst attr-name val)
     val]
    ; 獲取屬性 (實體 之 屬性名)
    [(list instance-expr "之" attr-name)
     (define inst (eval instance-expr env))
     (cond
       [(instance? inst)
        (get-instance-attr inst attr-name)]
       [(list? inst)
        (cond
          [(equal? attr-name "長") (length inst)]
          [(number? attr-name)
           (define idx (exact-floor attr-name))
           (unless (and (integer? idx) (>= idx 1) (<= idx (length inst)))
             (error "索驥圖外、其轍亂矣。"))
           (list-ref inst (exact-floor (- idx 1)))]
          [else
           (define idx (exact-floor (eval attr-name env)))
           (unless (and (integer? idx) (>= idx 1) (<= idx (length inst)))
             (error "索驥圖外、其轍亂矣。"))
           (list-ref inst (exact-floor (- idx 1)))])]
       [else (error "此物無屬性可取")])]
    ; 調用方法 (施 (實體 之 方法名) 於 參數列)
    [(list "施" (list instance-expr "之" method-name) "於" args)
     (define inst (eval instance-expr env))
     (unless (instance? inst) (error "非實體不可調方法"))
     (define method-proc (get-instance-method inst method-name))
     (define args-val (if (list? args)
                          (map (lambda (x) (eval x env)) args)
                          (list (eval args env))))
     (apply method-proc args-val)]
    [(list "加" op1 "以" op2) (+ (eval op1 env) (eval op2 env))] ; 加
    [(list "減" op1 "以" op2) (- (eval op1 env) (eval op2 env))] ; 減
    [(list "乘" op1 "以" op2) (* (eval op1 env) (eval op2 env))] ; 乘
    [(list "除" op1 "以" op2) (/ (eval op1 env) (eval op2 env))] ; 除
    [(list "除" op1 "以" op2 "所餘") (remainder (eval op1 env) (eval op2 env))] ; 餘
    [(list "整除" op1 "以" op2) (quotient (eval op1 env) (eval op2 env))] ; 整除
    [(list op1 "等於" op2) (equal? (eval op1 env) (eval op2 env))] ; 等
    [(list op1 "大於" op2) (> (eval op1 env) (eval op2 env))] ; 大於
    [(list op1 "小於" op2) (< (eval op1 env) (eval op2 env))] ; 小於
    [(list op1 "且" op2) (and (eval op1 env) (eval op2 env))] ; 與
    [(list op1 "或" op2) (or (eval op1 env) (eval op2 env))] ; 或
    [(list "非" op) (not (eval op env))] ; 非
    [(list "若" cond "則" then "若非" else) ; 若則否
     (if (eval cond env) (eval then env) (eval else env))]
    [(list "若" cond "則" then) ; 若則
     (if (eval cond env) (eval then env) #f)]
    [(list "書" expr) ; 書之 (換行)
     (define val (eval expr env))
     (define str-val (stringify val))
     (displayln str-val)
     (flush-output)
     val]
    [(list "書" expr "未善") ; 書之 (不換行)
     (define val (eval expr env))
     (define str-val (stringify val))
     (display str-val)
     (flush-output)
     val]
    [(list "為" proc times "遍") ; 重複
     (define n (eval times env))
     (for ([_ (in-range n)])
       (eval proc env))]
    [(list "大衍" var "自" start "至" end "為" body) ; 循環
     (define s (eval start env))
     (define e (eval end env))
     (for ([i (in-range s (+ e 1))])
       (hash-set! (env-bindings env) var i)
       (eval body env))]
    [(list "夫" params body) (make-function params body env)] ; 定義函式
    [(list "施" func "於" args) ; 施函式
     (let ([func-val (eval func env)]
           [args-val (if (list? args)
                         (map (lambda (x) (eval x env)) args)
                         (eval args env))])
       (apply func-val
              (if (arity-eq1? func-val)
                  (list args-val)
                  (if (list? args-val) args-val (list args-val)))))]
    [(list "卦" test "而" branches) ; 模式匹配
     (define val (eval test env))
     (for/or ([branch branches])
       (match branch
         [(list label "則" expr)
          (if (equal? val label) (eval expr env) #f)]
         [_ (error "卦象不明，吉凶未兆。")]))]
    [(list "為列以" items) ; 創列表
     (map (lambda (item) (eval item env)) items)]
    [(list "充" container "以" value) ; 添元素
     (define cont (eval container env))
     (define val (eval value env))
     (unless (list? cont) (error (~a container " 者非列也！")))
     (define new-cont (append cont (list val)))
     (hash-set! (env-bindings env) container new-cont)
     val]
    [(list container "之" index "者") ; 取元素
     (define cont (eval container env))
     (define idx (exact-floor (eval index env)))
     (unless (list? cont) (error (~a container " 者非列也！")))
     (unless (and (integer? idx) (>= idx 1) (<= idx (length cont)))
       (error "索驥圖外、其轍亂矣。"))
     (list-ref cont (exact-floor (- idx 1)))]
    [(list exprs ...) ; 多表達式
     (define results (map (lambda (e) (eval e env)) exprs))
     (last results)]
    [_ (error "此何哉。")])) ; 未知

; 設置 OO 模塊的依賴
(set-oo-dependencies! make-env env-bindings eval)

(define (make-base-env)
  (define e (make-env))
  (hash-set! (env-bindings e) "陰" #f)
  (hash-set! (env-bindings e) "陽" #t)
  (printf "基礎環境已創建，包含：~a\n" (hash-keys (env-bindings e)))
  e)

(define (run code)
  (define tokens (tokenize code))
  (define ast (parse tokens))
  (define env (make-base-env))
  (begin
    (for ([exp ast])
      (eval exp env))
    (void)))

(define (run-file filename)
  (define code (file->string filename))
  (displayln (format "已閱：「~a」 現試行是術！" filename))
  (run code))

; 測試
; (run-file "oo.kse")

(define (main)
  (define args (vector->list (current-command-line-arguments)))
  (cond
    [(empty? args)
     (displayln "請提供輸入文件名，例如：racket main.rkt oo.kse")
     (exit 1)]
    [else
     (run-file (first args))]))

(main)