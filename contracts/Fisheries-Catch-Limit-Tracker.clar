(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-insufficient-quota (err u103))
(define-constant err-invalid-amount (err u104))
(define-constant err-license-expired (err u105))
(define-constant err-license-suspended (err u106))
(define-constant err-invalid-species (err u107))
(define-constant err-season-closed (err u108))

(define-data-var fishing-season-open bool true)
(define-data-var current-season uint u1)

(define-map species-registry
    { species: (string-ascii 50) }
    { enabled: bool }
)

(define-map fishing-licenses
    { fisher: principal }
    {
        license-id: uint,
        issued-at: uint,
        expires-at: uint,
        status: (string-ascii 20),
        license-type: (string-ascii 50),
    }
)

(define-map species-quotas
    {
        species: (string-ascii 50),
        season: uint,
    }
    {
        total-quota: uint,
        remaining-quota: uint,
        min-size: uint,
        max-per-trip: uint,
    }
)

(define-map fisher-quotas
    {
        fisher: principal,
        species: (string-ascii 50),
        season: uint,
    }
    {
        allocated-quota: uint,
        used-quota: uint,
        trip-count: uint,
    }
)

(define-map catch-records
    { record-id: uint }
    {
        fisher: principal,
        species: (string-ascii 50),
        amount: uint,
        location: (string-ascii 100),
        timestamp: uint,
        verified: bool,
        season: uint,
    }
)

(define-map vessels
    { vessel-id: uint }
    {
        owner: principal,
        vessel-name: (string-ascii 100),
        registration: (string-ascii 50),
        capacity: uint,
        vessel-type: (string-ascii 50),
    }
)

(define-data-var next-record-id uint u1)
(define-data-var next-license-id uint u1)
(define-data-var next-vessel-id uint u1)

(define-public (issue-fishing-license
        (fisher principal)
        (license-type (string-ascii 50))
        (duration uint)
    )
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? fishing-licenses { fisher: fisher }))
            err-already-exists
        )
        (let (
                (license-id (var-get next-license-id))
                (current-block stacks-block-height)
                (expires-at (+ current-block duration))
            )
            (map-set fishing-licenses { fisher: fisher } {
                license-id: license-id,
                issued-at: current-block,
                expires-at: expires-at,
                status: "active",
                license-type: license-type,
            })
            (var-set next-license-id (+ license-id u1))
            (ok license-id)
        )
    )
)

(define-public (suspend-license (fisher principal))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let ((license-data (unwrap! (map-get? fishing-licenses { fisher: fisher }) err-not-found)))
            (map-set fishing-licenses { fisher: fisher }
                (merge license-data { status: "suspended" })
            )
            (ok true)
        )
    )
)

(define-public (register-species (species (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none (map-get? species-registry { species: species }))
            err-already-exists
        )
        (map-set species-registry { species: species } { enabled: true })
        (ok true)
    )
)

(define-public (disable-species (species (string-ascii 50)))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let ((species-data (unwrap! (map-get? species-registry { species: species })
                err-not-found
            )))
            (map-set species-registry { species: species }
                (merge species-data { enabled: false })
            )
            (ok true)
        )
    )
)

(define-public (set-species-quota
        (species (string-ascii 50))
        (total-quota uint)
        (min-size uint)
        (max-per-trip uint)
    )
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> total-quota u0) err-invalid-amount)
        (let (
                (current-season-id (var-get current-season))
                (species-data (unwrap! (map-get? species-registry { species: species })
                    err-invalid-species
                ))
            )
            (asserts! (get enabled species-data) err-invalid-species)
            (map-set species-quotas {
                species: species,
                season: current-season-id,
            } {
                total-quota: total-quota,
                remaining-quota: total-quota,
                min-size: min-size,
                max-per-trip: max-per-trip,
            })
            (ok true)
        )
    )
)

(define-public (allocate-fisher-quota
        (fisher principal)
        (species (string-ascii 50))
        (amount uint)
    )
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (> amount u0) err-invalid-amount)
        (let (
                (current-season-id (var-get current-season))
                (species-data (unwrap!
                    (map-get? species-quotas {
                        species: species,
                        season: current-season-id,
                    })
                    err-not-found
                ))
            )
            (asserts! (>= (get remaining-quota species-data) amount)
                err-insufficient-quota
            )
            (map-set fisher-quotas {
                fisher: fisher,
                species: species,
                season: current-season-id,
            } {
                allocated-quota: amount,
                used-quota: u0,
                trip-count: u0,
            })
            (map-set species-quotas {
                species: species,
                season: current-season-id,
            }
                (merge species-data { remaining-quota: (- (get remaining-quota species-data) amount) })
            )
            (ok true)
        )
    )
)

(define-public (record-catch
        (species (string-ascii 50))
        (amount uint)
        (location (string-ascii 100))
    )
    (begin
        (asserts! (var-get fishing-season-open) err-season-closed)
        (let (
                (fisher tx-sender)
                (current-season-id (var-get current-season))
                (record-id (var-get next-record-id))
                (species-reg-data (unwrap! (map-get? species-registry { species: species })
                    err-invalid-species
                ))
                (license-data (unwrap! (map-get? fishing-licenses { fisher: fisher })
                    err-not-found
                ))
                (fisher-quota-data (unwrap!
                    (map-get? fisher-quotas {
                        fisher: fisher,
                        species: species,
                        season: current-season-id,
                    })
                    err-not-found
                ))
                (species-data (unwrap!
                    (map-get? species-quotas {
                        species: species,
                        season: current-season-id,
                    })
                    err-not-found
                ))
            )
            (asserts! (get enabled species-reg-data) err-invalid-species)
            (asserts! (> amount u0) err-invalid-amount)
            (asserts! (is-eq (get status license-data) "active")
                err-license-suspended
            )
            (asserts! (> (get expires-at license-data) stacks-block-height)
                err-license-expired
            )
            (asserts! (<= amount (get max-per-trip species-data))
                err-invalid-amount
            )
            (asserts!
                (>=
                    (- (get allocated-quota fisher-quota-data)
                        (get used-quota fisher-quota-data)
                    )
                    amount
                )
                err-insufficient-quota
            )

            (map-set catch-records { record-id: record-id } {
                fisher: fisher,
                species: species,
                amount: amount,
                location: location,
                timestamp: stacks-block-height,
                verified: false,
                season: current-season-id,
            })

            (map-set fisher-quotas {
                fisher: fisher,
                species: species,
                season: current-season-id,
            }
                (merge fisher-quota-data {
                    used-quota: (+ (get used-quota fisher-quota-data) amount),
                    trip-count: (+ (get trip-count fisher-quota-data) u1),
                })
            )

            (var-set next-record-id (+ record-id u1))
            (ok record-id)
        )
    )
)

(define-public (verify-catch (record-id uint))
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let ((record-data (unwrap! (map-get? catch-records { record-id: record-id })
                err-not-found
            )))
            (map-set catch-records { record-id: record-id }
                (merge record-data { verified: true })
            )
            (ok true)
        )
    )
)

(define-public (register-vessel
        (owner principal)
        (vessel-name (string-ascii 100))
        (registration (string-ascii 50))
        (capacity uint)
        (vessel-type (string-ascii 50))
    )
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (let ((vessel-id (var-get next-vessel-id)))
            (map-set vessels { vessel-id: vessel-id } {
                owner: owner,
                vessel-name: vessel-name,
                registration: registration,
                capacity: capacity,
                vessel-type: vessel-type,
            })
            (var-set next-vessel-id (+ vessel-id u1))
            (ok vessel-id)
        )
    )
)

(define-public (toggle-fishing-season)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set fishing-season-open (not (var-get fishing-season-open)))
        (ok (var-get fishing-season-open))
    )
)

(define-public (start-new-season)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (var-set current-season (+ (var-get current-season) u1))
        (var-set fishing-season-open true)
        (ok (var-get current-season))
    )
)

(define-read-only (get-fishing-license (fisher principal))
    (map-get? fishing-licenses { fisher: fisher })
)

(define-read-only (get-species-quota (species (string-ascii 50)))
    (map-get? species-quotas {
        species: species,
        season: (var-get current-season),
    })
)

(define-read-only (get-fisher-quota
        (fisher principal)
        (species (string-ascii 50))
    )
    (map-get? fisher-quotas {
        fisher: fisher,
        species: species,
        season: (var-get current-season),
    })
)

(define-read-only (get-catch-record (record-id uint))
    (map-get? catch-records { record-id: record-id })
)

(define-read-only (get-vessel (vessel-id uint))
    (map-get? vessels { vessel-id: vessel-id })
)

(define-read-only (get-season-status)
    {
        current-season: (var-get current-season),
        season-open: (var-get fishing-season-open),
    }
)

(define-read-only (get-fisher-remaining-quota
        (fisher principal)
        (species (string-ascii 50))
    )
    (match (map-get? fisher-quotas {
        fisher: fisher,
        species: species,
        season: (var-get current-season),
    })
        quota-data (ok (- (get allocated-quota quota-data) (get used-quota quota-data)))
        err-not-found
    )
)

(define-read-only (is-license-valid (fisher principal))
    (match (map-get? fishing-licenses { fisher: fisher })
        license-data (and
            (is-eq (get status license-data) "active")
            (> (get expires-at license-data) stacks-block-height)
        )
        false
    )
)

(define-read-only (species-supported (species (string-ascii 50)))
    (match (map-get? species-registry { species: species })
        species-data (get enabled species-data)
        false
    )
)

(define-constant err-opd-not-future (err u109))
(define-constant err-opd-invalid-allowance (err u110))
(define-constant err-opd-not-found (err u111))
(define-constant err-opd-disabled (err u112))
(define-constant err-opd-expired (err u113))
(define-constant err-opd-exceeded (err u114))
(define-constant err-opd-invalid-quantity (err u115))

(define-map opd-delegations
    {
        fisher: principal,
        operator: principal,
    }
    {
        allowance: uint,
        used: uint,
        expires: uint,
        enabled: bool,
    }
)

(define-public (opd-delegate
        (operator principal)
        (allowance uint)
        (expires uint)
    )
    (begin
        (asserts! (> expires stacks-block-height) err-opd-not-future)
        (asserts! (> allowance u0) err-opd-invalid-allowance)
        (map-set opd-delegations {
            fisher: tx-sender,
            operator: operator,
        } {
            allowance: allowance,
            used: u0,
            expires: expires,
            enabled: true,
        })
        (ok true)
    )
)

(define-public (opd-revoke (operator principal))
    (let ((delegation-data (unwrap!
            (map-get? opd-delegations {
                fisher: tx-sender,
                operator: operator,
            })
            err-opd-not-found
        )))
        (map-set opd-delegations {
            fisher: tx-sender,
            operator: operator,
        }
            (merge delegation-data { enabled: false })
        )
        (ok true)
    )
)

(define-public (opd-record
        (fisher principal)
        (quantity uint)
    )
    (let ((delegation-data (unwrap!
            (map-get? opd-delegations {
                fisher: fisher,
                operator: tx-sender,
            })
            err-opd-not-found
        )))
        (asserts! (> quantity u0) err-opd-invalid-quantity)
        (asserts! (get enabled delegation-data) err-opd-disabled)
        (asserts! (> (get expires delegation-data) stacks-block-height)
            err-opd-expired
        )
        (asserts!
            (>= (- (get allowance delegation-data) (get used delegation-data))
                quantity
            )
            err-opd-exceeded
        )
        (map-set opd-delegations {
            fisher: fisher,
            operator: tx-sender,
        }
            (merge delegation-data { used: (+ (get used delegation-data) quantity) })
        )
        (ok true)
    )
)

(define-read-only (opd-get-delegation
        (fisher principal)
        (operator principal)
    )
    (map-get? opd-delegations {
        fisher: fisher,
        operator: operator,
    })
)

(define-read-only (opd-active
        (fisher principal)
        (operator principal)
    )
    (match (map-get? opd-delegations {
        fisher: fisher,
        operator: operator,
    })
        delegation-data (and
            (get enabled delegation-data)
            (> (get expires delegation-data) stacks-block-height)
        )
        false
    )
)

(define-read-only (opd-allowance-left
        (fisher principal)
        (operator principal)
    )
    (match (map-get? opd-delegations {
        fisher: fisher,
        operator: operator,
    })
        delegation-data (if (and
                (get enabled delegation-data)
                (> (get expires delegation-data) stacks-block-height)
            )
            (- (get allowance delegation-data) (get used delegation-data))
            u0
        )
        u0
    )
)
