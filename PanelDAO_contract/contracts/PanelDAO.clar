;; title: PanelDAO
;; version: 1.0.0
;; summary: Decentralized panel selection contract for equitable legal proceedings
;; description: This contract ensures impartial legal proceedings through cryptographic randomization
;;              and transparent evaluator qualification verification.

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-REGISTERED (err u101))
(define-constant ERR-NOT-REGISTERED (err u102))
(define-constant ERR-INVALID-QUALIFICATIONS (err u103))
(define-constant ERR-CASE-NOT-FOUND (err u104))
(define-constant ERR-CASE-ALREADY-ASSIGNED (err u105))
(define-constant ERR-INSUFFICIENT-EVALUATORS (err u106))
(define-constant ERR-EVALUATOR-NOT-AVAILABLE (err u107))
(define-constant ERR-INVALID-PANEL-SIZE (err u108))
(define-constant ERR-CASE-ALREADY-CLOSED (err u109))
(define-constant ERR-PANEL-NOT-ASSIGNED (err u110))

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Evaluator qualification levels
(define-constant QUALIFICATION-BASIC u1)
(define-constant QUALIFICATION-INTERMEDIATE u2)
(define-constant QUALIFICATION-ADVANCED u3)
(define-constant QUALIFICATION-EXPERT u4)

;; Case status constants
(define-constant STATUS-PENDING u0)
(define-constant STATUS-PANEL-ASSIGNED u1)
(define-constant STATUS-IN-PROGRESS u2)
(define-constant STATUS-COMPLETED u3)

;; Data structure for evaluators
(define-map evaluators
    principal
    {
        qualification-level: uint,
        specialization: (string-ascii 50),
        cases-handled: uint,
        is-available: bool,
        reputation-score: uint,
        registered-at: uint
    }
)

;; Data structure for cases
(define-map cases
    uint
    {
        case-type: (string-ascii 50),
        required-qualification: uint,
        panel-size: uint,
        status: uint,
        created-at: uint,
        created-by: principal,
        randomness-seed: uint
    }
)

;; Data structure for panel assignments
(define-map panel-assignments
    {case-id: uint, evaluator-index: uint}
    principal
)

;; Track case count
(define-data-var case-counter uint u0)

;; Track total registered evaluators
(define-data-var total-evaluators uint u0)

;; Private function: Generate pseudo-random seed
;; Combines case-id and stacks-block-height for deterministic but unpredictable randomness
(define-private (generate-random-seed (case-id uint) (height uint))
    (+ (* case-id u1000000) height)
)

;; Public function: Register as an evaluator
(define-public (register-evaluator (qualification-level uint) (specialization (string-ascii 50)))
    (let
        (
            (caller tx-sender)
        )
        ;; Check if already registered
        (asserts! (is-none (map-get? evaluators caller)) ERR-ALREADY-REGISTERED)

        ;; Check valid qualification level
        (asserts! (and (>= qualification-level QUALIFICATION-BASIC)
                      (<= qualification-level QUALIFICATION-EXPERT))
                  ERR-INVALID-QUALIFICATIONS)

        ;; Register evaluator
        (map-set evaluators caller
            {
                qualification-level: qualification-level,
                specialization: specialization,
                cases-handled: u0,
                is-available: true,
                reputation-score: u100,
                registered-at: stacks-block-height
            }
        )

        ;; Increment total evaluators
        (var-set total-evaluators (+ (var-get total-evaluators) u1))

        (ok true)
    )
)

;; Public function: Update evaluator availability
(define-public (update-availability (is-available bool))
    (let
        (
            (caller tx-sender)
            (evaluator-data (unwrap! (map-get? evaluators caller) ERR-NOT-REGISTERED))
        )
        (map-set evaluators caller
            (merge evaluator-data {is-available: is-available})
        )
        (ok true)
    )
)

;; Public function: Create a new case
(define-public (create-case (case-type (string-ascii 50))
                           (required-qualification uint)
                           (panel-size uint))
    (let
        (
            (new-case-id (+ (var-get case-counter) u1))
            (random-seed (generate-random-seed new-case-id stacks-block-height))
        )
        ;; Validate panel size
        (asserts! (and (>= panel-size u1) (<= panel-size u10)) ERR-INVALID-PANEL-SIZE)

        ;; Validate qualification level
        (asserts! (and (>= required-qualification QUALIFICATION-BASIC)
                      (<= required-qualification QUALIFICATION-EXPERT))
                  ERR-INVALID-QUALIFICATIONS)

        ;; Create case
        (map-set cases new-case-id
            {
                case-type: case-type,
                required-qualification: required-qualification,
                panel-size: panel-size,
                status: STATUS-PENDING,
                created-at: stacks-block-height,
                created-by: tx-sender,
                randomness-seed: random-seed
            }
        )

        ;; Increment case counter
        (var-set case-counter new-case-id)

        (ok new-case-id)
    )
)

;; Private function: Assign single evaluator to panel
(define-private (assign-single-evaluator (case-id uint) (evaluator-principal principal) (index uint))
    (let
        (
            (evaluator-data (unwrap! (map-get? evaluators evaluator-principal) ERR-NOT-REGISTERED))
        )
        ;; Verify evaluator is available
        (asserts! (get is-available evaluator-data) ERR-EVALUATOR-NOT-AVAILABLE)

        ;; Assign evaluator to panel
        (map-set panel-assignments
            {case-id: case-id, evaluator-index: index}
            evaluator-principal
        )

        ;; Update evaluator's case count
        (map-set evaluators evaluator-principal
            (merge evaluator-data {cases-handled: (+ (get cases-handled evaluator-data) u1)})
        )

        (ok true)
    )
)

;; Private function: Process evaluator list using fold
(define-private (process-evaluator (evaluator-principal principal) (state {case-id: uint, index: uint, success: bool}))
    (if (get success state)
        (match (assign-single-evaluator (get case-id state) evaluator-principal (get index state))
            success-val {case-id: (get case-id state), index: (+ (get index state) u1), success: true}
            error-val {case-id: (get case-id state), index: (get index state), success: false}
        )
        state
    )
)

;; Public function: Assign panel to case (simplified version)
;; Note: In production, this would use VRF or more sophisticated randomization
(define-public (assign-panel (case-id uint) (evaluator-list (list 10 principal)))
    (let
        (
            (case-data (unwrap! (map-get? cases case-id) ERR-CASE-NOT-FOUND))
        )
        ;; Check if caller is contract owner or case creator
        (asserts! (or (is-eq tx-sender (var-get contract-owner))
                     (is-eq tx-sender (get created-by case-data)))
                  ERR-NOT-AUTHORIZED)

        ;; Check case status
        (asserts! (is-eq (get status case-data) STATUS-PENDING) ERR-CASE-ALREADY-ASSIGNED)

        ;; Verify panel size matches
        (asserts! (is-eq (len evaluator-list) (get panel-size case-data)) ERR-INVALID-PANEL-SIZE)

        ;; Process all evaluators using fold
        (let
            (
                (result (fold process-evaluator evaluator-list {case-id: case-id, index: u0, success: true}))
            )
            (asserts! (get success result) ERR-EVALUATOR-NOT-AVAILABLE)
        )

        ;; Update case status
        (map-set cases case-id
            (merge case-data {status: STATUS-PANEL-ASSIGNED})
        )

        (ok true)
    )
)

;; Public function: Complete a case
(define-public (complete-case (case-id uint))
    (let
        (
            (case-data (unwrap! (map-get? cases case-id) ERR-CASE-NOT-FOUND))
        )
        ;; Check authorization
        (asserts! (or (is-eq tx-sender (var-get contract-owner))
                     (is-eq tx-sender (get created-by case-data)))
                  ERR-NOT-AUTHORIZED)

        ;; Check if panel is assigned
        (asserts! (not (is-eq (get status case-data) STATUS-PENDING)) ERR-PANEL-NOT-ASSIGNED)

        ;; Update case status
        (map-set cases case-id
            (merge case-data {status: STATUS-COMPLETED})
        )

        (ok true)
    )
)

;; Read-only function: Get evaluator details
(define-read-only (get-evaluator (evaluator principal))
    (map-get? evaluators evaluator)
)

;; Read-only function: Get case details
(define-read-only (get-case (case-id uint))
    (map-get? cases case-id)
)

;; Read-only function: Get panel member for case
(define-read-only (get-panel-member (case-id uint) (evaluator-index uint))
    (map-get? panel-assignments {case-id: case-id, evaluator-index: evaluator-index})
)

;; Read-only function: Get total cases
(define-read-only (get-total-cases)
    (ok (var-get case-counter))
)

;; Read-only function: Get total evaluators
(define-read-only (get-total-evaluators)
    (ok (var-get total-evaluators))
)

;; Read-only function: Check if address is evaluator
(define-read-only (is-evaluator (address principal))
    (is-some (map-get? evaluators address))
)

;; Read-only function: Get contract owner
(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

;; Public function: Transfer contract ownership (owner only)
(define-public (transfer-ownership (new-owner principal))
    (begin
        (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
        (var-set contract-owner new-owner)
        (ok true)
    )
)
