;; Social NFT Rewards System
;; Earn tokens through social interactions and NFT engagement

(define-trait reward-trait
  (
    (transfer (uint principal principal (optional (buff 34))) (response bool uint))
    (get-name () (response (string-ascii 32) uint))
    (get-symbol () (response (string-ascii 10) uint))
    (get-decimals () (response uint uint))
    (get-balance (principal) (response uint uint))
    (get-total-supply () (response uint uint))
    (get-token-uri () (response (optional (string-utf8 256)) uint))
  )
)

(define-constant ADMIN tx-sender)
(define-constant ERR_NO_AUTH (err u300))
(define-constant ERR_NO_FUNDS (err u301))
(define-constant ERR_INVALID_INPUT (err u302))
(define-constant ERR_SYSTEM_PAUSED (err u303))
(define-constant ERR_CURATOR_EXISTS (err u304))
(define-constant ERR_NO_CURATOR (err u305))
(define-constant ERR_BAD_ADDRESS (err u306))
(define-constant ERR_DUPLICATE_ACTION (err u307))

(define-fungible-token social-points u8000000000000000)

(define-data-var platform-name (string-ascii 32) "SocialRewards")
(define-data-var reward-symbol (string-ascii 10) "SOCIAL")
(define-data-var token-precision uint u6)
(define-data-var platform-uri (optional (string-utf8 256)) none)
(define-data-var rewards-enabled bool true)

(define-map verified-curators principal bool)
(define-map engagement-actions 
  { action-hash: (buff 32), interaction-type: uint }
  { 
    user: principal,
    content-id: (buff 64),
    reward-amount: uint,
    timestamp: uint,
    claimed: bool
  }
)

(define-map content-boosts
  { boost-id: (buff 32), platform-id: uint }
  {
    creator: principal,
    reward-pool: uint,
    timestamp: uint,
    distributed: bool
  }
)

(define-data-var action-nonce uint u0)

(define-private (verify-user (user principal))
  (not (is-eq user (as-contract tx-sender)))
)

(define-read-only (get-name)
  (ok (var-get platform-name))
)

(define-read-only (get-symbol)
  (ok (var-get reward-symbol))
)

(define-read-only (get-decimals)
  (ok (var-get token-precision))
)

(define-read-only (get-balance (account principal))
  (ok (ft-get-balance social-points account))
)

(define-read-only (get-total-supply)
  (ok (ft-get-supply social-points))
)

(define-read-only (get-token-uri)
  (ok (var-get platform-uri))
)

(define-read-only (is-curator (user principal))
  (default-to false (map-get? verified-curators user))
)

(define-read-only (system-status)
  (ok (var-get rewards-enabled))
)

(define-read-only (get-engagement (action-hash (buff 32)) (interaction-type uint))
  (map-get? engagement-actions { action-hash: action-hash, interaction-type: interaction-type })
)

(define-read-only (get-boost (boost-id (buff 32)) (platform-id uint))
  (map-get? content-boosts { boost-id: boost-id, platform-id: platform-id })
)

(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
  (begin
    (asserts! (or (is-eq tx-sender sender) (is-eq contract-caller sender)) ERR_NO_AUTH)
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (asserts! (verify-user recipient) ERR_BAD_ADDRESS)
    (try! (ft-transfer? social-points amount sender recipient))
    (match memo note (print note) 0x)
    (ok true)
  )
)

(define-public (mint (amount uint) (recipient principal))
  (begin
    (asserts! (is-eq tx-sender ADMIN) ERR_NO_AUTH)
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (asserts! (verify-user recipient) ERR_BAD_ADDRESS)
    (ft-mint? social-points amount recipient)
  )
)

(define-public (burn (amount uint) (owner principal))
  (begin
    (asserts! (or (is-eq tx-sender owner) (is-eq tx-sender ADMIN)) ERR_NO_AUTH)
    (asserts! (> amount u0) ERR_INVALID_INPUT)
    (ft-burn? social-points amount owner)
  )
)

(define-public (verify-curator (curator principal))
  (begin
    (asserts! (is-eq tx-sender ADMIN) ERR_NO_AUTH)
    (asserts! (verify-user curator) ERR_BAD_ADDRESS)
    (ok (map-set verified-curators curator true))
  )
)

(define-public (remove-curator (curator principal))
  (begin
    (asserts! (is-eq tx-sender ADMIN) ERR_NO_AUTH)
    (asserts! (verify-user curator) ERR_BAD_ADDRESS)
    (ok (map-set verified-curators curator false))
  )
)

(define-public (toggle-system)
  (begin
    (asserts! (is-eq tx-sender ADMIN) ERR_NO_AUTH)
    (ok (var-set rewards-enabled (not (var-get rewards-enabled))))
  )
)

(define-public (claim-engagement-reward (reward-amount uint) (engagement-type uint) (content-ref (buff 64)))
  (let
    (
      (current-nonce (var-get action-nonce))
      (action-id (sha256 (concat 
                        (concat (unwrap-panic (to-consensus-buff? tx-sender)) 
                                (unwrap-panic (to-consensus-buff? reward-amount))) 
                        (unwrap-panic (to-consensus-buff? current-nonce)))))
    )
    (asserts! (var-get rewards-enabled) ERR_SYSTEM_PAUSED)
    (asserts! (> reward-amount u0) ERR_INVALID_INPUT)
    (asserts! (> engagement-type u0) ERR_INVALID_INPUT)
    (asserts! (> (len content-ref) u0) ERR_BAD_ADDRESS)
    (asserts! (is-none (map-get? engagement-actions { action-hash: action-id, interaction-type: engagement-type })) ERR_DUPLICATE_ACTION)
    
    (try! (ft-burn? social-points reward-amount tx-sender))
    
    (map-set engagement-actions
      { action-hash: action-id, interaction-type: engagement-type }
      {
        user: tx-sender,
        content-id: content-ref,
        reward-amount: reward-amount,
        timestamp: block-height,
        claimed: true
      }
    )
    
    (var-set action-nonce (+ current-nonce u1))
    
    (print {
      event: "engagement-claimed",
      action-id: action-id,
      user: tx-sender,
      content-ref: content-ref,
      reward-amount: reward-amount,
      engagement-type: engagement-type
    })
    
    (ok action-id)
  )
)

(define-public (distribute-reward (reward-amount uint) (recipient principal) (platform-id uint) (action-ref (buff 32)))
  (begin
    (asserts! (var-get rewards-enabled) ERR_SYSTEM_PAUSED)
    (asserts! (is-curator tx-sender) ERR_NO_AUTH)
    (asserts! (> reward-amount u0) ERR_INVALID_INPUT)
    (asserts! (verify-user recipient) ERR_BAD_ADDRESS)
    (asserts! (> platform-id u0) ERR_INVALID_INPUT)
    (asserts! (> (len action-ref) u0) ERR_INVALID_INPUT)
    (asserts! (is-none (map-get? content-boosts { boost-id: action-ref, platform-id: platform-id })) ERR_DUPLICATE_ACTION)
    
    (try! (ft-mint? social-points reward-amount recipient))
    
    (map-set content-boosts
      { boost-id: action-ref, platform-id: platform-id }
      {
        creator: recipient,
        reward-pool: reward-amount,
        timestamp: block-height,
        distributed: true
      }
    )
    
    (print {
      event: "reward-distributed",
      action-ref: action-ref,
      creator: recipient,
      reward-amount: reward-amount,
      platform-id: platform-id
    })
    
    (ok true)
  )
)

(define-public (set-platform-uri (new-uri (optional (string-utf8 256))))
  (begin
    (asserts! (is-eq tx-sender ADMIN) ERR_NO_AUTH)
    (match new-uri
      uri (var-set platform-uri (some uri))
      (var-set platform-uri none)
    )
    (ok true)
  )
)

(begin
  (try! (ft-mint? social-points u4000000000000 ADMIN))
)