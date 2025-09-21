
;; title: YieldFarmer
;; version: 1.0.0
;; summary: Address reputation system for yield farming strategy performance and sustainability scoring
;; description: Smart contract that tracks and scores yield farming strategies and user performance

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant CONTRACT_OWNER tx-sender)
(define-constant ERR_UNAUTHORIZED (err u401))
(define-constant ERR_STRATEGY_NOT_FOUND (err u404))
(define-constant ERR_INVALID_SCORE (err u400))
(define-constant ERR_ALREADY_EXISTS (err u409))
(define-constant ERR_INVALID_DURATION (err u402))

;; Scoring constants
(define-constant MAX_REPUTATION_SCORE u1000)
(define-constant MIN_REPUTATION_SCORE u0)
(define-constant SUSTAINABILITY_WEIGHT u40)  ;; 40% weight
(define-constant PERFORMANCE_WEIGHT u60)     ;; 60% weight

;; data vars
;;
(define-data-var contract-admin principal CONTRACT_OWNER)
(define-data-var total-strategies uint u0)

;; data maps
;;
;; User reputation tracking
(define-map user-reputation
  principal
  {
    total-score: uint,
    strategy-count: uint,
    last-updated: uint,
    sustainability-score: uint,
    performance-score: uint
  }
)

;; Yield farming strategy records
(define-map farming-strategies
  { strategy-id: uint }
  {
    creator: principal,
    name: (string-ascii 64),
    description: (string-ascii 256),
    apy-target: uint,        ;; Target APY in basis points (e.g., 1000 = 10%)
    actual-apy: uint,        ;; Actual APY achieved
    duration: uint,          ;; Strategy duration in blocks
    start-block: uint,       ;; Block when strategy started
    end-block: uint,         ;; Block when strategy ended
    total-value-locked: uint, ;; TVL in microSTX
    sustainability-rating: uint, ;; 0-100 sustainability score
    is-active: bool,
    created-at: uint
  }
)

;; Strategy performance history
(define-map strategy-performance
  { strategy-id: uint, update-id: uint }
  {
    timestamp: uint,
    apy-snapshot: uint,
    tvl-snapshot: uint,
    sustainability-snapshot: uint,
    reporter: principal
  }
)

;; User strategy participation
(define-map user-strategies
  { user: principal, strategy-id: uint }
  {
    participation-amount: uint,
    join-block: uint,
    performance-contribution: uint,
    sustainability-contribution: uint
  }
)

;; public functions
;;

;; Register a new yield farming strategy
(define-public (register-strategy
  (name (string-ascii 64))
  (description (string-ascii 256))
  (apy-target uint)
  (duration uint)
  (sustainability-rating uint)
  (total-value-locked uint))
  (let
    (
      (strategy-id (+ (var-get total-strategies) u1))
      (current-block block-height)
    )
    (asserts! (> duration u0) ERR_INVALID_DURATION)
    (asserts! (<= sustainability-rating u100) ERR_INVALID_SCORE)

    ;; Create the strategy record
    (map-set farming-strategies
      { strategy-id: strategy-id }
      {
        creator: tx-sender,
        name: name,
        description: description,
        apy-target: apy-target,
        actual-apy: u0,
        duration: duration,
        start-block: current-block,
        end-block: (+ current-block duration),
        total-value-locked: total-value-locked,
        sustainability-rating: sustainability-rating,
        is-active: true,
        created-at: current-block
      }
    )

    ;; Update total strategies count
    (var-set total-strategies strategy-id)

    ;; Update creator's reputation
    (update-user-reputation tx-sender strategy-id u0 sustainability-rating)

    (ok strategy-id)
  )
)

;; Update strategy performance
(define-public (update-strategy-performance
  (strategy-id uint)
  (actual-apy uint)
  (current-tvl uint)
  (sustainability-score uint))
  (let
    (
      (strategy (unwrap! (map-get? farming-strategies { strategy-id: strategy-id }) ERR_STRATEGY_NOT_FOUND))
      (update-id (get-strategy-update-count strategy-id))
    )
    (asserts! (get is-active strategy) ERR_STRATEGY_NOT_FOUND)
    (asserts! (<= sustainability-score u100) ERR_INVALID_SCORE)

    ;; Update strategy record
    (map-set farming-strategies
      { strategy-id: strategy-id }
      (merge strategy {
        actual-apy: actual-apy,
        total-value-locked: current-tvl,
        sustainability-rating: sustainability-score
      })
    )

    ;; Record performance snapshot
    (map-set strategy-performance
      { strategy-id: strategy-id, update-id: (+ update-id u1) }
      {
        timestamp: block-height,
        apy-snapshot: actual-apy,
        tvl-snapshot: current-tvl,
        sustainability-snapshot: sustainability-score,
        reporter: tx-sender
      }
    )

    ;; Update creator's reputation
    (let ((performance-score (calculate-performance-score (get apy-target strategy) actual-apy)))
      (update-user-reputation (get creator strategy) strategy-id performance-score sustainability-score)
    )

    (ok true)
  )
)

;; Join a strategy (for users to participate)
(define-public (join-strategy (strategy-id uint) (participation-amount uint))
  (let
    (
      (strategy (unwrap! (map-get? farming-strategies { strategy-id: strategy-id }) ERR_STRATEGY_NOT_FOUND))
      (existing-participation (map-get? user-strategies { user: tx-sender, strategy-id: strategy-id }))
    )
    (asserts! (get is-active strategy) ERR_STRATEGY_NOT_FOUND)
    (asserts! (is-none existing-participation) ERR_ALREADY_EXISTS)

    ;; Record user participation
    (map-set user-strategies
      { user: tx-sender, strategy-id: strategy-id }
      {
        participation-amount: participation-amount,
        join-block: block-height,
        performance-contribution: u0,
        sustainability-contribution: (get sustainability-rating strategy)
      }
    )

    (ok true)
  )
)

;; End a strategy and finalize reputation scores
(define-public (end-strategy (strategy-id uint))
  (let
    (
      (strategy (unwrap! (map-get? farming-strategies { strategy-id: strategy-id }) ERR_STRATEGY_NOT_FOUND))
    )
    (asserts! (is-eq tx-sender (get creator strategy)) ERR_UNAUTHORIZED)
    (asserts! (get is-active strategy) ERR_STRATEGY_NOT_FOUND)

    ;; Mark strategy as inactive
    (map-set farming-strategies
      { strategy-id: strategy-id }
      (merge strategy { is-active: false })
    )

    ;; Calculate final performance score for creator
    (let ((final-performance (calculate-performance-score (get apy-target strategy) (get actual-apy strategy))))
      (update-user-reputation (get creator strategy) strategy-id final-performance (get sustainability-rating strategy))
    )

    (ok true)
  )
)

;; read only functions
;;

;; Get user reputation
(define-read-only (get-user-reputation (user principal))
  (map-get? user-reputation user)
)

;; Get strategy details
(define-read-only (get-strategy (strategy-id uint))
  (map-get? farming-strategies { strategy-id: strategy-id })
)

;; Get strategy performance history
(define-read-only (get-strategy-performance (strategy-id uint) (update-id uint))
  (map-get? strategy-performance { strategy-id: strategy-id, update-id: update-id })
)

;; Get user participation in strategy
(define-read-only (get-user-strategy-participation (user principal) (strategy-id uint))
  (map-get? user-strategies { user: user, strategy-id: strategy-id })
)

;; Get total number of strategies
(define-read-only (get-total-strategies)
  (var-get total-strategies)
)

;; Calculate overall reputation score for a user
(define-read-only (calculate-user-reputation-score (user principal))
  (match (map-get? user-reputation user)
    reputation-data
    (let
      (
        (sustainability (get sustainability-score reputation-data))
        (performance (get performance-score reputation-data))
        (strategy-count (get strategy-count reputation-data))
      )
      (if (> strategy-count u0)
        (/ (+ (* performance PERFORMANCE_WEIGHT) (* sustainability SUSTAINABILITY_WEIGHT)) u100)
        u0
      )
    )
    u0
  )
)

;; Get strategy update count (helper for performance tracking)
(define-read-only (get-strategy-update-count (strategy-id uint))
  (let ((counter u0))
    ;; Simple implementation - in practice, you might want to track this separately
    (if (is-some (map-get? strategy-performance { strategy-id: strategy-id, update-id: u1 }))
      u1
      u0
    )
  )
)

;; private functions
;;

;; Update user reputation based on strategy performance
(define-private (update-user-reputation
  (user principal)
  (strategy-id uint)
  (performance-score uint)
  (sustainability-score uint))
  (let
    (
      (current-reputation (default-to
        { total-score: u0, strategy-count: u0, last-updated: u0, sustainability-score: u0, performance-score: u0 }
        (map-get? user-reputation user)
      ))
      (new-strategy-count (+ (get strategy-count current-reputation) u1))
      (weighted-performance (/ (+ (* (get performance-score current-reputation) (get strategy-count current-reputation)) performance-score) new-strategy-count))
      (weighted-sustainability (/ (+ (* (get sustainability-score current-reputation) (get strategy-count current-reputation)) sustainability-score) new-strategy-count))
      (new-total-score (/ (+ (* weighted-performance PERFORMANCE_WEIGHT) (* weighted-sustainability SUSTAINABILITY_WEIGHT)) u100))
    )
    (map-set user-reputation user
      {
        total-score: new-total-score,
        strategy-count: new-strategy-count,
        last-updated: block-height,
        sustainability-score: weighted-sustainability,
        performance-score: weighted-performance
      }
    )
  )
)

;; Calculate performance score based on target vs actual APY
(define-private (calculate-performance-score (target-apy uint) (actual-apy uint))
  (if (>= actual-apy target-apy)
    ;; Exceeded or met target
    (let ((bonus-score (+ u50 (/ (* (- actual-apy target-apy) u50) target-apy))))
      (if (<= bonus-score u100) bonus-score u100)
    )
    ;; Below target
    (if (> target-apy u0)
      (/ (* actual-apy u50) target-apy)
      u0
    )
  )
)
