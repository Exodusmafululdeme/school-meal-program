;; School Meal Donation Program with Proof-of-Delivery
;; Transparent donation system connecting donors with schools and verifying meal deliveries

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-school-inactive (err u104))
(define-constant err-already-exists (err u105))
(define-constant err-insufficient-funds (err u106))
(define-constant err-invalid-params (err u107))
(define-constant err-delivery-failed (err u108))
(define-constant err-calculation-error (err u109))

;; Data Variables
(define-data-var meal-cost-micro-stx uint u5000000) ;; 5 STX per meal default
(define-data-var total-schools uint u0)
(define-data-var total-donations uint u0)
(define-data-var total-deliveries uint u0)
(define-data-var platform-total-raised uint u0)
(define-data-var platform-total-meals uint u0)

;; School Registration Data Structure
(define-map schools
  principal
  {
    school-name: (string-ascii 100),
    admin-address: principal,
    location: (string-ascii 200),
    student-capacity: uint,
    is-active: bool,
    total-received: uint,
    total-meals-delivered: uint,
    registration-height: uint,
    contact-info: (string-ascii 100)
  }
)

;; Donation Records
(define-map donations
  uint
  {
    donor: principal,
    school: principal,
    amount: uint,
    timestamp: uint,
    meals-funded: uint,
    fully-allocated: bool,
    remaining-balance: uint
  }
)

;; Delivery Records with Proof
(define-map deliveries
  uint
  {
    school: principal,
    delivery-date: uint,
    meal-count: uint,
    admin-recorder: principal,
    proof-hash: (buff 32),
    verified: bool,
    block-height: uint
  }
)

;; Meal Allocations - Links donations to deliveries
(define-map meal-allocations
  { donation-id: uint, delivery-id: uint }
  {
    meals-allocated: uint,
    allocation-timestamp: uint
  }
)

;; Donor Impact Tracking
(define-map donor-stats
  principal
  {
    total-donated: uint,
    total-meals-funded: uint,
    donation-count: uint,
    first-donation-height: uint
  }
)

;; School Performance Metrics
(define-map school-metrics
  principal
  {
    total-deliveries: uint,
    average-daily-meals: uint,
    last-delivery-date: uint,
    reliability-score: uint
  }
)

;; School ID Lookup
(define-map school-ids
  uint
  principal
)

;; Private Helper Functions

(define-private (calculate-meals-from-stx (amount uint))
  (/ amount (var-get meal-cost-micro-stx))
)

(define-private (calculate-cost-for-meals (meal-count uint))
  (* meal-count (var-get meal-cost-micro-stx))
)

(define-private (update-donor-statistics (donor principal) (amount uint) (meals uint))
  (begin
    (match (map-get? donor-stats donor)
      existing-stats
        (map-set donor-stats donor {
          total-donated: (+ (get total-donated existing-stats) amount),
          total-meals-funded: (+ (get total-meals-funded existing-stats) meals),
          donation-count: (+ (get donation-count existing-stats) u1),
          first-donation-height: (get first-donation-height existing-stats)
        })
      (map-set donor-stats donor {
        total-donated: amount,
        total-meals-funded: meals,
        donation-count: u1,
        first-donation-height: burn-block-height
      })
    )
    true
  )
)

(define-private (validate-school-active (school principal))
  (let
    (
      (school-data (map-get? schools school))
    )
    (if (is-some school-data)
      (ok (get is-active (unwrap-panic school-data)))
      err-not-found
    )
  )
)

(define-private (increment-school-metrics (school principal))
  (let
    (
      (current-metrics (default-to
        { total-deliveries: u0, average-daily-meals: u0, last-delivery-date: u0, reliability-score: u100 }
        (map-get? school-metrics school)
      ))
    )
    (map-set school-metrics school {
      total-deliveries: (+ (get total-deliveries current-metrics) u1),
      average-daily-meals: (get average-daily-meals current-metrics),
      last-delivery-date: burn-block-height,
      reliability-score: (get reliability-score current-metrics)
    })
    true
  )
)

;; Public Functions

;; School Registration
(define-public (register-school 
  (school-address principal)
  (school-name (string-ascii 100))
  (location (string-ascii 200))
  (student-capacity uint)
  (contact-info (string-ascii 100))
  )
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? schools school-address)) err-already-exists)
    (asserts! (> student-capacity u0) err-invalid-params)
    
    (map-set schools school-address {
      school-name: school-name,
      admin-address: school-address,
      location: location,
      student-capacity: student-capacity,
      is-active: true,
      total-received: u0,
      total-meals-delivered: u0,
      registration-height: burn-block-height,
      contact-info: contact-info
    })
    
    (let
      (
        (current-id (var-get total-schools))
      )
      (map-set school-ids current-id school-address)
      (var-set total-schools (+ current-id u1))
    )
    
    (ok true)
  )
)

;; Update School Status
(define-public (update-school-status (school principal) (active bool))
  (let
    (
      (school-data (unwrap! (map-get? schools school) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set schools school (merge school-data { is-active: active }))
    (ok true)
  )
)

;; Donate to Specific School
(define-public (donate-to-school (school principal) (amount uint))
  (let
    (
      (school-data (unwrap! (map-get? schools school) err-not-found))
      (donation-id (var-get total-donations))
      (meal-count (calculate-meals-from-stx amount))
    )
    (asserts! (get is-active school-data) err-school-inactive)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (> meal-count u0) err-invalid-amount)
    
    ;; Transfer STX to contract
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    ;; Record donation
    (map-set donations donation-id {
      donor: tx-sender,
      school: school,
      amount: amount,
      timestamp: burn-block-height,
      meals-funded: meal-count,
      fully-allocated: false,
      remaining-balance: amount
    })
    
    ;; Update school totals
    (map-set schools school (merge school-data {
      total-received: (+ (get total-received school-data) amount)
    }))
    
    ;; Update donor stats
    (update-donor-statistics tx-sender amount meal-count)
    
    ;; Update platform totals
    (var-set total-donations (+ donation-id u1))
    (var-set platform-total-raised (+ (var-get platform-total-raised) amount))
    
    (ok donation-id)
  )
)

;; Record Meal Delivery with Proof
(define-public (record-delivery 
  (school principal)
  (meal-count uint)
  (proof-hash (buff 32))
  )
  (let
    (
      (school-data (unwrap! (map-get? schools school) err-not-found))
      (delivery-id (var-get total-deliveries))
    )
    (asserts! (is-eq tx-sender (get admin-address school-data)) err-unauthorized)
    (asserts! (get is-active school-data) err-school-inactive)
    (asserts! (> meal-count u0) err-invalid-params)
    (asserts! (<= meal-count (get student-capacity school-data)) err-invalid-params)
    
    ;; Create delivery record
    (map-set deliveries delivery-id {
      school: school,
      delivery-date: burn-block-height,
      meal-count: meal-count,
      admin-recorder: tx-sender,
      proof-hash: proof-hash,
      verified: true,
      block-height: burn-block-height
    })
    
    ;; Update school totals
    (map-set schools school (merge school-data {
      total-meals-delivered: (+ (get total-meals-delivered school-data) meal-count)
    }))
    
    ;; Update metrics
    (increment-school-metrics school)
    
    ;; Update platform totals
    (var-set total-deliveries (+ delivery-id u1))
    (var-set platform-total-meals (+ (var-get platform-total-meals) meal-count))
    
    (ok delivery-id)
  )
)

;; Allocate Donation to Delivery
(define-public (allocate-donation-to-delivery 
  (donation-id uint)
  (delivery-id uint)
  (meal-count uint)
  )
  (let
    (
      (donation-data (unwrap! (map-get? donations donation-id) err-not-found))
      (delivery-data (unwrap! (map-get? deliveries delivery-id) err-not-found))
      (cost (calculate-cost-for-meals meal-count))
    )
    (asserts! (is-eq (get school donation-data) (get school delivery-data)) err-invalid-params)
    (asserts! (<= cost (get remaining-balance donation-data)) err-insufficient-funds)
    (asserts! (<= meal-count (get meal-count delivery-data)) err-invalid-params)
    
    ;; Record allocation
    (map-set meal-allocations 
      { donation-id: donation-id, delivery-id: delivery-id }
      {
        meals-allocated: meal-count,
        allocation-timestamp: burn-block-height
      }
    )
    
    ;; Update donation balance
    (let
      (
        (new-balance (- (get remaining-balance donation-data) cost))
      )
      (map-set donations donation-id (merge donation-data {
        remaining-balance: new-balance,
        fully-allocated: (is-eq new-balance u0)
      }))
    )
    
    (ok true)
  )
)

;; Administrative: Set Meal Cost
(define-public (set-meal-cost (new-cost uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-cost u0) err-invalid-amount)
    (var-set meal-cost-micro-stx new-cost)
    (ok true)
  )
)

;; Read-Only Functions

;; Get School Information
(define-read-only (get-school-info (school principal))
  (ok (map-get? schools school))
)

;; Get Donation Details
(define-read-only (get-donation-details (donation-id uint))
  (ok (map-get? donations donation-id))
)

;; Get Delivery Record
(define-read-only (get-delivery-record (delivery-id uint))
  (ok (map-get? deliveries delivery-id))
)

;; Get Donor Statistics
(define-read-only (get-donor-stats (donor principal))
  (ok (map-get? donor-stats donor))
)

;; Get School Metrics
(define-read-only (get-school-metrics (school principal))
  (ok (map-get? school-metrics school))
)

;; Get Meal Cost
(define-read-only (get-meal-cost)
  (ok (var-get meal-cost-micro-stx))
)

;; Get Platform Statistics
(define-read-only (get-platform-stats)
  (ok {
    total-schools: (var-get total-schools),
    total-donations: (var-get total-donations),
    total-deliveries: (var-get total-deliveries),
    total-raised: (var-get platform-total-raised),
    total-meals: (var-get platform-total-meals)
  })
)

;; Calculate Meals from Amount
(define-read-only (calculate-meal-estimate (amount uint))
  (ok (calculate-meals-from-stx amount))
)

;; Get Allocation Details
(define-read-only (get-allocation-info (donation-id uint) (delivery-id uint))
  (ok (map-get? meal-allocations { donation-id: donation-id, delivery-id: delivery-id }))
)

;; Verify Delivery Exists
(define-read-only (verify-delivery-exists (delivery-id uint))
  (ok (is-some (map-get? deliveries delivery-id)))
)

;; Get School by ID
(define-read-only (get-school-by-id (school-id uint))
  (ok (map-get? school-ids school-id))
)

;; Check if School is Active
(define-read-only (is-school-active (school principal))
  (match (map-get? schools school)
    school-data (ok (get is-active school-data))
    err-not-found
  )
)

;; Get Donor Impact Summary
(define-read-only (get-donor-impact (donor principal))
  (let
    (
      (stats (map-get? donor-stats donor))
    )
    (if (is-some stats)
      (ok {
        total-donated: (get total-donated (unwrap-panic stats)),
        meals-funded: (get total-meals-funded (unwrap-panic stats)),
        donations: (get donation-count (unwrap-panic stats))
      })
      (ok { total-donated: u0, meals-funded: u0, donations: u0 })
    )
  )
)

;; Get Contract Owner
(define-read-only (get-contract-owner)
  (ok contract-owner)
)

;; Calculate Required Donation for Meal Target
(define-read-only (calculate-donation-for-meals (target-meals uint))
  (ok (calculate-cost-for-meals target-meals))
)

;; title: meal-donation-system
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

