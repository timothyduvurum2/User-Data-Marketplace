(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-insufficient-funds (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-price (err u105))

(define-constant err-already-rated (err u106))
(define-constant err-invalid-rating (err u107))

(define-data-var next-stream-id uint u1)
(define-data-var next-purchase-id uint u1)
(define-data-var platform-fee-percent uint u5)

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

(define-map stream-ratings {stream-id: uint, buyer: principal} {
  rating: uint,
  rated-at: uint
})

(define-map stream-stats uint {
  total-ratings: uint,
  rating-sum: uint,
  average-rating: uint
})

(define-read-only (get-stream-rating (stream-id uint) (buyer principal))
  (map-get? stream-ratings {stream-id: stream-id, buyer: buyer})
)

(define-read-only (get-stream-stats (stream-id uint))
  (map-get? stream-stats stream-id)
)

(define-read-only (get-average-rating (stream-id uint))
  (match (map-get? stream-stats stream-id)
    stats (get average-rating stats)
    u0
  )
)

(define-public (rate-data-stream (stream-id uint) (rating uint))
  (let (
    (stream (unwrap! (map-get? data-streams stream-id) err-not-found))
    (existing-rating (map-get? stream-ratings {stream-id: stream-id, buyer: tx-sender}))
    (current-stats (default-to {total-ratings: u0, rating-sum: u0, average-rating: u0} 
                               (map-get? stream-stats stream-id)))
  )
    (asserts! (has-access tx-sender stream-id) err-unauthorized)
    (asserts! (and (>= rating u1) (<= rating u5)) err-invalid-rating)
    (asserts! (is-none existing-rating) err-already-rated)
    
    (map-set stream-ratings {stream-id: stream-id, buyer: tx-sender} {
      rating: rating,
      rated-at: stacks-block-height
    })
    
    (let (
      (new-total (+ (get total-ratings current-stats) u1))
      (new-sum (+ (get rating-sum current-stats) rating))
      (new-average (/ (* new-sum u100) new-total))
    )
      (map-set stream-stats stream-id {
        total-ratings: new-total,
        rating-sum: new-sum,
        average-rating: new-average
      })
    )
    (ok true)
  )
)

(define-map provider-reputation principal {
  total-streams: uint,
  active-streams: uint,
  total-revenue: uint,
  total-purchases: uint,
  reputation-score: uint
})

(define-read-only (get-provider-reputation (provider principal))
  (default-to 
    {total-streams: u0, active-streams: u0, total-revenue: u0, total-purchases: u0, reputation-score: u0}
    (map-get? provider-reputation provider)
  )
)

(define-private (initialize-provider (provider principal))
  (if (is-none (map-get? provider-reputation provider))
    (map-set provider-reputation provider {
      total-streams: u0,
      active-streams: u0,
      total-revenue: u0,
      total-purchases: u0,
      reputation-score: u0
    })
    true
  )
)

(define-private (update-provider-reputation 
  (provider principal) 
  (revenue-delta uint) 
  (purchase-delta uint)
  (stream-delta uint)
  (active-delta uint)
)
  (let (
    (current-rep (get-provider-reputation provider))
    (new-revenue (+ (get total-revenue current-rep) revenue-delta))
    (new-purchases (+ (get total-purchases current-rep) purchase-delta))
    (new-streams (+ (get total-streams current-rep) stream-delta))
    (new-active (+ (get active-streams current-rep) active-delta))
    (new-score (+ (/ new-revenue u10000) (* new-purchases u10)))
  )
    (map-set provider-reputation provider {
      total-streams: new-streams,
      active-streams: new-active,
      total-revenue: new-revenue,
      total-purchases: new-purchases,
      reputation-score: new-score
    })
  )
)


(define-map provider-verification principal {
  is-verified: bool,
  verified-at: uint,
  revoked-at: uint
})

(define-read-only (is-provider-verified (provider principal))
  (match (map-get? provider-verification provider)
    verification-data (get is-verified verification-data)
    false
  )
)

(define-read-only (get-verification-details (provider principal))
  (map-get? provider-verification provider)
)

(define-read-only (get-stream-with-verification (stream-id uint))
  (match (map-get? data-streams stream-id)
    stream-data 
      (let (
        (provider-verified (is-provider-verified (get provider stream-data)))
      )
        (ok {
          stream: stream-data,
          provider-verified: provider-verified
        })
      )
    err-not-found
  )
)

(define-public (grant-verification-badge (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set provider-verification provider {
      is-verified: true,
      verified-at: stacks-block-height,
      revoked-at: u0
    })
    (ok true)
  )
)

(define-public (revoke-verification-badge (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (match (map-get? provider-verification provider)
      existing-verification
        (map-set provider-verification provider {
          is-verified: false,
          verified-at: (get verified-at existing-verification),
          revoked-at: stacks-block-height
        })
      (map-set provider-verification provider {
        is-verified: false,
        verified-at: u0,
        revoked-at: stacks-block-height
      })
    )
    (ok true)
  )
)