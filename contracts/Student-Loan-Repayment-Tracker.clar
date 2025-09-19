(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_LOAN_NOT_FOUND (err u101))
(define-constant ERR_INVALID_AMOUNT (err u102))
(define-constant ERR_LOAN_ALREADY_EXISTS (err u103))
(define-constant ERR_PAYMENT_NOT_FOUND (err u104))
(define-constant ERR_LOAN_FULLY_PAID (err u105))
(define-constant ERR_INSUFFICIENT_BALANCE (err u106))
(define-constant ERR_INVALID_INTEREST_RATE (err u107))

(define-data-var next-loan-id uint u1)
(define-data-var next-payment-id uint u1)

(define-map loans
    uint
    {
        borrower: principal,
        original-amount: uint,
        remaining-balance: uint,
        interest-rate: uint,
        monthly-payment: uint,
        start-block: uint,
        term-months: uint,
        status: (string-ascii 20),
        created-at: uint,
    }
)

(define-map payments
    uint
    {
        loan-id: uint,
        borrower: principal,
        amount: uint,
        payment-date: uint,
        interest-portion: uint,
        principal-portion: uint,
        remaining-balance: uint,
    }
)

(define-map user-loans
    principal
    (list 50 uint)
)

(define-map user-payments
    principal
    (list 200 uint)
)

(define-read-only (get-loan (loan-id uint))
    (map-get? loans loan-id)
)

(define-read-only (get-payment (payment-id uint))
    (map-get? payments payment-id)
)

(define-read-only (get-user-loans (user principal))
    (default-to (list) (map-get? user-loans user))
)

(define-read-only (get-user-payments (user principal))
    (default-to (list) (map-get? user-payments user))
)

(define-read-only (calculate-monthly-payment
        (principal-amount uint)
        (annual-rate uint)
        (term-months uint)
    )
    (let (
            (monthly-rate (/ annual-rate u1200))
            (rate-plus-one (+ monthly-rate u10000))
            (power-term (pow rate-plus-one term-months))
            (numerator (* principal-amount (* monthly-rate power-term)))
            (denominator (- power-term u10000))
        )
        (if (is-eq monthly-rate u0)
            (/ principal-amount term-months)
            (/ numerator denominator)
        )
    )
)

(define-read-only (calculate-interest-payment
        (balance uint)
        (annual-rate uint)
    )
    (/ (* balance annual-rate) u1200)
)

(define-read-only (get-loan-summary (loan-id uint))
    (match (map-get? loans loan-id)
        loan-data (let (
                (months-elapsed (/ (- stacks-block-height (get start-block loan-data)) u144))
                (expected-payments months-elapsed)
                (total-paid (- (get original-amount loan-data)
                    (get remaining-balance loan-data)
                ))
                (progress-percentage (if (> (get original-amount loan-data) u0)
                    (/ (* total-paid u100) (get original-amount loan-data))
                    u0
                ))
            )
            (some {
                loan-id: loan-id,
                borrower: (get borrower loan-data),
                original-amount: (get original-amount loan-data),
                remaining-balance: (get remaining-balance loan-data),
                total-paid: total-paid,
                progress-percentage: progress-percentage,
                months-elapsed: months-elapsed,
                expected-payments: expected-payments,
                status: (get status loan-data),
            })
        )
        none
    )
)

(define-read-only (get-payment-history (loan-id uint))
    (match (map-get? loans loan-id)
        loan-data (filter get-loan-payments (get-user-payments (get borrower loan-data)))
        (list)
    )
)

(define-private (get-loan-payments (payment-id uint))
    (match (map-get? payments payment-id)
        payment-data (is-eq (get loan-id payment-data) (var-get next-loan-id))
        false
    )
)

(define-read-only (get-total-debt (user principal))
    (fold + (map get-loan-balance (get-user-loans user)) u0)
)

(define-private (get-loan-balance (loan-id uint))
    (match (map-get? loans loan-id)
        loan-data (get remaining-balance loan-data)
        u0
    )
)

(define-read-only (get-next-payment-due (loan-id uint))
    (match (map-get? loans loan-id)
        loan-data (let (
                (current-block stacks-block-height)
                (start-block (get start-block loan-data))
                (blocks-per-month u144)
                (months-elapsed (/ (- current-block start-block) blocks-per-month))
                (next-payment-block (+ start-block (* (+ months-elapsed u1) blocks-per-month)))
            )
            (some {
                due-block: next-payment-block,
                amount-due: (get monthly-payment loan-data),
                blocks-until-due: (if (> next-payment-block current-block)
                    (- next-payment-block current-block)
                    u0
                ),
            })
        )
        none
    )
)

(define-public (create-loan
        (amount uint)
        (interest-rate uint)
        (term-months uint)
    )
    (let (
            (loan-id (var-get next-loan-id))
            (monthly-payment (calculate-monthly-payment amount interest-rate term-months))
            (current-loans (get-user-loans tx-sender))
        )
        (asserts! (> amount u0) ERR_INVALID_AMOUNT)
        (asserts! (<= interest-rate u5000) ERR_INVALID_INTEREST_RATE)
        (asserts! (and (> term-months u0) (<= term-months u360))
            ERR_INVALID_AMOUNT
        )

        (map-set loans loan-id {
            borrower: tx-sender,
            original-amount: amount,
            remaining-balance: amount,
            interest-rate: interest-rate,
            monthly-payment: monthly-payment,
            start-block: stacks-block-height,
            term-months: term-months,
            status: "active",
            created-at: stacks-block-height,
        })

        (map-set user-loans tx-sender
            (unwrap! (as-max-len? (append current-loans loan-id) u50)
                ERR_INVALID_AMOUNT
            ))

        (var-set next-loan-id (+ loan-id u1))
        (ok loan-id)
    )
)

(define-public (make-payment
        (loan-id uint)
        (payment-amount uint)
    )
    (let (
            (loan-data (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND))
            (payment-id (var-get next-payment-id))
            (interest-payment (calculate-interest-payment (get remaining-balance loan-data)
                (get interest-rate loan-data)
            ))
            (principal-payment (if (> payment-amount interest-payment)
                (- payment-amount interest-payment)
                u0
            ))
            (new-balance (if (>= principal-payment (get remaining-balance loan-data))
                u0
                (- (get remaining-balance loan-data) principal-payment)
            ))
            (actual-principal (- (get remaining-balance loan-data) new-balance))
            (actual-interest (if (< interest-payment payment-amount)
                interest-payment
                payment-amount
            ))
            (total-payment (+ actual-principal actual-interest))
            (current-payments (get-user-payments tx-sender))
        )
        (asserts! (is-eq (get borrower loan-data) tx-sender) ERR_UNAUTHORIZED)
        (asserts! (> payment-amount u0) ERR_INVALID_AMOUNT)
        (asserts! (not (is-eq (get status loan-data) "paid")) ERR_LOAN_FULLY_PAID)

        (map-set payments payment-id {
            loan-id: loan-id,
            borrower: tx-sender,
            amount: total-payment,
            payment-date: stacks-block-height,
            interest-portion: actual-interest,
            principal-portion: actual-principal,
            remaining-balance: new-balance,
        })

        (map-set loans loan-id
            (merge loan-data {
                remaining-balance: new-balance,
                status: (if (is-eq new-balance u0)
                    "paid"
                    "active"
                ),
            })
        )

        (map-set user-payments tx-sender
            (unwrap! (as-max-len? (append current-payments payment-id) u200)
                ERR_INVALID_AMOUNT
            ))

        (var-set next-payment-id (+ payment-id u1))
        (ok {
            payment-id: payment-id,
            amount-paid: total-payment,
            interest-portion: actual-interest,
            principal-portion: actual-principal,
            new-balance: new-balance,
        })
    )
)

(define-public (update-loan-status
        (loan-id uint)
        (new-status (string-ascii 20))
    )
    (let ((loan-data (unwrap! (map-get? loans loan-id) ERR_LOAN_NOT_FOUND)))
        (asserts!
            (or (is-eq tx-sender CONTRACT_OWNER) (is-eq tx-sender (get borrower loan-data)))
            ERR_UNAUTHORIZED
        )

        (map-set loans loan-id (merge loan-data { status: new-status }))
        (ok true)
    )
)

(define-public (calculate-payoff-amount (loan-id uint))
    (match (map-get? loans loan-id)
        loan-data (let (
                (remaining-balance (get remaining-balance loan-data))
                (accrued-interest (calculate-interest-payment remaining-balance
                    (get interest-rate loan-data)
                ))
            )
            (ok (+ remaining-balance accrued-interest))
        )
        ERR_LOAN_NOT_FOUND
    )
)

(define-read-only (get-contract-stats)
    {
        total-loans: (- (var-get next-loan-id) u1),
        total-payments: (- (var-get next-payment-id) u1),
        contract-owner: CONTRACT_OWNER,
    }
)

(define-read-only (get-loan-analytics (loan-id uint))
    (match (map-get? loans loan-id)
        loan-data (let (
                (total-paid (- (get original-amount loan-data)
                    (get remaining-balance loan-data)
                ))
                (payment-count (len (get-payment-history loan-id)))
                (average-payment (if (> payment-count u0)
                    (/ total-paid payment-count)
                    u0
                ))
            )
            (some {
                total-interest-paid: total-paid,
                payment-count: payment-count,
                average-payment: average-payment,
                completion-percentage: (if (> (get original-amount loan-data) u0)
                    (/ (* total-paid u100) (get original-amount loan-data))
                    u0
                ),
            })
        )
        none
    )
)
