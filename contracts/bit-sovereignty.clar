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