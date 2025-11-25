;; title: GreenBond
;; version: 1.0.0
;; summary: On-chain issuance and trading of carbon-backed bonds as sustainable finance instruments
;; description: This contract enables issuance, trading, and management of green bonds backed by carbon credits

;; traits
;;

;; token definitions
;; Define a Semi-Fungible Token for green bonds
(define-fungible-token green-bond-token)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-bond-not-found (err u102))
(define-constant err-bond-already-exists (err u103))
(define-constant err-insufficient-balance (err u104))
(define-constant err-bond-not-active (err u105))
(define-constant err-invalid-amount (err u106))
(define-constant err-maturity-not-reached (err u107))
(define-constant err-already-redeemed (err u108))

;; data vars
;;
(define-data-var next-bond-id uint u0)
(define-data-var total-carbon-offset uint u0)

;; data maps
;;
;; Bond registry storing bond details
(define-map bonds
  { bond-id: uint }
  {
    issuer: principal,
    face-value: uint,
    coupon-rate: uint,  ;; Represented as basis points (e.g., 500 = 5%)
    maturity-date: uint,  ;; Block height at maturity
    carbon-credits: uint,  ;; Amount of carbon credits backing this bond (in tons CO2)
    total-supply: uint,
    is-active: bool,
    redeemed: bool
  }
)

;; Track bond balances per user
(define-map bond-balances
  { owner: principal, bond-id: uint }
  { balance: uint }
)

;; Track approved operators for bond transfers
(define-map approvals
  { owner: principal, operator: principal }
  { approved: bool }
)

;; Track carbon credit providers
(define-map verified-providers
  { provider: principal }
  { verified: bool, total-credits-issued: uint }
)

;; public functions
;;

;; Add a verified carbon credit provider (only contract owner)
(define-public (add-verified-provider (provider principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set verified-providers
      { provider: provider }
      { verified: true, total-credits-issued: u0 }
    ))
  )
)

;; Issue a new green bond
(define-public (issue-bond
    (face-value uint)
    (coupon-rate uint)
    (maturity-blocks uint)
    (carbon-credits uint)
    (total-supply uint))
  (let
    (
      (bond-id (var-get next-bond-id))
      (maturity-date (+ stacks-block-height maturity-blocks))
      (provider-data (map-get? verified-providers { provider: tx-sender }))
    )
    ;; Validate issuer is a verified provider
    (asserts! (is-some provider-data) err-not-authorized)
    (asserts! (get verified (unwrap-panic provider-data)) err-not-authorized)
    (asserts! (> total-supply u0) err-invalid-amount)
    (asserts! (> carbon-credits u0) err-invalid-amount)

    ;; Create the bond
    (map-set bonds
      { bond-id: bond-id }
      {
        issuer: tx-sender,
        face-value: face-value,
        coupon-rate: coupon-rate,
        maturity-date: maturity-date,
        carbon-credits: carbon-credits,
        total-supply: total-supply,
        is-active: true,
        redeemed: false
      }
    )

    ;; Assign all bonds to issuer initially
    (map-set bond-balances
      { owner: tx-sender, bond-id: bond-id }
      { balance: total-supply }
    )

    ;; Update provider stats
    (map-set verified-providers
      { provider: tx-sender }
      {
        verified: true,
        total-credits-issued: (+ (get total-credits-issued (unwrap-panic provider-data)) carbon-credits)
      }
    )

    ;; Update total carbon offset
    (var-set total-carbon-offset (+ (var-get total-carbon-offset) carbon-credits))

    ;; Increment bond ID counter
    (var-set next-bond-id (+ bond-id u1))

    (ok bond-id)
  )
)

;; Transfer bond tokens between accounts
(define-public (transfer-bond (bond-id uint) (amount uint) (sender principal) (recipient principal))
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-bond-not-found))
      (sender-balance (default-to u0 (get balance (map-get? bond-balances { owner: sender, bond-id: bond-id }))))
    )
    ;; Verify sender authorization
    (asserts! (or (is-eq tx-sender sender) (is-approved sender tx-sender)) err-not-authorized)
    ;; Verify bond is active
    (asserts! (get is-active bond) err-bond-not-active)
    ;; Verify sufficient balance
    (asserts! (>= sender-balance amount) err-insufficient-balance)
    (asserts! (> amount u0) err-invalid-amount)

    ;; Update sender balance
    (map-set bond-balances
      { owner: sender, bond-id: bond-id }
      { balance: (- sender-balance amount) }
    )

    ;; Update recipient balance
    (let
      ((recipient-balance (default-to u0 (get balance (map-get? bond-balances { owner: recipient, bond-id: bond-id })))))
      (map-set bond-balances
        { owner: recipient, bond-id: bond-id }
        { balance: (+ recipient-balance amount) }
      )
    )

    (ok true)
  )
)

;; Redeem bond at maturity
(define-public (redeem-bond (bond-id uint))
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-bond-not-found))
      (owner-balance (default-to u0 (get balance (map-get? bond-balances { owner: tx-sender, bond-id: bond-id }))))
      (face-value (get face-value bond))
      (redemption-value (* owner-balance face-value))
    )
    ;; Verify maturity date reached
    (asserts! (>= stacks-block-height (get maturity-date bond)) err-maturity-not-reached)
    ;; Verify bond is active
    (asserts! (get is-active bond) err-bond-not-active)
    ;; Verify not already redeemed
    (asserts! (not (get redeemed bond)) err-already-redeemed)
    ;; Verify owner has balance
    (asserts! (> owner-balance u0) err-insufficient-balance)

    ;; Burn the bond tokens
    (map-set bond-balances
      { owner: tx-sender, bond-id: bond-id }
      { balance: u0 }
    )

    ;; Note: In a real implementation, this would trigger a payment in STX or another token
    ;; For this simplified version, we just mark the redemption

    (ok redemption-value)
  )
)

;; Set approval for operator to manage bonds
(define-public (set-approval (operator principal) (approved bool))
  (ok (map-set approvals
    { owner: tx-sender, operator: operator }
    { approved: approved }
  ))
)

;; Deactivate a bond (only issuer)
(define-public (deactivate-bond (bond-id uint))
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-bond-not-found))
    )
    (asserts! (is-eq tx-sender (get issuer bond)) err-not-authorized)
    (map-set bonds
      { bond-id: bond-id }
      (merge bond { is-active: false })
    )
    (ok true)
  )
)

;; read only functions
;;

;; Get bond details
(define-read-only (get-bond (bond-id uint))
  (map-get? bonds { bond-id: bond-id })
)

;; Get bond balance for an owner
(define-read-only (get-bond-balance (owner principal) (bond-id uint))
  (default-to u0 (get balance (map-get? bond-balances { owner: owner, bond-id: bond-id })))
)

;; Check if operator is approved
(define-read-only (is-approved (owner principal) (operator principal))
  (default-to false (get approved (map-get? approvals { owner: owner, operator: operator })))
)

;; Get verified provider status
(define-read-only (get-provider-info (provider principal))
  (map-get? verified-providers { provider: provider })
)

;; Get total carbon offset tracked by the contract
(define-read-only (get-total-carbon-offset)
  (ok (var-get total-carbon-offset))
)

;; Get next bond ID
(define-read-only (get-next-bond-id)
  (ok (var-get next-bond-id))
)

;; Calculate current value of a bond including accrued interest (simplified)
(define-read-only (calculate-bond-value (bond-id uint) (amount uint))
  (let
    (
      (bond (unwrap! (map-get? bonds { bond-id: bond-id }) err-bond-not-found))
      (face-value (get face-value bond))
      (coupon-rate (get coupon-rate bond))
      (base-value (* amount face-value))
      ;; Simple interest calculation (coupon-rate is in basis points)
      (interest (/ (* base-value coupon-rate) u10000))
    )
    (ok (+ base-value interest))
  )
)

;; private functions
;;
