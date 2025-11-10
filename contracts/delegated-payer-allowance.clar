(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_FOUND (err u101))
(define-constant ERR_INVALID (err u102))
(define-constant ERR_EXPIRED (err u103))
(define-constant ERR_DISABLED (err u104))
(define-constant ERR_INSUFFICIENT_ALLOWANCE (err u105))

(define-map allowances
  {
    borrower: principal,
    payer: principal,
    loan-id: uint,
  }
  {
    amount: uint,
    spent: uint,
    expiry: uint,
    enabled: bool,
  }
)

(define-read-only (get-allowance
    (borrower principal)
    (payer principal)
    (loan-id uint)
  )
  (map-get? allowances {
    borrower: borrower,
    payer: payer,
    loan-id: loan-id,
  })
)

(define-read-only (get-remaining
    (borrower principal)
    (payer principal)
    (loan-id uint)
  )
  (match (map-get? allowances {
    borrower: borrower,
    payer: payer,
    loan-id: loan-id,
  })
    entry (some (let ((remaining (if (> (get amount entry) (get spent entry))
        (- (get amount entry) (get spent entry))
        u0
      )))
      remaining
    ))
    none
  )
)

(define-read-only (has-allowance-for
    (borrower principal)
    (payer principal)
    (loan-id uint)
    (amount uint)
  )
  (match (map-get? allowances {
    borrower: borrower,
    payer: payer,
    loan-id: loan-id,
  })
    entry (let (
        (enabled (get enabled entry))
        (expiry (get expiry entry))
        (remaining (if (> (get amount entry) (get spent entry))
          (- (get amount entry) (get spent entry))
          u0
        ))
      )
      (and
        enabled
        (>= expiry stacks-block-height)
        (>= remaining amount)
      )
    )
    false
  )
)

(define-public (set-allowance
    (payer principal)
    (loan-id uint)
    (amount uint)
    (expiry uint)
  )
  (let ((borrower tx-sender))
    (begin
      (asserts! (> amount u0) ERR_INVALID)
      (asserts! (> expiry stacks-block-height) ERR_INVALID)
      (map-set allowances {
        borrower: borrower,
        payer: payer,
        loan-id: loan-id,
      } {
        amount: amount,
        spent: u0,
        expiry: expiry,
        enabled: true,
      })
      (ok true)
    )
  )
)

(define-public (revoke-allowance
    (payer principal)
    (loan-id uint)
  )
  (let ((key {
      borrower: tx-sender,
      payer: payer,
      loan-id: loan-id,
    }))
    (match (map-get? allowances key)
      entry (begin
        (map-set allowances key {
          amount: (get amount entry),
          spent: (get spent entry),
          expiry: (get expiry entry),
          enabled: false,
        })
        (ok true)
      )
      ERR_NOT_FOUND
    )
  )
)

(define-public (spend-allowance
    (borrower principal)
    (loan-id uint)
    (amount uint)
  )
  (let ((payer tx-sender))
    (begin
      (asserts! (> amount u0) ERR_INVALID)
      (match (map-get? allowances {
        borrower: borrower,
        payer: payer,
        loan-id: loan-id,
      })
        entry (let (
            (enabled (get enabled entry))
            (expiry (get expiry entry))
            (spent (get spent entry))
            (limit (get amount entry))
            (remaining (if (> (get amount entry) (get spent entry))
              (- (get amount entry) (get spent entry))
              u0
            ))
          )
          (begin
            (asserts! enabled ERR_DISABLED)
            (asserts! (>= expiry stacks-block-height) ERR_EXPIRED)
            (asserts! (>= remaining amount) ERR_INSUFFICIENT_ALLOWANCE)
            (map-set allowances {
              borrower: borrower,
              payer: payer,
              loan-id: loan-id,
            } {
              amount: limit,
              spent: (+ spent amount),
              expiry: expiry,
              enabled: true,
            })
            (ok {
              remaining: (- remaining amount),
              spent: (+ spent amount),
            })
          )
        )
        ERR_NOT_FOUND
      )
    )
  )
)
