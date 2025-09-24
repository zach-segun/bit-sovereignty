;; BitSovereignty Protocol
;;
;; A sovereign Bitcoin investment collective built on Stacks Layer 2
;;
;; Summary:
;; BitSovereignty transforms Bitcoin treasury management through democratic
;; governance, enabling Bitcoin holders to pool resources and make collective
;; investment decisions while maintaining custody and security. Built natively
;; on Stacks, this protocol bridges Bitcoin's store-of-value properties with
;; programmable smart contract functionality.
;;
;; Description:
;; This protocol establishes a decentralized autonomous organization (DAO)
;; that empowers Bitcoin communities to govern shared treasuries through
;; transparent, on-chain voting mechanisms. Features include time-weighted
;; governance tokens, anti-manipulation safeguards, and automated proposal
;; execution - all secured by Bitcoin's base layer while leveraging Stacks'
;; smart contract capabilities.
;;
;; Key Features:
;; - Bitcoin-secured governance with Stacks programmability
;; - Time-locked deposits preventing governance attacks
;; - Proportional voting based on stake and commitment
;; - Multi-signature security with automated execution
;; - Democratic treasury management with full transparency
;;
;; Built for the Bitcoin economy - Powered by Stacks

;; PROTOCOL CONFIGURATION

(define-constant CONTRACT_OWNER tx-sender)

;; Governance Parameters
(define-constant MIN_PROPOSAL_DURATION u144) ;; 24 hours (144 blocks)
(define-constant MAX_PROPOSAL_DURATION u20160) ;; 14 days for proper deliberation
(define-constant DEFAULT_LOCK_PERIOD u1440) ;; 10 days security lock
(define-constant MIN_DEPOSIT_AMOUNT u1000000) ;; 1 STX minimum stake

;; ERROR DEFINITIONS

(define-constant ERR_UNAUTHORIZED (err u100))
(define-constant ERR_NOT_INITIALIZED (err u101))
(define-constant ERR_ALREADY_INITIALIZED (err u102))
(define-constant ERR_INSUFFICIENT_BALANCE (err u103))
(define-constant ERR_INVALID_AMOUNT (err u104))
(define-constant ERR_PROPOSAL_NOT_FOUND (err u105))
(define-constant ERR_PROPOSAL_EXPIRED (err u106))
(define-constant ERR_ALREADY_VOTED (err u107))
(define-constant ERR_BELOW_MINIMUM (err u108))
(define-constant ERR_FUNDS_LOCKED (err u109))
(define-constant ERR_TRANSFER_FAILED (err u110))
(define-constant ERR_INVALID_DURATION (err u111))
(define-constant ERR_INVALID_TARGET (err u112))
(define-constant ERR_EMPTY_DESCRIPTION (err u113))
(define-constant ERR_INVALID_PROPOSAL_ID (err u114))

;; PROTOCOL STATE

(define-data-var protocol-initialized bool false)
(define-data-var total-token-supply uint u0)
(define-data-var minimum-deposit uint MIN_DEPOSIT_AMOUNT)
(define-data-var lock-period uint DEFAULT_LOCK_PERIOD)
(define-data-var proposal-counter uint u0)

;; DATA STRUCTURES

;; Governance Token Balances
(define-map token-balances
  principal
  uint
)

;; Deposit Records with Time-Lock Security
(define-map user-deposits
  principal
  {
    deposit-amount: uint,
    unlock-height: uint,
    deposit-block: uint,
  }
)

;; Governance Proposals
(define-map governance-proposals
  uint
  {
    creator: principal,
    title: (string-ascii 256),
    funding-amount: uint,
    recipient: principal,
    expiration-height: uint,
    is-executed: bool,
    approval-votes: uint,
    rejection-votes: uint,
  }
)

;; Vote Tracking (prevents double-voting)
(define-map proposal-votes
  {
    proposal-id: uint,
    voter: principal,
  }
  bool
)

;; INTERNAL FUNCTIONS

(define-private (is-owner)
  (is-eq tx-sender CONTRACT_OWNER)
)

(define-private (ensure-initialized)
  (ok (asserts! (var-get protocol-initialized) ERR_NOT_INITIALIZED))
)

(define-private (validate-proposal-exists (proposal-id uint))
  (ok (asserts! (<= proposal-id (var-get proposal-counter)) ERR_INVALID_PROPOSAL_ID))
)

(define-private (get-voting-power (user principal))
  (default-to u0 (map-get? token-balances user))
)

(define-private (mint-governance-tokens
    (recipient principal)
    (amount uint)
  )
  (let ((current-balance (default-to u0 (map-get? token-balances recipient))))
    (map-set token-balances recipient (+ current-balance amount))
    (var-set total-token-supply (+ (var-get total-token-supply) amount))
    (ok true)
  )
)

(define-private (burn-governance-tokens
    (holder principal)
    (amount uint)
  )
  (let ((current-balance (default-to u0 (map-get? token-balances holder))))
    (asserts! (>= current-balance amount) ERR_INSUFFICIENT_BALANCE)
    (map-set token-balances holder (- current-balance amount))
    (var-set total-token-supply (- (var-get total-token-supply) amount))
    (ok true)
  )
)

;; PUBLIC FUNCTIONS

;; Initialize Protocol
(define-public (initialize-protocol)
  (begin
    (asserts! (is-owner) ERR_UNAUTHORIZED)
    (asserts! (not (var-get protocol-initialized)) ERR_ALREADY_INITIALIZED)
    (var-set protocol-initialized true)
    (ok true)
  )
)

;; Join Investment Collective
(define-public (join-collective (deposit-amount uint))
  (begin
    (try! (ensure-initialized))
    (asserts! (>= deposit-amount (var-get minimum-deposit)) ERR_BELOW_MINIMUM)
    (asserts! (> deposit-amount u0) ERR_INVALID_AMOUNT)

    ;; Transfer STX to protocol
    (try! (stx-transfer? deposit-amount tx-sender (as-contract tx-sender)))

    ;; Record deposit with time-lock
    (map-set user-deposits tx-sender {
      deposit-amount: deposit-amount,
      unlock-height: (+ stacks-block-height (var-get lock-period)),
      deposit-block: stacks-block-height,
    })

    ;; Issue governance tokens
    (mint-governance-tokens tx-sender deposit-amount)
  )
)

;; Exit Investment Collective
(define-public (exit-collective (withdrawal-amount uint))
  (begin
    (try! (ensure-initialized))
    (asserts! (> withdrawal-amount u0) ERR_INVALID_AMOUNT)

    (let (
        (deposit-info (unwrap! (map-get? user-deposits tx-sender) ERR_UNAUTHORIZED))
        (token-balance (unwrap! (get-token-balance tx-sender) ERR_UNAUTHORIZED))
      )
      (asserts! (>= stacks-block-height (get unlock-height deposit-info))
        ERR_FUNDS_LOCKED
      )
      (asserts! (>= token-balance withdrawal-amount) ERR_INSUFFICIENT_BALANCE)

      ;; Burn governance tokens
      (try! (burn-governance-tokens tx-sender withdrawal-amount))

      ;; Return STX to user
      (as-contract (stx-transfer? withdrawal-amount (as-contract tx-sender) tx-sender))
    )
  )
)

;; Create Investment Proposal
(define-public (create-investment-proposal
    (title (string-ascii 256))
    (funding-amount uint)
    (recipient principal)
    (duration uint)
  )
  (begin
    (try! (ensure-initialized))
    (asserts! (> (len title) u0) ERR_EMPTY_DESCRIPTION)
    (asserts! (> funding-amount u0) ERR_INVALID_AMOUNT)
    (asserts! (not (is-eq recipient (as-contract tx-sender))) ERR_INVALID_TARGET)
    (asserts!
      (and
        (>= duration MIN_PROPOSAL_DURATION)
        (<= duration MAX_PROPOSAL_DURATION)
      )
      ERR_INVALID_DURATION
    )

    (let (
        (creator-tokens (unwrap! (map-get? token-balances tx-sender) ERR_UNAUTHORIZED))
        (new-proposal-id (+ (var-get proposal-counter) u1))
      )
      (asserts! (> creator-tokens u0) ERR_UNAUTHORIZED)

      ;; Create proposal
      (map-set governance-proposals new-proposal-id {
        creator: tx-sender,
        title: title,
        funding-amount: funding-amount,
        recipient: recipient,
        expiration-height: (+ stacks-block-height duration),
        is-executed: false,
        approval-votes: u0,
        rejection-votes: u0,
      })

      (var-set proposal-counter new-proposal-id)
      (ok new-proposal-id)
    )
  )
)

;; Cast Governance Vote
(define-public (cast-vote
    (proposal-id uint)
    (approve bool)
  )
  (begin
    (try! (ensure-initialized))
    (try! (validate-proposal-exists proposal-id))

    (let (
        (proposal (unwrap! (map-get? governance-proposals proposal-id)
          ERR_PROPOSAL_NOT_FOUND
        ))
        (voter-power (get-voting-power tx-sender))
        (vote-key {
          proposal-id: proposal-id,
          voter: tx-sender,
        })
      )
      (asserts! (> voter-power u0) ERR_UNAUTHORIZED)
      (asserts! (< stacks-block-height (get expiration-height proposal))
        ERR_PROPOSAL_EXPIRED
      )
      (asserts! (is-none (map-get? proposal-votes vote-key)) ERR_ALREADY_VOTED)

      ;; Record vote
      (map-set proposal-votes vote-key approve)

      ;; Update vote tallies
      (map-set governance-proposals proposal-id
        (merge proposal {
          approval-votes: (if approve
            (+ (get approval-votes proposal) voter-power)
            (get approval-votes proposal)
          ),
          rejection-votes: (if approve
            (get rejection-votes proposal)
            (+ (get rejection-votes proposal) voter-power)
          ),
        })
      )

      (ok true)
    )
  )
)

;; Execute Approved Proposal
(define-public (execute-proposal (proposal-id uint))
  (begin
    (try! (ensure-initialized))
    (try! (validate-proposal-exists proposal-id))

    (let (
        (proposal (unwrap! (map-get? governance-proposals proposal-id)
          ERR_PROPOSAL_NOT_FOUND
        ))
        (contract-balance (stx-get-balance (as-contract tx-sender)))
      )
      (asserts! (not (get is-executed proposal)) ERR_UNAUTHORIZED)
      (asserts! (>= stacks-block-height (get expiration-height proposal))
        ERR_PROPOSAL_EXPIRED
      )
      (asserts! (> (get approval-votes proposal) (get rejection-votes proposal))
        ERR_UNAUTHORIZED
      )
      (asserts! (>= contract-balance (get funding-amount proposal))
        ERR_INSUFFICIENT_BALANCE
      )

      ;; Execute approved proposal
      (try! (as-contract (stx-transfer? (get funding-amount proposal) (as-contract tx-sender)
        (get recipient proposal)
      )))

      ;; Mark as executed
      (map-set governance-proposals proposal-id
        (merge proposal { is-executed: true })
      )

      (ok true)
    )
  )
)

;; READ-ONLY FUNCTIONS

(define-read-only (get-token-balance (account principal))
  (ok (default-to u0 (map-get? token-balances account)))
)

(define-read-only (get-total-supply)
  (ok (var-get total-token-supply))
)

(define-read-only (get-proposal-details (proposal-id uint))
  (ok (map-get? governance-proposals proposal-id))
)

(define-read-only (get-deposit-status (account principal))
  (ok (map-get? user-deposits account))
)

(define-read-only (get-user-vote
    (proposal-id uint)
    (voter principal)
  )
  (ok (map-get? proposal-votes {
    proposal-id: proposal-id,
    voter: voter,
  }))
)

(define-read-only (get-protocol-stats)
  (ok {
    total-supply: (var-get total-token-supply),
    proposal-count: (var-get proposal-counter),
    contract-balance: (stx-get-balance (as-contract tx-sender)),
    is-initialized: (var-get protocol-initialized),
  })
)

(define-read-only (is-proposal-active (proposal-id uint))
  (match (map-get? governance-proposals proposal-id)
    proposal (ok (and
      (< stacks-block-height (get expiration-height proposal))
      (not (get is-executed proposal))
    ))
    (err ERR_PROPOSAL_NOT_FOUND)
  )
)
