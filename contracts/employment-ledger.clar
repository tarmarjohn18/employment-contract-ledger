;; Employment Contract Ledger
;; A blockchain-backed system for managing immutable employment contracts

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-signed (err u103))
(define-constant err-not-signed (err u104))
(define-constant err-invalid-status (err u105))
(define-constant err-already-exists (err u106))
(define-constant err-invalid-dates (err u107))
(define-constant err-invalid-compensation (err u108))
(define-constant err-amendment-pending (err u109))
(define-constant err-no-amendment (err u110))
(define-constant err-invalid-termination (err u111))

;; Contract status codes
(define-constant status-draft u1)
(define-constant status-active u2)
(define-constant status-completed u3)
(define-constant status-terminated u4)
(define-constant status-amendment-pending u5)

;; Termination reason codes
(define-constant termination-mutual u1)
(define-constant termination-employer u2)
(define-constant termination-worker u3)
(define-constant termination-breach u4)
(define-constant termination-expiry u5)

;; Data Variables
(define-data-var contract-nonce uint u0)

;; Data Maps
(define-map contracts
  uint
  {
    employer: principal,
    worker: principal,
    position-title: (string-ascii 100),
    position-description: (string-utf8 500),
    compensation-amount: uint,
    compensation-frequency: (string-ascii 20),
    bonus-amount: uint,
    start-date: uint,
    end-date: uint,
    probation-period-days: uint,
    notice-period-days: uint,
    status: uint,
    created-at: uint,
    worker-signed-at: uint,
    activated-at: uint,
    terminated-at: uint,
    termination-reason: uint,
    termination-note: (string-utf8 200)
  }
)

(define-map worker-contracts
  principal
  (list 100 uint)
)

(define-map employer-contracts
  principal
  (list 100 uint)
)

(define-map contract-amendments
  uint
  {
    proposed-by: principal,
    amendment-type: (string-ascii 50),
    amendment-details: (string-utf8 500),
    new-compensation: uint,
    new-end-date: uint,
    proposed-at: uint,
    requires-approval: bool
  }
)

(define-map contract-signatures
  uint
  {
    employer-signed: bool,
    worker-signed: bool,
    employer-signature-hash: (buff 32),
    worker-signature-hash: (buff 32)
  }
)

;; Private Functions
(define-private (add-to-worker-contracts (worker principal) (contract-id uint))
  (let
    (
      (current-contracts (default-to (list) (map-get? worker-contracts worker)))
    )
    (map-set worker-contracts worker (unwrap-panic (as-max-len? (append current-contracts contract-id) u100)))
  )
)

(define-private (add-to-employer-contracts (employer principal) (contract-id uint))
  (let
    (
      (current-contracts (default-to (list) (map-get? employer-contracts employer)))
    )
    (map-set employer-contracts employer (unwrap-panic (as-max-len? (append current-contracts contract-id) u100)))
  )
)

(define-private (is-contract-party (contract-id uint) (caller principal))
  (match (map-get? contracts contract-id)
    contract-data
      (or 
        (is-eq caller (get employer contract-data))
        (is-eq caller (get worker contract-data))
      )
    false
  )
)

(define-private (is-employer (contract-id uint) (caller principal))
  (match (map-get? contracts contract-id)
    contract-data (is-eq caller (get employer contract-data))
    false
  )
)

(define-private (is-worker (contract-id uint) (caller principal))
  (match (map-get? contracts contract-id)
    contract-data (is-eq caller (get worker contract-data))
    false
  )
)

;; Public Functions

;; Create a new employment contract
(define-public (create-contract
  (worker principal)
  (position-title (string-ascii 100))
  (position-description (string-utf8 500))
  (compensation-amount uint)
  (compensation-frequency (string-ascii 20))
  (bonus-amount uint)
  (start-date uint)
  (end-date uint)
  (probation-period-days uint)
  (notice-period-days uint)
  )
  (let
    (
      (contract-id (+ (var-get contract-nonce) u1))
      (employer tx-sender)
    )
    ;; Validate inputs
    (asserts! (> compensation-amount u0) err-invalid-compensation)
    (asserts! (>= end-date start-date) err-invalid-dates)
    (asserts! (not (is-eq employer worker)) err-unauthorized)
    
    ;; Create contract
    (map-set contracts contract-id
      {
        employer: employer,
        worker: worker,
        position-title: position-title,
        position-description: position-description,
        compensation-amount: compensation-amount,
        compensation-frequency: compensation-frequency,
        bonus-amount: bonus-amount,
        start-date: start-date,
        end-date: end-date,
        probation-period-days: probation-period-days,
        notice-period-days: notice-period-days,
        status: status-draft,
        created-at: stacks-block-height,
        worker-signed-at: u0,
        activated-at: u0,
        terminated-at: u0,
        termination-reason: u0,
        termination-note: u""
      }
    )
    
    ;; Initialize signatures
    (map-set contract-signatures contract-id
      {
        employer-signed: true,
        worker-signed: false,
        employer-signature-hash: (sha256 (unwrap-panic (to-consensus-buff? tx-sender))),
        worker-signature-hash: 0x0000000000000000000000000000000000000000000000000000000000000000
      }
    )
    
    ;; Add to tracking lists
    (add-to-employer-contracts employer contract-id)
    (add-to-worker-contracts worker contract-id)
    
    ;; Increment nonce
    (var-set contract-nonce contract-id)
    
    (ok contract-id)
  )
)

;; Worker signs the contract
(define-public (sign-contract (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
      (signature-data (unwrap! (map-get? contract-signatures contract-id) err-not-found))
    )
    ;; Validate
    (asserts! (is-eq tx-sender (get worker contract-data)) err-unauthorized)
    (asserts! (is-eq (get status contract-data) status-draft) err-invalid-status)
    (asserts! (not (get worker-signed signature-data)) err-already-signed)
    
    ;; Update signature
    (map-set contract-signatures contract-id
      (merge signature-data {
        worker-signed: true,
        worker-signature-hash: (sha256 (unwrap-panic (to-consensus-buff? tx-sender)))
      })
    )
    
    ;; Update contract status to active
    (map-set contracts contract-id
      (merge contract-data {
        status: status-active,
        worker-signed-at: stacks-block-height,
        activated-at: stacks-block-height
      })
    )
    
    (ok true)
  )
)

;; Propose an amendment to the contract
(define-public (propose-amendment
  (contract-id uint)
  (amendment-type (string-ascii 50))
  (amendment-details (string-utf8 500))
  (new-compensation uint)
  (new-end-date uint)
  )
  (let
    (
      (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    )
    ;; Validate
    (asserts! (is-contract-party contract-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status contract-data) status-active) err-invalid-status)
    
    ;; Create amendment proposal
    (map-set contract-amendments contract-id
      {
        proposed-by: tx-sender,
        amendment-type: amendment-type,
        amendment-details: amendment-details,
        new-compensation: new-compensation,
        new-end-date: new-end-date,
        proposed-at: stacks-block-height,
        requires-approval: true
      }
    )
    
    ;; Update contract status
    (map-set contracts contract-id
      (merge contract-data {
        status: status-amendment-pending
      })
    )
    
    (ok true)
  )
)

;; Approve a proposed amendment
(define-public (approve-amendment (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
      (amendment-data (unwrap! (map-get? contract-amendments contract-id) err-no-amendment))
    )
    ;; Validate
    (asserts! (is-contract-party contract-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq tx-sender (get proposed-by amendment-data))) err-unauthorized)
    (asserts! (is-eq (get status contract-data) status-amendment-pending) err-invalid-status)
    
    ;; Apply amendment
    (map-set contracts contract-id
      (merge contract-data {
        compensation-amount: (get new-compensation amendment-data),
        end-date: (get new-end-date amendment-data),
        status: status-active
      })
    )
    
    ;; Clear amendment
    (map-delete contract-amendments contract-id)
    
    (ok true)
  )
)

;; Reject a proposed amendment
(define-public (reject-amendment (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
      (amendment-data (unwrap! (map-get? contract-amendments contract-id) err-no-amendment))
    )
    ;; Validate
    (asserts! (is-contract-party contract-id tx-sender) err-unauthorized)
    (asserts! (not (is-eq tx-sender (get proposed-by amendment-data))) err-unauthorized)
    (asserts! (is-eq (get status contract-data) status-amendment-pending) err-invalid-status)
    
    ;; Revert status and clear amendment
    (map-set contracts contract-id
      (merge contract-data {
        status: status-active
      })
    )
    
    (map-delete contract-amendments contract-id)
    
    (ok true)
  )
)

;; Terminate the contract
(define-public (terminate-contract
  (contract-id uint)
  (reason uint)
  (note (string-utf8 200))
  )
  (let
    (
      (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    )
    ;; Validate
    (asserts! (is-contract-party contract-id tx-sender) err-unauthorized)
    (asserts! (or
      (is-eq (get status contract-data) status-active)
      (is-eq (get status contract-data) status-amendment-pending)
    ) err-invalid-status)
    (asserts! (and (>= reason termination-mutual) (<= reason termination-expiry)) err-invalid-termination)
    
    ;; Terminate contract
    (map-set contracts contract-id
      (merge contract-data {
        status: status-terminated,
        terminated-at: stacks-block-height,
        termination-reason: reason,
        termination-note: note
      })
    )
    
    ;; Clear any pending amendments
    (map-delete contract-amendments contract-id)
    
    (ok true)
  )
)

;; Mark contract as completed (normal expiry)
(define-public (complete-contract (contract-id uint))
  (let
    (
      (contract-data (unwrap! (map-get? contracts contract-id) err-not-found))
    )
    ;; Validate
    (asserts! (is-contract-party contract-id tx-sender) err-unauthorized)
    (asserts! (is-eq (get status contract-data) status-active) err-invalid-status)
    (asserts! (>= stacks-block-height (get end-date contract-data)) err-invalid-status)
    
    ;; Complete contract
    (map-set contracts contract-id
      (merge contract-data {
        status: status-completed,
        terminated-at: stacks-block-height,
        termination-reason: termination-expiry,
        termination-note: u"Contract term completed successfully"
      })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get contract details
(define-read-only (get-contract (contract-id uint))
  (ok (map-get? contracts contract-id))
)

;; Get contract signatures
(define-read-only (get-contract-signatures (contract-id uint))
  (ok (map-get? contract-signatures contract-id))
)

;; Get pending amendment
(define-read-only (get-pending-amendment (contract-id uint))
  (ok (map-get? contract-amendments contract-id))
)

;; Get all contracts for a worker
(define-read-only (get-worker-contracts (worker principal))
  (ok (default-to (list) (map-get? worker-contracts worker)))
)

;; Get all contracts for an employer
(define-read-only (get-employer-contracts (employer principal))
  (ok (default-to (list) (map-get? employer-contracts employer)))
)

;; Verify current employment status
(define-read-only (verify-employment (worker principal) (employer principal))
  (let
    (
      (worker-contract-list (default-to (list) (map-get? worker-contracts worker)))
    )
    (ok (fold check-active-employment worker-contract-list false))
  )
)

(define-private (check-active-employment (contract-id uint) (found bool))
  (if found
    true
    (match (map-get? contracts contract-id)
      contract-data
        (and
          (is-eq (get status contract-data) status-active)
          (<= (get start-date contract-data) stacks-block-height)
        )
      false
    )
  )
)

;; Check if contract is active
(define-read-only (is-contract-active (contract-id uint))
  (match (map-get? contracts contract-id)
    contract-data (ok (is-eq (get status contract-data) status-active))
    err-not-found
  )
)

;; Get contract status
(define-read-only (get-contract-status (contract-id uint))
  (match (map-get? contracts contract-id)
    contract-data (ok (get status contract-data))
    err-not-found
  )
)

;; Verify signature status
(define-read-only (check-signature-status (contract-id uint))
  (match (map-get? contract-signatures contract-id)
    signature-data
      (ok {
        fully-signed: (and (get employer-signed signature-data) (get worker-signed signature-data)),
        employer-signed: (get employer-signed signature-data),
        worker-signed: (get worker-signed signature-data)
      })
    err-not-found
  )
)

;; Get total contract count
(define-read-only (get-total-contracts)
  (ok (var-get contract-nonce))
)

;; Check if principal is contract party
(define-read-only (is-authorized-party (contract-id uint) (principal-check principal))
  (ok (is-contract-party contract-id principal-check))
)

;; Get contract compensation details
(define-read-only (get-compensation-info (contract-id uint))
  (match (map-get? contracts contract-id)
    contract-data
      (ok {
        amount: (get compensation-amount contract-data),
        frequency: (get compensation-frequency contract-data),
        bonus: (get bonus-amount contract-data)
      })
    err-not-found
  )
)

;; Get contract timeline
(define-read-only (get-contract-timeline (contract-id uint))
  (match (map-get? contracts contract-id)
    contract-data
      (ok {
        created-at: (get created-at contract-data),
        start-date: (get start-date contract-data),
        end-date: (get end-date contract-data),
        activated-at: (get activated-at contract-data),
        terminated-at: (get terminated-at contract-data)
      })
    err-not-found
  )
)

;; title: employment-ledger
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

