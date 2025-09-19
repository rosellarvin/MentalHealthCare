;; title: MentalHealthCare
;; version: 1.0.0
;; summary: Synthetic assets smart contract for tracking mental health and wellness industry performance
;; description: This contract manages synthetic tokens representing mental health industry assets,
;; tracks performance metrics, manages price feeds, and provides staking rewards for participants.

;; traits
;;

;; token definitions
(define-fungible-token mental-health-token)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-OWNER-ONLY (err u100))
(define-constant ERR-NOT-AUTHORIZED (err u101))
(define-constant ERR-INSUFFICIENT-BALANCE (err u102))
(define-constant ERR-INVALID-AMOUNT (err u103))
(define-constant ERR-ALREADY-EXISTS (err u104))
(define-constant ERR-NOT-FOUND (err u105))
(define-constant ERR-STALE-PRICE (err u106))
(define-constant ERR-INVALID-PRICE (err u107))

(define-constant PRECISION u1000000) ;; 6 decimal places
(define-constant MAX-SUPPLY u1000000000000) ;; 1M tokens with 6 decimals
(define-constant PRICE-STALENESS-THRESHOLD u144) ;; blocks (~24 hours)

;; data vars
(define-data-var total-supply uint u0)
(define-data-var contract-paused bool false)
(define-data-var base-price uint u1000000) ;; $1.00 in micro-units
(define-data-var performance-index uint u1000000) ;; Starting at 1.00
(define-data-var last-price-update uint u0)
(define-data-var total-staked uint u0)
(define-data-var rewards-pool uint u0)

;; data maps
(define-map authorized-oracles principal bool)
(define-map user-balances principal uint)
(define-map staking-positions principal {amount: uint, reward-debt: uint, stake-block: uint})
(define-map performance-metrics
    {date: uint}
    {wellness-index: uint, therapy-adoption: uint, market-cap: uint, volume: uint})
(define-map price-history
    {timestamp: uint}
    {price: uint, volume: uint, performance-change: int})

;; public functions

;; Initialize the contract (can only be called once by owner)
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (is-eq (var-get total-supply) u0) ERR-ALREADY-EXISTS)
        (try! (ft-mint? mental-health-token u100000000000 CONTRACT-OWNER)) ;; Mint 100K initial tokens
        (var-set total-supply u100000000000)
        (var-set last-price-update block-height)
        (ok true)))

;; Mint new tokens (admin only)
(define-public (mint (amount uint) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (<= (+ (var-get total-supply) amount) MAX-SUPPLY) ERR-INVALID-AMOUNT)
        (try! (ft-mint? mental-health-token amount recipient))
        (var-set total-supply (+ (var-get total-supply) amount))
        (ok true)))

;; Transfer tokens
(define-public (transfer (amount uint) (sender principal) (recipient principal) (memo (optional (buff 34))))
    (begin
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? mental-health-token amount sender recipient))
        (match memo to-print (print to-print) 0x)
        (ok true)))

;; Stake tokens for rewards
(define-public (stake-tokens (amount uint))
    (let ((current-balance (ft-get-balance mental-health-token tx-sender))
          (existing-stake (default-to {amount: u0, reward-debt: u0, stake-block: u0}
                                    (map-get? staking-positions tx-sender))))
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= current-balance amount) ERR-INSUFFICIENT-BALANCE)

        ;; Transfer tokens to contract for staking
        (try! (ft-transfer? mental-health-token amount tx-sender (as-contract tx-sender)))

        ;; Update staking position
        (map-set staking-positions tx-sender
            {amount: (+ (get amount existing-stake) amount),
             reward-debt: u0,
             stake-block: block-height})

        ;; Update total staked
        (var-set total-staked (+ (var-get total-staked) amount))
        (ok true)))

;; Unstake tokens
(define-public (unstake-tokens (amount uint))
    (let ((staking-position (unwrap! (map-get? staking-positions tx-sender) ERR-NOT-FOUND)))
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (asserts! (>= (get amount staking-position) amount) ERR-INSUFFICIENT-BALANCE)

        ;; Calculate and distribute rewards first
        (try! (claim-staking-rewards))

        ;; Transfer tokens back to user
        (try! (as-contract (ft-transfer? mental-health-token amount tx-sender tx-sender)))

        ;; Update staking position
        (if (is-eq (get amount staking-position) amount)
            (map-delete staking-positions tx-sender)
            (map-set staking-positions tx-sender
                (merge staking-position {amount: (- (get amount staking-position) amount)})))

        ;; Update total staked
        (var-set total-staked (- (var-get total-staked) amount))
        (ok true)))

;; Claim staking rewards
(define-public (claim-staking-rewards)
    (let ((staking-position (unwrap! (map-get? staking-positions tx-sender) ERR-NOT-FOUND))
          (rewards-amount (unwrap-panic (calculate-rewards tx-sender))))
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> rewards-amount u0) ERR-INVALID-AMOUNT)

        ;; Mint reward tokens
        (try! (as-contract (ft-mint? mental-health-token rewards-amount tx-sender)))

        ;; Update reward debt
        (map-set staking-positions tx-sender
            (merge staking-position {reward-debt: (+ (get reward-debt staking-position) rewards-amount)}))

        (ok rewards-amount)))

;; Update price and performance data (oracle only)
(define-public (update-price-data (new-price uint) (volume uint) (performance-change int))
    (begin
        (asserts! (default-to false (map-get? authorized-oracles tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (> new-price u0) ERR-INVALID-PRICE)
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)

        ;; Update price and performance index
        (var-set base-price new-price)
        (var-set performance-index
            (if (> performance-change 0)
                (+ (var-get performance-index) (to-uint performance-change))
                (- (var-get performance-index) (to-uint (- performance-change)))))
        (var-set last-price-update block-height)

        ;; Record price history
        (map-set price-history
            {timestamp: block-height}
            {price: new-price, volume: volume, performance-change: performance-change})

        (ok true)))

;; Update performance metrics (oracle only)
(define-public (update-performance-metrics (date uint) (wellness-index uint) (therapy-adoption uint) (market-cap uint) (volume uint))
    (begin
        (asserts! (default-to false (map-get? authorized-oracles tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)

        (map-set performance-metrics
            {date: date}
            {wellness-index: wellness-index,
             therapy-adoption: therapy-adoption,
             market-cap: market-cap,
             volume: volume})
        (ok true)))

;; Add authorized oracle (owner only)
(define-public (add-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-set authorized-oracles oracle true)
        (ok true)))

;; Remove authorized oracle (owner only)
(define-public (remove-oracle (oracle principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (map-delete authorized-oracles oracle)
        (ok true)))

;; Pause/unpause contract (owner only)
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (var-set contract-paused paused)
        (ok true)))

;; Add to rewards pool (owner only)
(define-public (add-rewards (amount uint))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-OWNER-ONLY)
        (asserts! (> amount u0) ERR-INVALID-AMOUNT)
        (try! (ft-transfer? mental-health-token amount tx-sender (as-contract tx-sender)))
        (var-set rewards-pool (+ (var-get rewards-pool) amount))
        (ok true)))

;; read only functions

;; Get token balance
(define-read-only (get-balance (user principal))
    (ft-get-balance mental-health-token user))

;; Get total supply
(define-read-only (get-total-supply)
    (ft-get-supply mental-health-token))

;; Get current price
(define-read-only (get-current-price)
    (if (< (- block-height (var-get last-price-update)) PRICE-STALENESS-THRESHOLD)
        (ok (var-get base-price))
        ERR-STALE-PRICE))

;; Get performance index
(define-read-only (get-performance-index)
    (var-get performance-index))

;; Get staking position
(define-read-only (get-staking-position (user principal))
    (map-get? staking-positions user))

;; Get performance metrics for date
(define-read-only (get-performance-metrics (date uint))
    (map-get? performance-metrics {date: date}))

;; Get price history
(define-read-only (get-price-history (timestamp uint))
    (map-get? price-history {timestamp: timestamp}))

;; Check if oracle is authorized
(define-read-only (is-authorized-oracle (oracle principal))
    (default-to false (map-get? authorized-oracles oracle)))

;; Get contract stats
(define-read-only (get-contract-stats)
    {total-supply: (var-get total-supply),
     total-staked: (var-get total-staked),
     rewards-pool: (var-get rewards-pool),
     performance-index: (var-get performance-index),
     base-price: (var-get base-price),
     contract-paused: (var-get contract-paused)})

;; Calculate rewards for a user
(define-read-only (calculate-rewards (user principal))
    (match (map-get? staking-positions user)
        staking-position
        (let ((stake-amount (get amount staking-position))
              (blocks-staked (- block-height (get stake-block staking-position)))
              (reward-rate (/ (* (var-get performance-index) u100) PRECISION))) ;; 0.1% per performance point per 144 blocks
            (if (and (> stake-amount u0) (> blocks-staked u0))
                (ok (/ (* (* stake-amount reward-rate) blocks-staked) u14400)) ;; Scaled reward calculation
                (ok u0)))
        (ok u0)))

;; private functions

;; Token URI (required for SIP-010)
(define-read-only (get-token-uri)
    (ok (some u"https://mentalhealthcare.assets/metadata.json")))

;; Token name (required for SIP-010)
(define-read-only (get-name)
    (ok "Mental Health Care Token"))

;; Token symbol (required for SIP-010)
(define-read-only (get-symbol)
    (ok "MHC"))

;; Token decimals (required for SIP-010)
(define-read-only (get-decimals)
    (ok u6))