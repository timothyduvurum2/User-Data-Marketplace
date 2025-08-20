(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-price (err u105))

(define-map data-streams uint {
  provider: principal,
  title: (string-ascii 64),
  description: (string-ascii 256),
  price: uint,
  category: (string-ascii 32),
  active: bool,
  created-at: uint,
  total-sales: uint
})

(define-map purchases uint {
  buyer: principal,
  stream-id: uint,
  purchased-at: uint,
  expires-at: uint
})

(define-map user-access {buyer: principal, stream-id: uint} bool)

(define-data-var next-stream-id uint u1)
(define-data-var next-purchase-id uint u1)
(define-data-var platform-fee-percent uint u5)

(define-read-only (get-data-stream (stream-id uint))
  (map-get? data-streams stream-id)
)

(define-read-only (get-purchase (purchase-id uint))
  (map-get? purchases purchase-id)
)

(define-read-only (has-access (buyer principal) (stream-id uint))
  (default-to false (map-get? user-access {buyer: buyer, stream-id: stream-id}))
)

(define-read-only (get-platform-fee-percent)
  (var-get platform-fee-percent)
)

(define-public (create-data-stream (title (string-ascii 64)) (description (string-ascii 256)) (price uint) (category (string-ascii 32)))
  (let ((stream-id (var-get next-stream-id)))
    (asserts! (> price u0) err-invalid-price)
    (map-set data-streams stream-id {
      provider: tx-sender,
      title: title,
      description: description,
      price: price,
      category: category,
      active: true,
      created-at: stacks-block-height,
      total-sales: u0
    })
    (var-set next-stream-id (+ stream-id u1))
    (ok stream-id)
  )
)

(define-public (update-stream-price (stream-id uint) (new-price uint))
  (let ((stream (unwrap! (map-get? data-streams stream-id) err-not-found)))
    (asserts! (is-eq tx-sender (get provider stream)) err-unauthorized)
    (asserts! (> new-price u0) err-invalid-price)
    (map-set data-streams stream-id (merge stream {price: new-price}))
    (ok true)
  )
)

(define-public (toggle-stream-status (stream-id uint))
  (let ((stream (unwrap! (map-get? data-streams stream-id) err-not-found)))
    (asserts! (is-eq tx-sender (get provider stream)) err-unauthorized)
    (map-set data-streams stream-id (merge stream {active: (not (get active stream))}))
    (ok true)
  )
)

(define-public (purchase-data-stream (stream-id uint))
  (let (
    (stream (unwrap! (map-get? data-streams stream-id) err-not-found))
    (purchase-id (var-get next-purchase-id))
    (price (get price stream))
    (platform-fee (/ (* price (var-get platform-fee-percent)) u100))
    (provider-payment (- price platform-fee))
  )
    (asserts! (get active stream) err-not-found)
    (asserts! (>= (stx-get-balance tx-sender) price) err-insufficient-funds)
    
    (try! (stx-transfer? provider-payment tx-sender (get provider stream)))
    (try! (stx-transfer? platform-fee tx-sender contract-owner))
    
    (map-set purchases purchase-id {
      buyer: tx-sender,
      stream-id: stream-id,
      purchased-at: stacks-block-height,
      expires-at: (+ stacks-block-height u52560)
    })
    
    (map-set user-access {buyer: tx-sender, stream-id: stream-id} true)
    (map-set data-streams stream-id (merge stream {total-sales: (+ (get total-sales stream) u1)}))
    (var-set next-purchase-id (+ purchase-id u1))
    (ok purchase-id)
  )
)

(define-public (extend-access (stream-id uint))
  (let (
    (stream (unwrap! (map-get? data-streams stream-id) err-not-found))
    (price (get price stream))
    (platform-fee (/ (* price (var-get platform-fee-percent)) u100))
    (provider-payment (- price platform-fee))
  )
    (asserts! (has-access tx-sender stream-id) err-unauthorized)
    (asserts! (>= (stx-get-balance tx-sender) price) err-insufficient-funds)
    
    (try! (stx-transfer? provider-payment tx-sender (get provider stream)))
    (try! (stx-transfer? platform-fee tx-sender contract-owner))
    
    (let ((purchase-id (var-get next-purchase-id)))
      (map-set purchases purchase-id {
        buyer: tx-sender,
        stream-id: stream-id,
        purchased-at: stacks-block-height,
        expires-at: (+ stacks-block-height u52560)
      })
      (var-set next-purchase-id (+ purchase-id u1))
      (ok purchase-id)
    )
  )
)

(define-public (revoke-access (buyer principal) (stream-id uint))
  (let ((stream (unwrap! (map-get? data-streams stream-id) err-not-found)))
    (asserts! (is-eq tx-sender (get provider stream)) err-unauthorized)
    (map-delete user-access {buyer: buyer, stream-id: stream-id})
    (ok true)
  )
)

(define-public (set-platform-fee (new-fee-percent uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percent u20) err-invalid-price)
    (var-set platform-fee-percent new-fee-percent)
    (ok true)
  )
)

(define-public (withdraw-fees)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((balance (stx-get-balance (as-contract tx-sender))))
      (try! (as-contract (stx-transfer? balance tx-sender contract-owner)))
      (ok balance)
    )
  )
)

(define-read-only (get-streams-by-category (category (string-ascii 32)))
  (ok true)
)

(define-read-only (get-user-streams (provider principal))
  (ok true)
)

(define-read-only (get-user-purchases (buyer principal))
  (ok true)
)
