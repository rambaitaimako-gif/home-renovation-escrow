;; Home Renovation Escrow Contract
;; Manages escrow payments between homeowners and contractors for renovation projects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-amount (err u103))
(define-constant err-insufficient-funds (err u104))
(define-constant err-invalid-state (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-milestone-not-found (err u107))
(define-constant err-invalid-milestone (err u108))
(define-constant err-payment-failed (err u109))
(define-constant err-already-verified (err u110))
(define-constant err-already-paid (err u111))
(define-constant err-project-not-active (err u112))
(define-constant err-milestone-not-complete (err u113))
(define-constant err-cannot-cancel (err u114))

;; Project status constants
(define-constant status-created u1)
(define-constant status-active u2)
(define-constant status-disputed u3)
(define-constant status-completed u4)
(define-constant status-cancelled u5)

;; Milestone status constants
(define-constant milestone-pending u1)
(define-constant milestone-in-progress u2)
(define-constant milestone-submitted u3)
(define-constant milestone-verified u4)
(define-constant milestone-paid u5)
(define-constant milestone-disputed u6)

;; Data Variables
(define-data-var project-nonce uint u0)
(define-data-var milestone-nonce uint u0)

;; Data Maps
(define-map projects
  uint
  {
    homeowner: principal,
    contractor: (optional principal),
    title: (string-ascii 100),
    description: (string-ascii 500),
    total-budget: uint,
    escrowed-amount: uint,
    paid-amount: uint,
    status: uint,
    created-at: uint,
    updated-at: uint
  }
)

(define-map milestones
  uint
  {
    project-id: uint,
    title: (string-ascii 100),
    description: (string-ascii 300),
    payment-amount: uint,
    status: uint,
    sequence: uint,
    submitted-at: (optional uint),
    verified-at: (optional uint),
    paid-at: (optional uint)
  }
)

(define-map project-milestones
  uint
  (list 20 uint)
)

(define-map user-projects
  principal
  (list 50 uint)
)

(define-map disputes
  uint
  {
    project-id: uint,
    milestone-id: (optional uint),
    raised-by: principal,
    reason: (string-ascii 500),
    resolved: bool,
    resolution: (optional (string-ascii 500)),
    created-at: uint
  }
)

(define-map payment-history
  uint
  {
    project-id: uint,
    milestone-id: uint,
    amount: uint,
    recipient: principal,
    timestamp: uint
  }
)

(define-data-var dispute-nonce uint u0)
(define-data-var payment-nonce uint u0)

;; Private Functions

(define-private (add-project-to-user (user principal) (project-id uint))
  (let
    (
      (current-projects (default-to (list) (map-get? user-projects user)))
    )
    (map-set user-projects user (unwrap-panic (as-max-len? (append current-projects project-id) u50)))
  )
)

(define-private (add-milestone-to-project (project-id uint) (milestone-id uint))
  (let
    (
      (current-milestones (default-to (list) (map-get? project-milestones project-id)))
    )
    (map-set project-milestones project-id (unwrap-panic (as-max-len? (append current-milestones milestone-id) u20)))
  )
)

(define-private (record-payment (project-id uint) (milestone-id uint) (amount uint) (recipient principal))
  (let
    (
      (payment-id (+ (var-get payment-nonce) u1))
    )
    (map-set payment-history payment-id {
      project-id: project-id,
      milestone-id: milestone-id,
      amount: amount,
      recipient: recipient,
      timestamp: stacks-block-height
    })
    (var-set payment-nonce payment-id)
    (ok payment-id)
  )
)

;; Public Functions

(define-public (create-project (title (string-ascii 100)) (description (string-ascii 500)) (total-budget uint))
  (let
    (
      (project-id (+ (var-get project-nonce) u1))
    )
    (asserts! (> total-budget u0) err-invalid-amount)
    (map-set projects project-id {
      homeowner: tx-sender,
      contractor: none,
      title: title,
      description: description,
      total-budget: total-budget,
      escrowed-amount: u0,
      paid-amount: u0,
      status: status-created,
      created-at: stacks-block-height,
      updated-at: stacks-block-height
    })
    (add-project-to-user tx-sender project-id)
    (var-set project-nonce project-id)
    (ok project-id)
  )
)

(define-public (add-milestone 
  (project-id uint) 
  (title (string-ascii 100)) 
  (description (string-ascii 300)) 
  (payment-amount uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
      (milestone-id (+ (var-get milestone-nonce) u1))
      (current-milestones (default-to (list) (map-get? project-milestones project-id)))
      (sequence (+ (len current-milestones) u1))
    )
    (asserts! (is-eq (get homeowner project) tx-sender) err-unauthorized)
    (asserts! (> payment-amount u0) err-invalid-amount)
    (asserts! (or (is-eq (get status project) status-created) 
                  (is-eq (get status project) status-active)) err-invalid-state)
    
    (map-set milestones milestone-id {
      project-id: project-id,
      title: title,
      description: description,
      payment-amount: payment-amount,
      status: milestone-pending,
      sequence: sequence,
      submitted-at: none,
      verified-at: none,
      paid-at: none
    })
    (add-milestone-to-project project-id milestone-id)
    (var-set milestone-nonce milestone-id)
    (ok milestone-id)
  )
)

(define-public (assign-contractor (project-id uint) (contractor principal))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
    )
    (asserts! (is-eq (get homeowner project) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status project) status-created) err-invalid-state)
    
    (map-set projects project-id (merge project {
      contractor: (some contractor),
      status: status-active,
      updated-at: stacks-block-height
    }))
    (add-project-to-user contractor project-id)
    (ok true)
  )
)

(define-public (deposit-funds (project-id uint) (amount uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
    )
    (asserts! (is-eq (get homeowner project) tx-sender) err-unauthorized)
    (asserts! (> amount u0) err-invalid-amount)
    (asserts! (or (is-eq (get status project) status-created)
                  (is-eq (get status project) status-active)) err-invalid-state)
    
    (try! (stx-transfer? amount tx-sender (as-contract tx-sender)))
    
    (map-set projects project-id (merge project {
      escrowed-amount: (+ (get escrowed-amount project) amount),
      updated-at: stacks-block-height
    }))
    (ok true)
  )
)

(define-public (mark-milestone-complete (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) err-milestone-not-found))
      (project (unwrap! (map-get? projects (get project-id milestone)) err-not-found))
    )
    (asserts! (is-eq (some tx-sender) (get contractor project)) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-project-not-active)
    (asserts! (is-eq (get status milestone) milestone-pending) err-invalid-state)
    
    (map-set milestones milestone-id (merge milestone {
      status: milestone-submitted,
      submitted-at: (some stacks-block-height)
    }))
    (ok true)
  )
)

(define-public (verify-milestone (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) err-milestone-not-found))
      (project (unwrap! (map-get? projects (get project-id milestone)) err-not-found))
    )
    (asserts! (is-eq (get homeowner project) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status milestone) milestone-submitted) err-milestone-not-complete)
    
    (map-set milestones milestone-id (merge milestone {
      status: milestone-verified,
      verified-at: (some stacks-block-height)
    }))
    (ok true)
  )
)

(define-public (withdraw-payment (milestone-id uint))
  (let
    (
      (milestone (unwrap! (map-get? milestones milestone-id) err-milestone-not-found))
      (project (unwrap! (map-get? projects (get project-id milestone)) err-not-found))
      (payment-amount (get payment-amount milestone))
    )
    (asserts! (is-eq (some tx-sender) (get contractor project)) err-unauthorized)
    (asserts! (is-eq (get status milestone) milestone-verified) err-invalid-state)
    (asserts! (>= (get escrowed-amount project) payment-amount) err-insufficient-funds)
    
    (try! (as-contract (stx-transfer? payment-amount tx-sender (unwrap-panic (get contractor project)))))
    
    (map-set milestones milestone-id (merge milestone {
      status: milestone-paid,
      paid-at: (some stacks-block-height)
    }))
    
    (map-set projects (get project-id milestone) (merge project {
      escrowed-amount: (- (get escrowed-amount project) payment-amount),
      paid-amount: (+ (get paid-amount project) payment-amount),
      updated-at: stacks-block-height
    }))
    
    (unwrap-panic (record-payment (get project-id milestone) milestone-id payment-amount tx-sender))
    (ok true)
  )
)

(define-public (initiate-dispute (project-id uint) (milestone-id (optional uint)) (reason (string-ascii 500)))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
      (dispute-id (+ (var-get dispute-nonce) u1))
    )
    (asserts! (or (is-eq (get homeowner project) tx-sender)
                  (is-eq (some tx-sender) (get contractor project))) err-unauthorized)
    
    (map-set disputes dispute-id {
      project-id: project-id,
      milestone-id: milestone-id,
      raised-by: tx-sender,
      reason: reason,
      resolved: false,
      resolution: none,
      created-at: stacks-block-height
    })
    
    (map-set projects project-id (merge project {
      status: status-disputed,
      updated-at: stacks-block-height
    }))
    
    (var-set dispute-nonce dispute-id)
    (ok dispute-id)
  )
)

(define-public (resolve-dispute (dispute-id uint) (resolution (string-ascii 500)) (refund-homeowner bool))
  (let
    (
      (dispute (unwrap! (map-get? disputes dispute-id) err-not-found))
      (project (unwrap! (map-get? projects (get project-id dispute)) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (not (get resolved dispute)) err-invalid-state)
    
    (map-set disputes dispute-id (merge dispute {
      resolved: true,
      resolution: (some resolution)
    }))
    
    (if refund-homeowner
      (begin
        (if (> (get escrowed-amount project) u0)
          (try! (as-contract (stx-transfer? (get escrowed-amount project) tx-sender (get homeowner project))))
          true
        )
        (map-set projects (get project-id dispute) (merge project {
          status: status-cancelled,
          escrowed-amount: u0,
          updated-at: stacks-block-height
        }))
      )
      (map-set projects (get project-id dispute) (merge project {
        status: status-active,
        updated-at: stacks-block-height
      }))
    )
    (ok true)
  )
)

(define-public (cancel-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
    )
    (asserts! (is-eq (get homeowner project) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status project) status-created) err-cannot-cancel)
    
    (if (> (get escrowed-amount project) u0)
      (try! (as-contract (stx-transfer? (get escrowed-amount project) tx-sender (get homeowner project))))
      true
    )
    
    (map-set projects project-id (merge project {
      status: status-cancelled,
      escrowed-amount: u0,
      updated-at: stacks-block-height
    }))
    (ok true)
  )
)

(define-public (complete-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects project-id) err-not-found))
    )
    (asserts! (is-eq (get homeowner project) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status project) status-active) err-invalid-state)
    
    (map-set projects project-id (merge project {
      status: status-completed,
      updated-at: stacks-block-height
    }))
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-project (project-id uint))
  (ok (map-get? projects project-id))
)

(define-read-only (get-milestone (milestone-id uint))
  (ok (map-get? milestones milestone-id))
)

(define-read-only (get-project-milestones (project-id uint))
  (ok (map-get? project-milestones project-id))
)

(define-read-only (get-user-projects (user principal))
  (ok (map-get? user-projects user))
)

(define-read-only (get-dispute (dispute-id uint))
  (ok (map-get? disputes dispute-id))
)

(define-read-only (get-payment (payment-id uint))
  (ok (map-get? payment-history payment-id))
)

(define-read-only (get-escrow-balance (project-id uint))
  (match (map-get? projects project-id)
    project (ok (get escrowed-amount project))
    err-not-found
  )
)

(define-read-only (get-project-status (project-id uint))
  (match (map-get? projects project-id)
    project (ok (get status project))
    err-not-found
  )
)

(define-read-only (get-milestone-status (milestone-id uint))
  (match (map-get? milestones milestone-id)
    milestone (ok (get status milestone))
    err-not-found
  )
)

(define-read-only (get-project-count)
  (ok (var-get project-nonce))
)

(define-read-only (get-milestone-count)
  (ok (var-get milestone-nonce))
)

(define-read-only (get-total-paid (project-id uint))
  (match (map-get? projects project-id)
    project (ok (get paid-amount project))
    err-not-found
  )
)

;; title: renovation-escrow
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

