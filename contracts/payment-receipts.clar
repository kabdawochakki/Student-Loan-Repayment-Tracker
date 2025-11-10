(define-data-var receipt-counter uint u0)

(define-map receipts
  { id: uint }
  {
    payer: principal,
    payee: principal,
    loan-id: uint,
    amount: uint,
    memo: (optional (string-utf8 80)),
    created-at: uint,
  }
)

(define-public (issue-receipt
    (payee principal)
    (loan-id uint)
    (amount uint)
    (memo (optional (string-utf8 80)))
  )
  (begin
    (asserts! (> amount u0) (err u100))
    (let (
        (next-id (+ (var-get receipt-counter) u1))
        (ts stacks-block-height)
      )
      (map-set receipts { id: next-id } {
        payer: tx-sender,
        payee: payee,
        loan-id: loan-id,
        amount: amount,
        memo: memo,
        created-at: ts,
      })
      (var-set receipt-counter next-id)
      (ok next-id)
    )
  )
)

(define-read-only (get-receipt (id uint))
  (map-get? receipts { id: id })
)

(define-read-only (receipt-count)
  (var-get receipt-counter)
)
