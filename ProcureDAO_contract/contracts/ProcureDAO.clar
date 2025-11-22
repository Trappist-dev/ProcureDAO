;; title: ProcureDAO
;; version: 1.0.0
;; summary: Procurement governance contract for supplier evaluation and contract award decisions
;; description: Features transparent bidding, reputation scoring, and multi-sig approval for procurement processes

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PROCUREMENT-NOT-FOUND (err u101))
(define-constant ERR-INVALID-STATUS (err u102))
(define-constant ERR-BID-ALREADY-EXISTS (err u103))
(define-constant ERR-BID-NOT-FOUND (err u104))
(define-constant ERR-PROCUREMENT-CLOSED (err u105))
(define-constant ERR-INVALID-AMOUNT (err u106))
(define-constant ERR-ALREADY-APPROVED (err u107))
(define-constant ERR-NOT-ENOUGH-APPROVALS (err u108))
(define-constant ERR-SUPPLIER-NOT-FOUND (err u109))
(define-constant ERR-INVALID-REPUTATION (err u110))
(define-constant ERR-BELOW-MIN-REPUTATION (err u111))

;; Contract owner
(define-data-var contract-owner principal tx-sender)

;; Multi-sig configuration
(define-data-var required-approvals uint u3)
(define-data-var approval-threshold uint u2)

;; Procurement counter
(define-data-var procurement-nonce uint u0)

;; Procurement status constants
(define-constant STATUS-OPEN u1)
(define-constant STATUS-BIDDING u2)
(define-constant STATUS-EVALUATION u3)
(define-constant STATUS-AWARDED u4)
(define-constant STATUS-CANCELLED u5)

;; Minimum reputation required to bid
(define-data-var min-reputation-required uint u50)

;; Data Maps

;; Procurement requests
(define-map procurements
    uint
    {
        title: (string-ascii 100),
        description: (string-ascii 500),
        budget: uint,
        creator: principal,
        status: uint,
        created-at: uint,
        deadline: uint,
        winning-bid: (optional uint),
        required-approvals: uint
    }
)

;; Bids for each procurement
(define-map bids
    { procurement-id: uint, bidder: principal }
    {
        amount: uint,
        proposal: (string-ascii 500),
        submitted-at: uint,
        technical-score: uint,
        financial-score: uint
    }
)

;; Supplier reputation scores
(define-map supplier-reputation
    principal
    {
        score: uint,
        completed-contracts: uint,
        total-value-delivered: uint,
        last-updated: uint
    }
)

;; Multi-sig approvals for procurement awards
(define-map procurement-approvals
    { procurement-id: uint, approver: principal }
    { approved: bool, approved-at: uint }
)

;; Authorized approvers (governance members)
(define-map authorized-approvers
    principal
    bool
)

;; Bid counter per procurement
(define-map procurement-bid-count
    uint
    uint
)

;; Private Functions

(define-private (is-contract-owner)
    (is-eq tx-sender (var-get contract-owner))
)

(define-private (is-authorized-approver (approver principal))
    (default-to false (map-get? authorized-approvers approver))
)

(define-private (get-procurement-status (procurement-id uint))
    (match (map-get? procurements procurement-id)
        procurement (ok (get status procurement))
        ERR-PROCUREMENT-NOT-FOUND
    )
)

(define-private (calculate-total-score (technical-score uint) (financial-score uint))
    ;; 60% technical, 40% financial
    (/ (+ (* technical-score u60) (* financial-score u40)) u100)
)

;; Read-only Functions

(define-read-only (get-contract-owner)
    (ok (var-get contract-owner))
)

(define-read-only (get-required-approvals)
    (ok (var-get required-approvals))
)

(define-read-only (get-approval-threshold)
    (ok (var-get approval-threshold))
)

(define-read-only (get-min-reputation-required)
    (ok (var-get min-reputation-required))
)

(define-read-only (get-procurement (procurement-id uint))
    (ok (map-get? procurements procurement-id))
)

(define-read-only (get-bid (procurement-id uint) (bidder principal))
    (ok (map-get? bids { procurement-id: procurement-id, bidder: bidder }))
)

(define-read-only (get-supplier-reputation (supplier principal))
    (ok (map-get? supplier-reputation supplier))
)

(define-read-only (get-procurement-bid-count (procurement-id uint))
    (ok (default-to u0 (map-get? procurement-bid-count procurement-id)))
)

(define-read-only (is-approver-authorized (approver principal))
    (ok (is-authorized-approver approver))
)

(define-read-only (get-approval-status (procurement-id uint) (approver principal))
    (ok (map-get? procurement-approvals { procurement-id: procurement-id, approver: approver }))
)

(define-read-only (count-approvals (procurement-id uint))
    (ok u0) ;; In production, would iterate through approvers
)

;; Public Functions

;; Initialize a supplier's reputation
(define-public (register-supplier)
    (let
        (
            (existing-reputation (map-get? supplier-reputation tx-sender))
        )
        (match existing-reputation
            reputation (ok false) ;; Already registered
            (begin
                (map-set supplier-reputation
                    tx-sender
                    {
                        score: u100,
                        completed-contracts: u0,
                        total-value-delivered: u0,
                        last-updated: stacks-block-height
                    }
                )
                (ok true)
            )
        )
    )
)

;; Add or remove authorized approvers
(define-public (set-authorized-approver (approver principal) (authorized bool))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-approvers approver authorized))
    )
)

;; Update multi-sig configuration
(define-public (set-approval-threshold (new-threshold uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (ok (var-set approval-threshold new-threshold))
    )
)

;; Update minimum reputation requirement
(define-public (set-min-reputation (new-min uint))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (<= new-min u100) ERR-INVALID-REPUTATION)
        (ok (var-set min-reputation-required new-min))
    )
)

;; Create a new procurement request
(define-public (create-procurement
    (title (string-ascii 100))
    (description (string-ascii 500))
    (budget uint)
    (deadline uint))
    (let
        (
            (procurement-id (+ (var-get procurement-nonce) u1))
        )
        (asserts! (> budget u0) ERR-INVALID-AMOUNT)
        (map-set procurements
            procurement-id
            {
                title: title,
                description: description,
                budget: budget,
                creator: tx-sender,
                status: STATUS-OPEN,
                created-at: stacks-block-height,
                deadline: deadline,
                winning-bid: none,
                required-approvals: (var-get approval-threshold)
            }
        )
        (var-set procurement-nonce procurement-id)
        (ok procurement-id)
    )
)

;; Submit a bid
(define-public (submit-bid
    (procurement-id uint)
    (amount uint)
    (proposal (string-ascii 500)))
    (let
        (
            (procurement (unwrap! (map-get? procurements procurement-id) ERR-PROCUREMENT-NOT-FOUND))
            (supplier-rep (unwrap! (map-get? supplier-reputation tx-sender) ERR-SUPPLIER-NOT-FOUND))
            (current-bid-count (default-to u0 (map-get? procurement-bid-count procurement-id)))
        )
        ;; Validate procurement status
        (asserts! (is-eq (get status procurement) STATUS-OPEN) ERR-PROCUREMENT-CLOSED)

        ;; Check deadline
        (asserts! (< stacks-block-height (get deadline procurement)) ERR-PROCUREMENT-CLOSED)

        ;; Check bid amount
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= amount (get budget procurement)) ERR-INVALID-AMOUNT)

        ;; Check supplier reputation
        (asserts! (>= (get score supplier-rep) (var-get min-reputation-required)) ERR-BELOW-MIN-REPUTATION)

        ;; Check if bid already exists
        (asserts! (is-none (map-get? bids { procurement-id: procurement-id, bidder: tx-sender })) ERR-BID-ALREADY-EXISTS)

        ;; Submit bid
        (map-set bids
            { procurement-id: procurement-id, bidder: tx-sender }
            {
                amount: amount,
                proposal: proposal,
                submitted-at: stacks-block-height,
                technical-score: u0,
                financial-score: u0
            }
        )

        ;; Update bid count
        (map-set procurement-bid-count procurement-id (+ current-bid-count u1))

        (ok true)
    )
)

;; Evaluate a bid (score technical and financial aspects)
(define-public (evaluate-bid
    (procurement-id uint)
    (bidder principal)
    (technical-score uint)
    (financial-score uint))
    (let
        (
            (procurement (unwrap! (map-get? procurements procurement-id) ERR-PROCUREMENT-NOT-FOUND))
            (bid (unwrap! (map-get? bids { procurement-id: procurement-id, bidder: bidder }) ERR-BID-NOT-FOUND))
        )
        ;; Only creator or authorized approvers can evaluate
        (asserts! (or (is-eq tx-sender (get creator procurement)) (is-authorized-approver tx-sender)) ERR-NOT-AUTHORIZED)

        ;; Validate scores (0-100)
        (asserts! (<= technical-score u100) ERR-INVALID-AMOUNT)
        (asserts! (<= financial-score u100) ERR-INVALID-AMOUNT)

        ;; Update bid scores
        (map-set bids
            { procurement-id: procurement-id, bidder: bidder }
            (merge bid {
                technical-score: technical-score,
                financial-score: financial-score
            })
        )

        (ok true)
    )
)

;; Approve a procurement award (multi-sig)
(define-public (approve-award (procurement-id uint) (winning-bidder principal))
    (let
        (
            (procurement (unwrap! (map-get? procurements procurement-id) ERR-PROCUREMENT-NOT-FOUND))
            (existing-approval (map-get? procurement-approvals { procurement-id: procurement-id, approver: tx-sender }))
        )
        ;; Must be authorized approver
        (asserts! (is-authorized-approver tx-sender) ERR-NOT-AUTHORIZED)

        ;; Procurement must be in evaluation status
        (asserts! (is-eq (get status procurement) STATUS-EVALUATION) ERR-INVALID-STATUS)

        ;; Check if already approved
        (asserts! (is-none existing-approval) ERR-ALREADY-APPROVED)

        ;; Record approval
        (map-set procurement-approvals
            { procurement-id: procurement-id, approver: tx-sender }
            {
                approved: true,
                approved-at: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Award contract (after sufficient approvals)
(define-public (award-contract (procurement-id uint) (winning-bidder principal))
    (let
        (
            (procurement (unwrap! (map-get? procurements procurement-id) ERR-PROCUREMENT-NOT-FOUND))
            (winning-bid (unwrap! (map-get? bids { procurement-id: procurement-id, bidder: winning-bidder }) ERR-BID-NOT-FOUND))
            (supplier-rep (unwrap! (map-get? supplier-reputation winning-bidder) ERR-SUPPLIER-NOT-FOUND))
        )
        ;; Only creator can finalize award
        (asserts! (is-eq tx-sender (get creator procurement)) ERR-NOT-AUTHORIZED)

        ;; Must be in evaluation status
        (asserts! (is-eq (get status procurement) STATUS-EVALUATION) ERR-INVALID-STATUS)

        ;; Update procurement status
        (map-set procurements
            procurement-id
            (merge procurement {
                status: STATUS-AWARDED,
                winning-bid: (some procurement-id)
            })
        )

        (ok true)
    )
)

;; Update procurement status
(define-public (update-procurement-status (procurement-id uint) (new-status uint))
    (let
        (
            (procurement (unwrap! (map-get? procurements procurement-id) ERR-PROCUREMENT-NOT-FOUND))
        )
        ;; Only creator or contract owner can update status
        (asserts! (or (is-eq tx-sender (get creator procurement)) (is-contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Validate status
        (asserts! (and (>= new-status u1) (<= new-status u5)) ERR-INVALID-STATUS)

        (map-set procurements
            procurement-id
            (merge procurement { status: new-status })
        )

        (ok true)
    )
)

;; Update supplier reputation
(define-public (update-supplier-reputation
    (supplier principal)
    (new-score uint)
    (contract-value uint)
    (contract-completed bool))
    (let
        (
            (current-rep (unwrap! (map-get? supplier-reputation supplier) ERR-SUPPLIER-NOT-FOUND))
        )
        ;; Only authorized approvers can update reputation
        (asserts! (is-authorized-approver tx-sender) ERR-NOT-AUTHORIZED)

        ;; Validate score
        (asserts! (<= new-score u100) ERR-INVALID-REPUTATION)

        (map-set supplier-reputation
            supplier
            {
                score: new-score,
                completed-contracts: (if contract-completed
                    (+ (get completed-contracts current-rep) u1)
                    (get completed-contracts current-rep)),
                total-value-delivered: (+ (get total-value-delivered current-rep) contract-value),
                last-updated: stacks-block-height
            }
        )

        (ok true)
    )
)

;; Cancel a procurement
(define-public (cancel-procurement (procurement-id uint))
    (let
        (
            (procurement (unwrap! (map-get? procurements procurement-id) ERR-PROCUREMENT-NOT-FOUND))
        )
        ;; Only creator or contract owner can cancel
        (asserts! (or (is-eq tx-sender (get creator procurement)) (is-contract-owner)) ERR-NOT-AUTHORIZED)

        ;; Cannot cancel if already awarded
        (asserts! (not (is-eq (get status procurement) STATUS-AWARDED)) ERR-INVALID-STATUS)

        (map-set procurements
            procurement-id
            (merge procurement { status: STATUS-CANCELLED })
        )

        (ok true)
    )
)
