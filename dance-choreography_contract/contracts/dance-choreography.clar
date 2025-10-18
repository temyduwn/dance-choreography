
;; title: dance-choreography
;; version: 1.0.0
;; summary: IP registry smart contract for dance choreography ownership and performance rights
;; description: This contract manages the registration, ownership, and licensing of dance choreography intellectual property

;; traits
;;

;; token definitions
;;

;; constants
;;
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-license (err u104))
(define-constant err-expired-license (err u105))

;; data vars
;;
(define-data-var choreography-id-nonce uint u0)

;; data maps
;;
;; Maps choreography ID to its metadata
(define-map choreographies
    { choreography-id: uint }
    {
        owner: principal,
        title: (string-ascii 100),
        description: (string-utf8 500),
        created-at: uint,
        duration: uint, ;; in seconds
        style: (string-ascii 50)
    }
)

;; Maps choreography ID and licensee to license details
(define-map performance-licenses
    { choreography-id: uint, licensee: principal }
    {
        granted-at: uint,
        expires-at: uint,
        license-type: (string-ascii 20), ;; "single-use", "annual", "perpetual"
        performance-count: uint,
        max-performances: uint ;; 0 for unlimited
    }
)

;; Maps choreography ID to royalty settings
(define-map royalty-settings
    { choreography-id: uint }
    {
        royalty-percentage: uint, ;; basis points (100 = 1%)
        beneficiary: principal
    }
)

;; Tracks performance history
(define-map performance-history
    { choreography-id: uint, licensee: principal, performance-id: uint }
    {
        performed-at: uint,
        venue: (string-utf8 100),
        recorded: bool
    }
)

;; public functions
;;

;; Register a new choreography
(define-public (register-choreography
    (title (string-ascii 100))
    (description (string-utf8 500))
    (duration uint)
    (style (string-ascii 50))
    (royalty-percentage uint))
    (let
        (
            (new-id (+ (var-get choreography-id-nonce) u1))
        )
        ;; Validate royalty percentage (max 10000 = 100%)
        (asserts! (<= royalty-percentage u10000) err-invalid-license)

        ;; Create choreography record
        (map-set choreographies
            { choreography-id: new-id }
            {
                owner: tx-sender,
                title: title,
                description: description,
                created-at: block-height,
                duration: duration,
                style: style
            }
        )

        ;; Set royalty settings
        (map-set royalty-settings
            { choreography-id: new-id }
            {
                royalty-percentage: royalty-percentage,
                beneficiary: tx-sender
            }
        )

        ;; Increment nonce
        (var-set choreography-id-nonce new-id)

        (ok new-id)
    )
)

;; Transfer ownership of a choreography
(define-public (transfer-ownership (choreography-id uint) (new-owner principal))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) err-not-found))
        )
        ;; Only current owner can transfer
        (asserts! (is-eq tx-sender (get owner choreography)) err-unauthorized)

        ;; Update owner
        (map-set choreographies
            { choreography-id: choreography-id }
            (merge choreography { owner: new-owner })
        )

        (ok true)
    )
)

;; Grant performance license
(define-public (grant-license
    (choreography-id uint)
    (licensee principal)
    (license-type (string-ascii 20))
    (duration-blocks uint)
    (max-performances uint))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) err-not-found))
        )
        ;; Only owner can grant licenses
        (asserts! (is-eq tx-sender (get owner choreography)) err-unauthorized)

        ;; Create license
        (map-set performance-licenses
            { choreography-id: choreography-id, licensee: licensee }
            {
                granted-at: block-height,
                expires-at: (+ block-height duration-blocks),
                license-type: license-type,
                performance-count: u0,
                max-performances: max-performances
            }
        )

        (ok true)
    )
)

;; Record a performance
(define-public (record-performance
    (choreography-id uint)
    (performance-id uint)
    (venue (string-utf8 100))
    (recorded bool))
    (let
        (
            (license (unwrap! (map-get? performance-licenses
                { choreography-id: choreography-id, licensee: tx-sender }) err-not-found))
        )
        ;; Check if license is valid
        (asserts! (<= block-height (get expires-at license)) err-expired-license)

        ;; Check if performance count limit reached (0 = unlimited)
        (asserts! (or
            (is-eq (get max-performances license) u0)
            (< (get performance-count license) (get max-performances license))
        ) err-invalid-license)

        ;; Record performance
        (map-set performance-history
            { choreography-id: choreography-id, licensee: tx-sender, performance-id: performance-id }
            {
                performed-at: block-height,
                venue: venue,
                recorded: recorded
            }
        )

        ;; Update performance count
        (map-set performance-licenses
            { choreography-id: choreography-id, licensee: tx-sender }
            (merge license { performance-count: (+ (get performance-count license) u1) })
        )

        (ok true)
    )
)

;; Revoke a license
(define-public (revoke-license (choreography-id uint) (licensee principal))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) err-not-found))
        )
        ;; Only owner can revoke licenses
        (asserts! (is-eq tx-sender (get owner choreography)) err-unauthorized)

        ;; Delete license
        (map-delete performance-licenses { choreography-id: choreography-id, licensee: licensee })

        (ok true)
    )
)

;; Update royalty settings
(define-public (update-royalty-settings
    (choreography-id uint)
    (royalty-percentage uint)
    (beneficiary principal))
    (let
        (
            (choreography (unwrap! (map-get? choreographies { choreography-id: choreography-id }) err-not-found))
        )
        ;; Only owner can update royalty settings
        (asserts! (is-eq tx-sender (get owner choreography)) err-unauthorized)

        ;; Validate royalty percentage
        (asserts! (<= royalty-percentage u10000) err-invalid-license)

        ;; Update settings
        (map-set royalty-settings
            { choreography-id: choreography-id }
            {
                royalty-percentage: royalty-percentage,
                beneficiary: beneficiary
            }
        )

        (ok true)
    )
)

;; read only functions
;;

;; Get choreography details
(define-read-only (get-choreography (choreography-id uint))
    (ok (map-get? choreographies { choreography-id: choreography-id }))
)

;; Get license details
(define-read-only (get-license (choreography-id uint) (licensee principal))
    (ok (map-get? performance-licenses { choreography-id: choreography-id, licensee: licensee }))
)

;; Get royalty settings
(define-read-only (get-royalty-settings (choreography-id uint))
    (ok (map-get? royalty-settings { choreography-id: choreography-id }))
)

;; Get performance record
(define-read-only (get-performance (choreography-id uint) (licensee principal) (performance-id uint))
    (ok (map-get? performance-history
        { choreography-id: choreography-id, licensee: licensee, performance-id: performance-id }))
)

;; Check if license is valid
(define-read-only (is-license-valid (choreography-id uint) (licensee principal))
    (match (map-get? performance-licenses { choreography-id: choreography-id, licensee: licensee })
        license (ok (and
            (<= block-height (get expires-at license))
            (or
                (is-eq (get max-performances license) u0)
                (< (get performance-count license) (get max-performances license))
            )
        ))
        (ok false)
    )
)

;; Get current choreography count
(define-read-only (get-choreography-count)
    (ok (var-get choreography-id-nonce))
)

;; Check if caller is owner of choreography
(define-read-only (is-owner (choreography-id uint) (caller principal))
    (match (map-get? choreographies { choreography-id: choreography-id })
        choreography (ok (is-eq caller (get owner choreography)))
        (ok false)
    )
)

;; private functions
;;

