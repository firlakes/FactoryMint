;; title: FactoryMint
;; version: 1.0.0
;; summary: Industrial IoT protocol for minting synthetic assets
;; description: Protocol for minting synthetic assets tied to digital twin adoption,
;;              factory automation, and virtual-physical system integration

;; traits
;;

;; token definitions
;; Define the synthetic asset token
(define-fungible-token synthetic-asset)

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-authorized (err u101))
(define-constant err-invalid-amount (err u102))
(define-constant err-twin-not-found (err u103))
(define-constant err-twin-already-exists (err u104))
(define-constant err-twin-inactive (err u105))
(define-constant err-insufficient-balance (err u106))
(define-constant err-invalid-integration-level (err u107))
(define-constant err-factory-not-found (err u108))

;; Digital twin integration levels
(define-constant integration-level-basic u1)
(define-constant integration-level-standard u2)
(define-constant integration-level-advanced u3)
(define-constant integration-level-premium u4)

;; data vars
;;
(define-data-var total-digital-twins uint u0)
(define-data-var total-factories uint u0)
(define-data-var asset-minting-enabled bool true)
(define-data-var base-mint-rate uint u100) ;; Base rate per integration level

;; data maps
;;

;; Digital Twin Registry
(define-map digital-twins
    { twin-id: uint }
    {
        factory-id: uint,
        owner: principal,
        integration-level: uint,
        automation-score: uint,
        is-active: bool,
        created-at: uint,
        last-updated: uint
    }
)

;; Factory Registry
(define-map factories
    { factory-id: uint }
    {
        owner: principal,
        name: (string-ascii 50),
        total-twins: uint,
        total-assets-minted: uint,
        is-operational: bool,
        registered-at: uint
    }
)

;; Asset Minting Records
(define-map minting-records
    { record-id: uint }
    {
        twin-id: uint,
        minter: principal,
        amount: uint,
        integration-level: uint,
        minted-at: uint
    }
)

;; Track total minting records
(define-data-var total-minting-records uint u0)

;; Authorized operators for factories
(define-map factory-operators
    { factory-id: uint, operator: principal }
    { authorized: bool }
)

;; User asset balances by integration level (for tracking)
(define-map user-integration-assets
    { user: principal, integration-level: uint }
    { total-minted: uint }
)

;; public functions
;;

;; Register a new factory
(define-public (register-factory (name (string-ascii 50)))
    (let
        (
            (factory-id (+ (var-get total-factories) u1))
        )
        (asserts! (> (len name) u0) err-invalid-amount)
        (map-set factories
            { factory-id: factory-id }
            {
                owner: tx-sender,
                name: name,
                total-twins: u0,
                total-assets-minted: u0,
                is-operational: true,
                registered-at: stacks-block-height
            }
        )
        (var-set total-factories factory-id)
        (ok factory-id)
    )
)

;; Register a digital twin
(define-public (register-digital-twin (factory-id uint) (integration-level uint) (automation-score uint))
    (let
        (
            (twin-id (+ (var-get total-digital-twins) u1))
            (factory (unwrap! (map-get? factories { factory-id: factory-id }) err-factory-not-found))
        )
        ;; Validate integration level
        (asserts! (and (>= integration-level integration-level-basic)
                       (<= integration-level integration-level-premium))
                  err-invalid-integration-level)
        ;; Validate automation score (0-100)
        (asserts! (<= automation-score u100) err-invalid-amount)
        ;; Check if caller is factory owner or authorized operator
        (asserts! (or (is-eq tx-sender (get owner factory))
                      (is-authorized-operator factory-id tx-sender))
                  err-not-authorized)

        ;; Register the digital twin
        (map-set digital-twins
            { twin-id: twin-id }
            {
                factory-id: factory-id,
                owner: tx-sender,
                integration-level: integration-level,
                automation-score: automation-score,
                is-active: true,
                created-at: stacks-block-height,
                last-updated: stacks-block-height
            }
        )

        ;; Update factory twin count
        (map-set factories
            { factory-id: factory-id }
            (merge factory { total-twins: (+ (get total-twins factory) u1) })
        )

        (var-set total-digital-twins twin-id)
        (ok twin-id)
    )
)

;; Mint synthetic assets based on digital twin integration
(define-public (mint-assets (twin-id uint))
    (let
        (
            (twin (unwrap! (map-get? digital-twins { twin-id: twin-id }) err-twin-not-found))
            (factory (unwrap! (map-get? factories { factory-id: (get factory-id twin) }) err-factory-not-found))
            (mint-amount (calculate-mint-amount (get integration-level twin) (get automation-score twin)))
            (record-id (+ (var-get total-minting-records) u1))
        )
        ;; Validate minting is enabled
        (asserts! (var-get asset-minting-enabled) err-not-authorized)
        ;; Validate twin is active
        (asserts! (get is-active twin) err-twin-inactive)
        ;; Validate factory is operational
        (asserts! (get is-operational factory) err-not-authorized)
        ;; Validate caller is twin owner or authorized operator
        (asserts! (or (is-eq tx-sender (get owner twin))
                      (is-authorized-operator (get factory-id twin) tx-sender))
                  err-not-authorized)

        ;; Mint the assets
        (try! (ft-mint? synthetic-asset mint-amount tx-sender))

        ;; Record the minting event
        (map-set minting-records
            { record-id: record-id }
            {
                twin-id: twin-id,
                minter: tx-sender,
                amount: mint-amount,
                integration-level: (get integration-level twin),
                minted-at: stacks-block-height
            }
        )

        ;; Update user integration assets tracking
        (update-user-integration-assets tx-sender (get integration-level twin) mint-amount)

        ;; Update factory minted assets count
        (map-set factories
            { factory-id: (get factory-id twin) }
            (merge factory { total-assets-minted: (+ (get total-assets-minted factory) mint-amount) })
        )

        (var-set total-minting-records record-id)
        (ok mint-amount)
    )
)

;; Update digital twin integration level
(define-public (update-integration-level (twin-id uint) (new-level uint))
    (let
        (
            (twin (unwrap! (map-get? digital-twins { twin-id: twin-id }) err-twin-not-found))
        )
        ;; Validate new integration level
        (asserts! (and (>= new-level integration-level-basic)
                       (<= new-level integration-level-premium))
                  err-invalid-integration-level)
        ;; Validate caller is twin owner or authorized operator
        (asserts! (or (is-eq tx-sender (get owner twin))
                      (is-authorized-operator (get factory-id twin) tx-sender))
                  err-not-authorized)

        ;; Update the integration level
        (map-set digital-twins
            { twin-id: twin-id }
            (merge twin {
                integration-level: new-level,
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Update digital twin automation score
(define-public (update-automation-score (twin-id uint) (new-score uint))
    (let
        (
            (twin (unwrap! (map-get? digital-twins { twin-id: twin-id }) err-twin-not-found))
        )
        ;; Validate automation score (0-100)
        (asserts! (<= new-score u100) err-invalid-amount)
        ;; Validate caller is twin owner or authorized operator
        (asserts! (or (is-eq tx-sender (get owner twin))
                      (is-authorized-operator (get factory-id twin) tx-sender))
                  err-not-authorized)

        ;; Update the automation score
        (map-set digital-twins
            { twin-id: twin-id }
            (merge twin {
                automation-score: new-score,
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Transfer synthetic assets
(define-public (transfer (amount uint) (sender principal) (recipient principal))
    (begin
        (asserts! (> amount u0) err-invalid-amount)
        (asserts! (is-eq tx-sender sender) err-not-authorized)
        (try! (ft-transfer? synthetic-asset amount sender recipient))
        (ok true)
    )
)

;; Authorize an operator for a factory
(define-public (authorize-operator (factory-id uint) (operator principal))
    (let
        (
            (factory (unwrap! (map-get? factories { factory-id: factory-id }) err-factory-not-found))
        )
        ;; Only factory owner can authorize operators
        (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)

        (map-set factory-operators
            { factory-id: factory-id, operator: operator }
            { authorized: true }
        )
        (ok true)
    )
)

;; Revoke operator authorization
(define-public (revoke-operator (factory-id uint) (operator principal))
    (let
        (
            (factory (unwrap! (map-get? factories { factory-id: factory-id }) err-factory-not-found))
        )
        ;; Only factory owner can revoke operators
        (asserts! (is-eq tx-sender (get owner factory)) err-owner-only)

        (map-set factory-operators
            { factory-id: factory-id, operator: operator }
            { authorized: false }
        )
        (ok true)
    )
)

;; Toggle digital twin active status
(define-public (toggle-twin-status (twin-id uint))
    (let
        (
            (twin (unwrap! (map-get? digital-twins { twin-id: twin-id }) err-twin-not-found))
        )
        ;; Validate caller is twin owner or authorized operator
        (asserts! (or (is-eq tx-sender (get owner twin))
                      (is-authorized-operator (get factory-id twin) tx-sender))
                  err-not-authorized)

        (map-set digital-twins
            { twin-id: twin-id }
            (merge twin {
                is-active: (not (get is-active twin)),
                last-updated: stacks-block-height
            })
        )
        (ok true)
    )
)

;; Admin: Toggle minting enabled/disabled
(define-public (set-minting-enabled (enabled bool))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set asset-minting-enabled enabled)
        (ok true)
    )
)

;; Admin: Update base mint rate
(define-public (set-base-mint-rate (new-rate uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> new-rate u0) err-invalid-amount)
        (var-set base-mint-rate new-rate)
        (ok true)
    )
)

;; read only functions
;;

;; Get digital twin details
(define-read-only (get-digital-twin (twin-id uint))
    (map-get? digital-twins { twin-id: twin-id })
)

;; Get factory details
(define-read-only (get-factory (factory-id uint))
    (map-get? factories { factory-id: factory-id })
)

;; Get minting record
(define-read-only (get-minting-record (record-id uint))
    (map-get? minting-records { record-id: record-id })
)

;; Get user's synthetic asset balance
(define-read-only (get-balance (account principal))
    (ok (ft-get-balance synthetic-asset account))
)

;; Get total supply of synthetic assets
(define-read-only (get-total-supply)
    (ok (ft-get-supply synthetic-asset))
)

;; Get total digital twins
(define-read-only (get-total-digital-twins)
    (ok (var-get total-digital-twins))
)

;; Get total factories
(define-read-only (get-total-factories)
    (ok (var-get total-factories))
)

;; Get total minting records
(define-read-only (get-total-minting-records)
    (ok (var-get total-minting-records))
)

;; Check if operator is authorized for a factory
(define-read-only (is-authorized-operator (factory-id uint) (operator principal))
    (default-to false (get authorized (map-get? factory-operators { factory-id: factory-id, operator: operator })))
)

;; Get user's integration assets
(define-read-only (get-user-integration-assets (user principal) (integration-level uint))
    (default-to u0 (get total-minted (map-get? user-integration-assets { user: user, integration-level: integration-level })))
)

;; Get minting enabled status
(define-read-only (is-minting-enabled)
    (ok (var-get asset-minting-enabled))
)

;; Get base mint rate
(define-read-only (get-base-mint-rate)
    (ok (var-get base-mint-rate))
)

;; Calculate mint amount based on integration level and automation score
(define-read-only (calculate-mint-amount (integration-level uint) (automation-score uint))
    (let
        (
            (base-rate (var-get base-mint-rate))
            (level-multiplier (get-level-multiplier integration-level))
            (score-bonus (/ (* automation-score base-rate) u100))
        )
        (+ (* base-rate level-multiplier) score-bonus)
    )
)

;; private functions
;;

;; Get multiplier based on integration level
(define-private (get-level-multiplier (level uint))
    (if (is-eq level integration-level-premium)
        u4
        (if (is-eq level integration-level-advanced)
            u3
            (if (is-eq level integration-level-standard)
                u2
                u1
            )
        )
    )
)

;; Update user integration assets tracking
(define-private (update-user-integration-assets (user principal) (integration-level uint) (amount uint))
    (let
        (
            (current-total (get-user-integration-assets user integration-level))
        )
        (map-set user-integration-assets
            { user: user, integration-level: integration-level }
            { total-minted: (+ current-total amount) }
        )
        true
    )
)
