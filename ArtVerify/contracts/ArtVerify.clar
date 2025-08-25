;; ArtVerify - Decentralized Art Authentication Network
;; Author: Creative Dev
;; Description: A smart contract that manages art authentication and rewards art critics

;; Constants for error handling
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ARTWORK-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-AUTHENTICATED (err u102))
(define-constant ERR-INVALID-AUTHENTICITY-SCORE (err u103))
(define-constant ERR-INSUFFICIENT-BALANCE (err u104))
(define-constant ERR-NOT-CRITIC (err u105))
(define-constant ERR-ARTWORK-EXISTS (err u106))
(define-constant ERR-EMPTY-HASH (err u107))
(define-constant ERR-INVALID-ID (err u108))
(define-constant ERR-EMPTY-REASON (err u109))
(define-constant ERR-SELF-OBJECTION (err u110))
(define-constant ERR-EMPTY-STATUS (err u111))
(define-constant ERR-INVALID-STATUS (err u112))
(define-constant ERR-ALREADY-REGISTERED (err u113))

;; Data Variables
(define-data-var min-stake uint u100) ;; Minimum STX required to stake as art critic
(define-data-var authentication-reward uint u50) ;; STX reward per authentication
(define-data-var gallery-curator principal tx-sender)

;; Data Maps
(define-map ArtGallery 
    { artwork-id: uint }
    {
        artist: principal,
        artwork-hash: (string-ascii 64),
        status: (string-ascii 20),
        authentication-count: uint,
        total-authenticity-score: uint,
        creation-time: uint
    }
)

(define-map AuthenticationReports
    { artwork-id: uint, critic: principal }
    {
        authenticity-score: uint,
        analysis-hash: (string-ascii 64),
        timestamp: uint,
        status: (string-ascii 20)
    }
)

(define-map ArtCritics
    { critic: principal }
    {
        stake: uint,
        authentication-count: uint,
        expertise-rating: uint,
        status: (string-ascii 20)
    }
)

;; Authorization check
(define-private (is-gallery-curator)
    (is-eq tx-sender (var-get gallery-curator))
)

;; Submit new artwork
(define-public (submit-artwork (artwork-hash (string-ascii 64)) (artwork-id uint))
    (let
        (
            (artwork-data {
                artist: tx-sender,
                artwork-hash: artwork-hash,
                status: "pending",
                authentication-count: u0,
                total-authenticity-score: u0,
                creation-time: stacks-block-height
            })
        )
        ;; Additional validations
        (asserts! (> (len artwork-hash) u0) ERR-EMPTY-HASH)
        (asserts! (>= artwork-id u0) ERR-INVALID-ID)
        (asserts! (is-none (map-get? ArtGallery { artwork-id: artwork-id })) ERR-ARTWORK-EXISTS)
        
        (ok (map-set ArtGallery { artwork-id: artwork-id } artwork-data))
    )
)

;; Register as art critic
(define-public (register-critic)
    (let
        (
            (stake-amount (var-get min-stake))
            (critic-data {
                stake: stake-amount,
                authentication-count: u0,
                expertise-rating: u100,
                status: "active"
            })
        )
        ;; Additional validations
        (asserts! (is-none (map-get? ArtCritics { critic: tx-sender })) ERR-ALREADY-REGISTERED)
        (asserts! (>= (stx-get-balance tx-sender) stake-amount) ERR-INSUFFICIENT-BALANCE)
        
        (try! (stx-transfer? stake-amount tx-sender (as-contract tx-sender)))
        (ok (map-set ArtCritics { critic: tx-sender } critic-data))
    )
)

;; Submit authentication report
(define-public (submit-authentication 
    (artwork-id uint) 
    (authenticity-score uint) 
    (analysis-hash (string-ascii 64)))
    (let (
        (artwork-data (unwrap! (map-get? ArtGallery { artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND))
        (critic-data (unwrap! (map-get? ArtCritics { critic: tx-sender }) ERR-NOT-CRITIC))
    )
        ;; Additional validations
        (asserts! (> (len analysis-hash) u0) ERR-EMPTY-HASH)
        (asserts! (and (>= authenticity-score u0) (<= authenticity-score u100)) ERR-INVALID-AUTHENTICITY-SCORE)
        (asserts! (not (is-eq (get artist artwork-data) tx-sender)) ERR-NOT-AUTHORIZED)
        (asserts! (is-none (map-get? AuthenticationReports { artwork-id: artwork-id, critic: tx-sender })) ERR-ALREADY-AUTHENTICATED)
        (asserts! (is-eq (get status critic-data) "active") ERR-NOT-AUTHORIZED)
        
        ;; Set authentication report
        (map-set AuthenticationReports 
            { artwork-id: artwork-id, critic: tx-sender }
            {
                authenticity-score: authenticity-score,
                analysis-hash: analysis-hash,
                timestamp: stacks-block-height,
                status: "submitted"
            }
        )
        
        ;; Update artwork data
        (map-set ArtGallery
            { artwork-id: artwork-id }
            {
                artist: (get artist artwork-data),
                artwork-hash: (get artwork-hash artwork-data),
                status: "authenticated",
                authentication-count: (+ (get authentication-count artwork-data) u1),
                total-authenticity-score: (+ (get total-authenticity-score artwork-data) authenticity-score),
                creation-time: (get creation-time artwork-data)
            }
        )
        
        ;; Update critic stats and send reward
        (map-set ArtCritics
            { critic: tx-sender }
            {
                stake: (get stake critic-data),
                authentication-count: (+ (get authentication-count critic-data) u1),
                expertise-rating: (+ (get expertise-rating critic-data) u1),
                status: (get status critic-data)
            }
        )
        
        (try! (stx-transfer? (var-get authentication-reward) (as-contract tx-sender) tx-sender))
        (ok true)
    ))

;; Withdraw staked tokens (only for paused or inactive critics)
(define-public (withdraw-stake)
    (let (
        (critic-data (unwrap! (map-get? ArtCritics { critic: tx-sender }) ERR-NOT-CRITIC))
    )
        ;; Additional validations
        (asserts! (or (is-eq (get status critic-data) "paused") 
                     (is-eq (get status critic-data) "inactive")) 
                 ERR-NOT-AUTHORIZED)
        
        (try! (stx-transfer? (get stake critic-data) (as-contract tx-sender) tx-sender))
        (ok (map-delete ArtCritics { critic: tx-sender }))
    )
)

;; Object to an authentication report
(define-public (object-authentication (artwork-id uint) (critic principal) (reason (string-ascii 256)))
    (let (
        (auth-data (unwrap! (map-get? AuthenticationReports { artwork-id: artwork-id, critic: critic }) ERR-ARTWORK-NOT-FOUND))
        (objection-fee (var-get min-stake))
    )
        ;; Additional validations
        (asserts! (> (len reason) u0) ERR-EMPTY-REASON)
        (asserts! (not (is-eq critic tx-sender)) ERR-SELF-OBJECTION)
        (asserts! (>= (stx-get-balance tx-sender) objection-fee) ERR-INSUFFICIENT-BALANCE)
        
        (try! (stx-transfer? objection-fee tx-sender (as-contract tx-sender)))
        
        (map-set AuthenticationReports
            { artwork-id: artwork-id, critic: critic }
            {
                authenticity-score: (get authenticity-score auth-data),
                analysis-hash: (get analysis-hash auth-data),
                timestamp: (get timestamp auth-data),
                status: "objected"
            }
        )
        (ok true)
    )
)

;; Update artwork status
(define-public (update-artwork-status (artwork-id uint) (new-status (string-ascii 20)))
    (let (
        (artwork-data (unwrap! (map-get? ArtGallery { artwork-id: artwork-id }) ERR-ARTWORK-NOT-FOUND))
    )
        ;; Additional validations
        (asserts! (> (len new-status) u0) ERR-EMPTY-STATUS)
        (asserts! (or (is-eq new-status "pending") 
                     (is-eq new-status "authenticated")
                     (is-eq new-status "rejected")
                     (is-eq new-status "verified")) ERR-INVALID-STATUS)
        (asserts! (is-eq tx-sender (get artist artwork-data)) ERR-NOT-AUTHORIZED)
        
        (ok (map-set ArtGallery
            { artwork-id: artwork-id }
            {
                artist: (get artist artwork-data),
                artwork-hash: (get artwork-hash artwork-data),
                status: new-status,
                authentication-count: (get authentication-count artwork-data),
                total-authenticity-score: (get total-authenticity-score artwork-data),
                creation-time: (get creation-time artwork-data)
            }
        ))
    )
)

;; Read-only functions
(define-read-only (get-artwork-details (artwork-id uint))
    (map-get? ArtGallery { artwork-id: artwork-id })
)

(define-read-only (get-authentication-details (artwork-id uint) (critic principal))
    (map-get? AuthenticationReports { artwork-id: artwork-id, critic: critic })
)

(define-read-only (get-critic-details (critic principal))
    (map-get? ArtCritics { critic: critic })
)

(define-read-only (get-critic-earnings (critic principal))
    (match (map-get? ArtCritics { critic: critic })
        critic-data (ok (* (get authentication-count critic-data) (var-get authentication-reward)))
        ERR-NOT-CRITIC)
)

;; Administrative functions
(define-public (update-gallery-settings 
    (new-min-stake uint)
    (new-authentication-reward uint))
    (begin
        (asserts! (is-gallery-curator) ERR-NOT-AUTHORIZED)
        (var-set min-stake new-min-stake)
        (var-set authentication-reward new-authentication-reward)
        (ok true)
    )
)

(define-public (suspend-critic (critic principal))
    (let (
        (critic-data (unwrap! (map-get? ArtCritics { critic: critic }) ERR-NOT-CRITIC))
    )
        (asserts! (is-gallery-curator) ERR-NOT-AUTHORIZED)
        (ok (map-set ArtCritics
            { critic: critic }
            {
                stake: (get stake critic-data),
                authentication-count: (get authentication-count critic-data),
                expertise-rating: (get expertise-rating critic-data),
                status: "paused"
            }
        ))
    )
)