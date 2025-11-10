(define-map next-index
  { loan-id: uint }
  { next: uint }
)
(define-map payment-by-index
  {
    loan-id: uint,
    index: uint,
  }
  {
    amount: uint,
    payer: principal,
    height: uint,
  }
)

(define-read-only (get-next-index (loan-id uint))
  (let ((entry (default-to { next: u0 } (map-get? next-index { loan-id: loan-id }))))
    (get next entry)
  )
)

(define-read-only (get-count (loan-id uint))
  (get-next-index loan-id)
)

(define-read-only (get-by-index
    (loan-id uint)
    (index uint)
  )
  (map-get? payment-by-index {
    loan-id: loan-id,
    index: index,
  })
)

(define-read-only (get-last-index (loan-id uint))
  (let ((n (get-next-index loan-id)))
    (if (is-eq n u0)
      none
      (some (- n u1))
    )
  )
)

(define-read-only (get-last-payment (loan-id uint))
  (match (get-last-index loan-id)
    last-idx (map-get? payment-by-index {
      loan-id: loan-id,
      index: last-idx,
    })
    none
  )
)

(define-public (record-payment
    (loan-id uint)
    (amount uint)
  )
  (let ((idx (get-next-index loan-id)))
    (begin
      (map-set payment-by-index {
        loan-id: loan-id,
        index: idx,
      } {
        amount: amount,
        payer: tx-sender,
        height: stacks-block-height,
      })
      (map-set next-index { loan-id: loan-id } { next: (+ idx u1) })
      (ok idx)
    )
  )
)
