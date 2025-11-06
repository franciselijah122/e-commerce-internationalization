;; E-commerce Internationalization Platform
;; Expansion platform with market research, localization services, payment integration, and logistics coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-already-exists (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-unauthorized (err u104))

;; Data Variables
(define-data-var platform-enabled bool true)

;; Data Maps
(define-map markets
    { market-id: uint }
    {
        country: (string-ascii 50),
        region: (string-ascii 50),
        status: (string-ascii 20),
        launch-date: uint,
        manager: principal
    }
)

(define-map market-research
    { market-id: uint }
    {
        population-size: uint,
        market-potential: uint,
        competition-level: uint,
        research-completed: bool,
        completed-at: uint
    }
)

(define-map localization-services
    { market-id: uint, service-type: (string-ascii 30) }
    {
        provider: principal,
        languages: (list 10 (string-ascii 20)),
        completion-percentage: uint,
        status: (string-ascii 20)
    }
)

(define-map payment-integrations
    { market-id: uint, provider: (string-ascii 50) }
    {
        integration-type: (string-ascii 30),
        currency: (string-ascii 10),
        fee-percentage: uint,
        active: bool,
        activated-at: uint
    }
)

(define-map logistics-coordination
    { market-id: uint }
    {
        shipping-partners: (list 5 (string-ascii 50)),
        warehouse-count: uint,
        avg-delivery-days: uint,
        customs-support: bool
    }
)

;; Read-only functions
(define-read-only (get-market (market-id uint))
    (ok (map-get? markets { market-id: market-id }))
)

(define-read-only (get-market-research (market-id uint))
    (ok (map-get? market-research { market-id: market-id }))
)

(define-read-only (get-localization-service (market-id uint) (service-type (string-ascii 30)))
    (ok (map-get? localization-services { market-id: market-id, service-type: service-type }))
)

(define-read-only (get-payment-integration (market-id uint) (provider (string-ascii 50)))
    (ok (map-get? payment-integrations { market-id: market-id, provider: provider }))
)

(define-read-only (get-logistics (market-id uint))
    (ok (map-get? logistics-coordination { market-id: market-id }))
)

(define-read-only (is-platform-enabled)
    (ok (var-get platform-enabled))
)

;; Public functions
(define-public (create-market (market-id uint) (country (string-ascii 50)) (region (string-ascii 50)) (launch-date uint))
    (let ((existing (map-get? markets { market-id: market-id })))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (asserts! (is-none existing) err-already-exists)
        (ok (map-set markets
            { market-id: market-id }
            {
                country: country,
                region: region,
                status: "planning",
                launch-date: launch-date,
                manager: tx-sender
            }
        ))
    )
)

(define-public (update-market-research (market-id uint) (population-size uint) (market-potential uint) (competition-level uint))
    (begin
        (asserts! (is-some (map-get? markets { market-id: market-id })) err-not-found)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set market-research
            { market-id: market-id }
            {
                population-size: population-size,
                market-potential: market-potential,
                competition-level: competition-level,
                research-completed: true,
                completed-at: stacks-block-height
            }
        ))
    )
)

(define-public (add-localization-service (market-id uint) (service-type (string-ascii 30)) (languages (list 10 (string-ascii 20))))
    (begin
        (asserts! (is-some (map-get? markets { market-id: market-id })) err-not-found)
        (ok (map-set localization-services
            { market-id: market-id, service-type: service-type }
            {
                provider: tx-sender,
                languages: languages,
                completion-percentage: u0,
                status: "initiated"
            }
        ))
    )
)

(define-public (update-localization-progress (market-id uint) (service-type (string-ascii 30)) (completion-percentage uint))
    (let ((service (unwrap! (map-get? localization-services { market-id: market-id, service-type: service-type }) err-not-found)))
        (asserts! (is-eq tx-sender (get provider service)) err-unauthorized)
        (asserts! (<= completion-percentage u100) err-invalid-status)
        (ok (map-set localization-services
            { market-id: market-id, service-type: service-type }
            (merge service { 
                completion-percentage: completion-percentage,
                status: (if (is-eq completion-percentage u100) "completed" "in-progress")
            })
        ))
    )
)

(define-public (integrate-payment-provider (market-id uint) (provider (string-ascii 50)) (integration-type (string-ascii 30)) (currency (string-ascii 10)) (fee-percentage uint))
    (begin
        (asserts! (is-some (map-get? markets { market-id: market-id })) err-not-found)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set payment-integrations
            { market-id: market-id, provider: provider }
            {
                integration-type: integration-type,
                currency: currency,
                fee-percentage: fee-percentage,
                active: true,
                activated-at: stacks-block-height
            }
        ))
    )
)

(define-public (setup-logistics (market-id uint) (shipping-partners (list 5 (string-ascii 50))) (warehouse-count uint) (avg-delivery-days uint) (customs-support bool))
    (begin
        (asserts! (is-some (map-get? markets { market-id: market-id })) err-not-found)
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set logistics-coordination
            { market-id: market-id }
            {
                shipping-partners: shipping-partners,
                warehouse-count: warehouse-count,
                avg-delivery-days: avg-delivery-days,
                customs-support: customs-support
            }
        ))
    )
)

(define-public (update-market-status (market-id uint) (new-status (string-ascii 20)))
    (let ((market (unwrap! (map-get? markets { market-id: market-id }) err-not-found)))
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (map-set markets
            { market-id: market-id }
            (merge market { status: new-status })
        ))
    )
)

(define-public (toggle-platform)
    (begin
        (asserts! (is-eq tx-sender contract-owner) err-owner-only)
        (ok (var-set platform-enabled (not (var-get platform-enabled))))
    )
)

