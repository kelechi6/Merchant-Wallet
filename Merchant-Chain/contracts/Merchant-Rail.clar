;; Merchant-Rail.clar
;; A decentralized payment processing system that enables merchants to create on-chain wallets
;; and generate QR-encoded payment requests for seamless cryptocurrency transactions on Stacks blockchain

(define-map registered-merchants
  { merchant-identifier: uint }
  {
    merchant-id: uint,
    business-name: (string-utf8 100),
    payment-wallet: principal,
    is-active-merchant: bool,
    registration-block: uint
  }
)

(define-data-var next-merchant-identifier uint u0)

(define-map transaction-records
  { transaction-identifier: uint }
  {
    transaction-id: uint,
    associated-merchant: uint,
    payment-amount: uint,
    currency-type: (string-ascii 10),
    transaction-status: (string-ascii 20),
    block-timestamp: uint,
    merchant-wallet: principal
  }
)

(define-data-var next-transaction-identifier uint u0)

(define-constant ERR-UNAUTHORIZED-ACCESS u100)
(define-constant ERR-MERCHANT-DOES-NOT-EXIST u101)
(define-constant ERR-INVALID-QR-PARAMETERS u102)
(define-constant ERR-TRANSACTION-EXECUTION-FAILED u103)
(define-constant ERR-INVALID-BUSINESS-NAME u104)
(define-constant ERR-INVALID-PAYMENT-AMOUNT u105)
(define-constant ERR-INVALID-CURRENCY-TYPE u106)

(define-public (register-merchant (business-name (string-utf8 100)))
  (let
    (
      (validated-name business-name)
      (current-merchant-count (var-get next-merchant-identifier))
      (merchant-identifier (+ current-merchant-count u1))
      (caller-address tx-sender)
      (current-block-height stacks-block-height)
    )
    (asserts! (> (len business-name) u0) (err ERR-INVALID-BUSINESS-NAME))
    (var-set next-merchant-identifier merchant-identifier)
    (map-set registered-merchants
      { merchant-identifier: merchant-identifier }
      {
        merchant-id: merchant-identifier,
        business-name: validated-name,
        payment-wallet: caller-address,
        is-active-merchant: true,
        registration-block: current-block-height
      }
    )
    (ok { merchant-identifier: merchant-identifier, wallet-address: caller-address })
  )
)

(define-public (encode-payment-qr (merchant-identifier uint) (payment-amount uint) (currency-type (string-ascii 10)))
  (let
    (
      (merchant-data (unwrap! (map-get? registered-merchants { merchant-identifier: merchant-identifier }) (err ERR-MERCHANT-DOES-NOT-EXIST)))
      (verified-merchant-id (get merchant-id merchant-data))
      (verified-merchant-wallet (get payment-wallet merchant-data))
      (verified-merchant-active (get is-active-merchant merchant-data))
      (validated-amount payment-amount)
      (validated-currency currency-type)
      (current-transaction-count (var-get next-transaction-identifier))
      (transaction-identifier (+ current-transaction-count u1))
    )
    (asserts! verified-merchant-active (err ERR-MERCHANT-DOES-NOT-EXIST))
    (asserts! (> payment-amount u0) (err ERR-INVALID-PAYMENT-AMOUNT))
    (asserts! (> (len currency-type) u0) (err ERR-INVALID-CURRENCY-TYPE))
    (var-set next-transaction-identifier transaction-identifier)
    (map-set transaction-records
      { transaction-identifier: transaction-identifier }
      {
        transaction-id: transaction-identifier,
        associated-merchant: verified-merchant-id,
        payment-amount: validated-amount,
        currency-type: validated-currency,
        transaction-status: "pending",
        block-timestamp: stacks-block-height,
        merchant-wallet: verified-merchant-wallet
      }
    )
    (ok {
      payment-id: transaction-identifier,
      merchant-id: verified-merchant-id,
      merchant-wallet: verified-merchant-wallet,
      amount: validated-amount,
      token-type: validated-currency
    })
  )
)

(define-public (process-payment-from-qr (transaction-identifier uint) (currency-type (string-ascii 10)))
  (let
    (
      (transaction-data (unwrap! (map-get? transaction-records { transaction-identifier: transaction-identifier }) (err ERR-INVALID-QR-PARAMETERS)))
      (verified-transaction-id (get transaction-id transaction-data))
      (stored-merchant-id (get associated-merchant transaction-data))
      (stored-currency (get currency-type transaction-data))
      (transfer-amount (get payment-amount transaction-data))
      (merchant-wallet-address (get merchant-wallet transaction-data))
      (stored-timestamp (get block-timestamp transaction-data))
      (caller-address tx-sender)
      (updated-status "completed")
    )
    (asserts! (is-eq stored-currency currency-type) (err ERR-INVALID-QR-PARAMETERS))
    (if (is-eq currency-type "STX")
      (match (stx-transfer? transfer-amount caller-address merchant-wallet-address)
        transfer-success
          (begin
            (map-set transaction-records
              { transaction-identifier: verified-transaction-id }
              {
                transaction-id: verified-transaction-id,
                associated-merchant: stored-merchant-id,
                payment-amount: transfer-amount,
                currency-type: stored-currency,
                transaction-status: updated-status,
                block-timestamp: stored-timestamp,
                merchant-wallet: merchant-wallet-address
              }
            )
            (ok true)
          )
        transfer-error (err ERR-TRANSACTION-EXECUTION-FAILED)
      )
      (err ERR-TRANSACTION-EXECUTION-FAILED)
    )
  )
)

(define-read-only (get-merchant-payments (merchant-identifier uint))
  (let
    (
      (merchant-data (map-get? registered-merchants { merchant-identifier: merchant-identifier }))
    )
    (if (is-some merchant-data)
      (ok merchant-identifier)
      (err ERR-MERCHANT-DOES-NOT-EXIST)
    )
  )
)

(define-read-only (get-merchant-details (merchant-identifier uint))
  (map-get? registered-merchants { merchant-identifier: merchant-identifier })
)

(define-read-only (get-payment-details (transaction-identifier uint))
  (map-get? transaction-records { transaction-identifier: transaction-identifier })
)