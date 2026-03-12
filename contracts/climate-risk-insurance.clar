;; Climate Risk Insurance Pool Smart Contract
;; A decentralized insurance system for climate-related risks
;; Enables farmers and stakeholders to pool resources and share losses from climate events

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-POLICY-NOT-FOUND (err u101))
(define-constant ERR-CLAIM-NOT-FOUND (err u102))
(define-constant ERR-INSUFFICIENT-FUNDS (err u103))
(define-constant ERR-INVALID-AMOUNT (err u104))
(define-constant ERR-POLICY-EXPIRED (err u105))
(define-constant ERR-CLAIM-ALREADY-PROCESSED (err u106))
(define-constant ERR-INVALID-RISK-LEVEL (err u107))
(define-constant ERR-POLICY-ALREADY-EXISTS (err u108))
(define-constant ERR-CLAIM-TOO-LARGE (err u109))
(define-constant ERR-POOL-INSUFFICIENT-FUNDS (err u110))

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant MINIMUM-PREMIUM u1000000) ;; 1 STX
(define-constant MAXIMUM-COVERAGE u1000000000) ;; 1,000 STX
(define-constant BLOCKS-PER-MONTH u4320) ;; Approximate blocks in 30 days
(define-constant CLAIM-PROCESSING-PERIOD u144) ;; 24 hours in blocks

;; Risk event types
(define-constant RISK-DROUGHT u1)
(define-constant RISK-FLOOD u2) 
(define-constant RISK-STORM u3)
(define-constant RISK-HAIL u4)
(define-constant RISK-WILDFIRE u5)

;; Risk levels and multipliers
(define-constant RISK-LOW u1)
(define-constant RISK-MEDIUM u2)
(define-constant RISK-HIGH u3)

;; Policy status
(define-constant STATUS-ACTIVE u1)
(define-constant STATUS-EXPIRED u2)
(define-constant STATUS-CANCELLED u3)

;; Claim status
(define-constant CLAIM-PENDING u1)
(define-constant CLAIM-APPROVED u2)
(define-constant CLAIM-REJECTED u3)
(define-constant CLAIM-PAID u4)

;; Data Variables
(define-data-var pool-total-funds uint u0)
(define-data-var total-policies uint u0)
(define-data-var total-claims uint u0)
(define-data-var pool-admin principal CONTRACT-OWNER)
(define-data-var premium-multiplier uint u100) ;; Base multiplier (1.0x)
(define-data-var next-policy-id uint u1)
(define-data-var next-claim-id uint u1)

;; Data Maps
(define-map policies
  { policy-id: uint }
  {
    holder: principal,
    coverage-amount: uint,
    premium-amount: uint,
    risk-level: uint,
    risk-type: uint,
    expiry-block: uint,
    status: uint,
    total-premiums-paid: uint,
    last-premium-block: uint,
    created-block: uint
  })

(define-map claims
  {
    claim-id: uint
  }
  {
    policy-id: uint,
    claimant: principal,
    amount: uint,
    risk-event: uint,
    description: (string-ascii 256),
    submitted-block: uint,
    processed-block: (optional uint),
    status: uint,
    payout-amount: uint
  })

(define-map policy-holders
  { holder: principal }
  { policy-id: uint, active: bool })

(define-map pool-stats
  { stat-type: (string-ascii 32) }
  { value: uint })

(define-map risk-multipliers
  { risk-level: uint, risk-type: uint }
  { multiplier: uint })

;; Initialize risk multipliers
(map-set risk-multipliers { risk-level: RISK-LOW, risk-type: RISK-DROUGHT } { multiplier: u110 }) ;; 1.1x
(map-set risk-multipliers { risk-level: RISK-MEDIUM, risk-type: RISK-DROUGHT } { multiplier: u150 }) ;; 1.5x
(map-set risk-multipliers { risk-level: RISK-HIGH, risk-type: RISK-DROUGHT } { multiplier: u200 }) ;; 2.0x
(map-set risk-multipliers { risk-level: RISK-LOW, risk-type: RISK-FLOOD } { multiplier: u120 }) ;; 1.2x
(map-set risk-multipliers { risk-level: RISK-MEDIUM, risk-type: RISK-FLOOD } { multiplier: u180 }) ;; 1.8x
(map-set risk-multipliers { risk-level: RISK-HIGH, risk-type: RISK-FLOOD } { multiplier: u250 }) ;; 2.5x
(map-set risk-multipliers { risk-level: RISK-LOW, risk-type: RISK-STORM } { multiplier: u130 }) ;; 1.3x
(map-set risk-multipliers { risk-level: RISK-MEDIUM, risk-type: RISK-STORM } { multiplier: u170 }) ;; 1.7x
(map-set risk-multipliers { risk-level: RISK-HIGH, risk-type: RISK-STORM } { multiplier: u220 }) ;; 2.2x

;; Public Functions

;; Register a new insurance policy
(define-public (register-policy (coverage-amount uint) (risk-level uint) (risk-type uint) (duration-months uint))
  (let
    (
      (policy-id (var-get next-policy-id))
      (premium (unwrap! (calculate-premium coverage-amount risk-level risk-type) ERR-INVALID-RISK-LEVEL))
      (expiry-block (+ stacks-block-height (* duration-months BLOCKS-PER-MONTH)))
      (existing-policy (map-get? policy-holders { holder: tx-sender }))
    )
    ;; Validation
    (asserts! (is-none existing-policy) ERR-POLICY-ALREADY-EXISTS)
    (asserts! (and (>= coverage-amount MINIMUM-PREMIUM) (<= coverage-amount MAXIMUM-COVERAGE)) ERR-INVALID-AMOUNT)
    (asserts! (and (>= risk-level RISK-LOW) (<= risk-level RISK-HIGH)) ERR-INVALID-RISK-LEVEL)
    (asserts! (and (>= risk-type RISK-DROUGHT) (<= risk-type RISK-WILDFIRE)) ERR-INVALID-RISK-LEVEL)
    (asserts! (>= premium MINIMUM-PREMIUM) ERR-INVALID-AMOUNT)
    
    ;; Transfer initial premium
    (try! (stx-transfer? premium tx-sender (as-contract tx-sender)))
    
    ;; Create policy
    (map-set policies 
      { policy-id: policy-id }
      {
        holder: tx-sender,
        coverage-amount: coverage-amount,
        premium-amount: premium,
        risk-level: risk-level,
        risk-type: risk-type,
        expiry-block: expiry-block,
        status: STATUS-ACTIVE,
        total-premiums-paid: premium,
        last-premium-block: stacks-block-height,
        created-block: stacks-block-height
      })
    
    ;; Update policy holder mapping
    (map-set policy-holders { holder: tx-sender } { policy-id: policy-id, active: true })
    
    ;; Update counters and pool stats
    (var-set next-policy-id (+ policy-id u1))
    (var-set total-policies (+ (var-get total-policies) u1))
    (var-set pool-total-funds (+ (var-get pool-total-funds) premium))
    
    (ok policy-id)))

;; Pay monthly premium for existing policy
(define-public (pay-premium (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) ERR-POLICY-NOT-FOUND))
      (premium-amount (get premium-amount policy))
    )
    ;; Validation
    (asserts! (is-eq (get holder policy) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status policy) STATUS-ACTIVE) ERR-POLICY-EXPIRED)
    (asserts! (< stacks-block-height (get expiry-block policy)) ERR-POLICY-EXPIRED)
    
    ;; Transfer premium
    (try! (stx-transfer? premium-amount tx-sender (as-contract tx-sender)))
    
    ;; Update policy
    (map-set policies 
      { policy-id: policy-id }
      (merge policy {
        total-premiums-paid: (+ (get total-premiums-paid policy) premium-amount),
        last-premium-block: stacks-block-height
      }))
    
    ;; Update pool funds
    (var-set pool-total-funds (+ (var-get pool-total-funds) premium-amount))
    
    (ok true)))

;; Submit an insurance claim
(define-public (submit-claim (policy-id uint) (amount uint) (risk-event uint) (description (string-ascii 256)))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) ERR-POLICY-NOT-FOUND))
      (claim-id (var-get next-claim-id))
    )
    ;; Validation
    (asserts! (is-eq (get holder policy) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status policy) STATUS-ACTIVE) ERR-POLICY-EXPIRED)
    (asserts! (< stacks-block-height (get expiry-block policy)) ERR-POLICY-EXPIRED)
    (asserts! (<= amount (get coverage-amount policy)) ERR-CLAIM-TOO-LARGE)
    (asserts! (and (>= risk-event RISK-DROUGHT) (<= risk-event RISK-WILDFIRE)) ERR-INVALID-RISK-LEVEL)
    (asserts! (> amount u0) ERR-INVALID-AMOUNT)
    
    ;; Create claim
    (map-set claims
      { claim-id: claim-id }
      {
        policy-id: policy-id,
        claimant: tx-sender,
        amount: amount,
        risk-event: risk-event,
        description: description,
        submitted-block: stacks-block-height,
        processed-block: none,
        status: CLAIM-PENDING,
        payout-amount: u0
      })
    
    ;; Update counters
    (var-set next-claim-id (+ claim-id u1))
    (var-set total-claims (+ (var-get total-claims) u1))
    
    (ok claim-id)))

;; Process a claim (admin only)
(define-public (process-claim (claim-id uint) (approved bool) (payout-amount uint))
  (let
    (
      (claim (unwrap! (map-get? claims { claim-id: claim-id }) ERR-CLAIM-NOT-FOUND))
      (policy (unwrap! (map-get? policies { policy-id: (get policy-id claim) }) ERR-POLICY-NOT-FOUND))
    )
    ;; Validation
    (asserts! (is-eq tx-sender (var-get pool-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status claim) CLAIM-PENDING) ERR-CLAIM-ALREADY-PROCESSED)
    (asserts! (<= payout-amount (get amount claim)) ERR-INVALID-AMOUNT)
    
    (if approved
      (begin
        ;; Check pool has sufficient funds
        (asserts! (>= (var-get pool-total-funds) payout-amount) ERR-POOL-INSUFFICIENT-FUNDS)
        
        ;; Update claim as approved
        (map-set claims
          { claim-id: claim-id }
          (merge claim {
            processed-block: (some stacks-block-height),
            status: CLAIM-APPROVED,
            payout-amount: payout-amount
          }))
        
        ;; Transfer payout
        (try! (as-contract (stx-transfer? payout-amount tx-sender (get claimant claim))))
        
        ;; Update pool funds
        (var-set pool-total-funds (- (var-get pool-total-funds) payout-amount))
        
        (ok true))
      (begin
        ;; Update claim as rejected
        (map-set claims
          { claim-id: claim-id }
          (merge claim {
            processed-block: (some stacks-block-height),
            status: CLAIM-REJECTED,
            payout-amount: u0
          }))
        
        (ok true)))))

;; Cancel a policy (by holder)
(define-public (cancel-policy (policy-id uint))
  (let
    (
      (policy (unwrap! (map-get? policies { policy-id: policy-id }) ERR-POLICY-NOT-FOUND))
    )
    ;; Validation
    (asserts! (is-eq (get holder policy) tx-sender) ERR-NOT-AUTHORIZED)
    (asserts! (is-eq (get status policy) STATUS-ACTIVE) ERR-POLICY-EXPIRED)
    
    ;; Update policy status
    (map-set policies
      { policy-id: policy-id }
      (merge policy { status: STATUS-CANCELLED }))
    
    ;; Update policy holder mapping
    (map-set policy-holders { holder: tx-sender } { policy-id: policy-id, active: false })
    
    (ok true)))

;; Admin function to set premium multiplier
(define-public (set-premium-multiplier (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender (var-get pool-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= multiplier u50) (<= multiplier u500)) ERR-INVALID-AMOUNT)
    (var-set premium-multiplier multiplier)
    (ok true)))

;; Admin function to update risk multipliers
(define-public (update-risk-multiplier (risk-level uint) (risk-type uint) (multiplier uint))
  (begin
    (asserts! (is-eq tx-sender (var-get pool-admin)) ERR-NOT-AUTHORIZED)
    (asserts! (and (>= risk-level RISK-LOW) (<= risk-level RISK-HIGH)) ERR-INVALID-RISK-LEVEL)
    (asserts! (and (>= risk-type RISK-DROUGHT) (<= risk-type RISK-WILDFIRE)) ERR-INVALID-RISK-LEVEL)
    (asserts! (and (>= multiplier u100) (<= multiplier u1000)) ERR-INVALID-AMOUNT)
    
    (map-set risk-multipliers 
      { risk-level: risk-level, risk-type: risk-type }
      { multiplier: multiplier })
    
    (ok true)))

;; Read-Only Functions

;; Calculate premium based on coverage, risk level, and risk type
(define-read-only (calculate-premium (coverage-amount uint) (risk-level uint) (risk-type uint))
  (let
    (
      (base-premium (/ coverage-amount u100)) ;; 1% of coverage as base premium
      (risk-multiplier-data (map-get? risk-multipliers { risk-level: risk-level, risk-type: risk-type }))
      (risk-multiplier (default-to u150 (get multiplier risk-multiplier-data)))
      (pool-multiplier (var-get premium-multiplier))
    )
    (if (and (>= risk-level RISK-LOW) (<= risk-level RISK-HIGH)
             (>= risk-type RISK-DROUGHT) (<= risk-type RISK-WILDFIRE))
      (let ((calculated-premium (/ (* (* base-premium risk-multiplier) pool-multiplier) u10000)))
        (ok (if (> calculated-premium MINIMUM-PREMIUM)
                calculated-premium
                MINIMUM-PREMIUM)))
      ERR-INVALID-RISK-LEVEL)))

;; Get policy information
(define-read-only (get-policy (policy-id uint))
  (map-get? policies { policy-id: policy-id }))

;; Get claim information
(define-read-only (get-claim (claim-id uint))
  (map-get? claims { claim-id: claim-id }))

;; Get policy holder information
(define-read-only (get-policy-holder (holder principal))
  (map-get? policy-holders { holder: holder }))

;; Get current pool statistics
(define-read-only (get-pool-stats)
  {
    total-funds: (var-get pool-total-funds),
    total-policies: (var-get total-policies),
    total-claims: (var-get total-claims),
    next-policy-id: (var-get next-policy-id),
    next-claim-id: (var-get next-claim-id),
    premium-multiplier: (var-get premium-multiplier),
    pool-admin: (var-get pool-admin)
  })

;; Check if policy is active and valid
(define-read-only (is-policy-active (policy-id uint))
  (match (map-get? policies { policy-id: policy-id })
    policy (and (is-eq (get status policy) STATUS-ACTIVE)
                (< stacks-block-height (get expiry-block policy)))
    false))

;; Get risk multiplier for specific risk level and type
(define-read-only (get-risk-multiplier (risk-level uint) (risk-type uint))
  (map-get? risk-multipliers { risk-level: risk-level, risk-type: risk-type }))

;; Get all pending claims count (approximation)
(define-read-only (get-pending-claims-count)
  ;; This is a simplified approach - in practice you'd maintain a counter
  (var-get total-claims))

;; Check if address has an active policy
(define-read-only (has-active-policy (holder principal))
  (match (map-get? policy-holders { holder: holder })
    policy-info (get active policy-info)
    false))

