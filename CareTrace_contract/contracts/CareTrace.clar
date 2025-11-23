;; title: CareTrace
;; version: 1.0.0
;; summary: Medical Device Certification NFT and Recall Management System
;; description: Tokenizes medical device certification data as NFTs, enabling rapid,
;;              auditable recall management via smart contracts on Stacks blockchain.

;; traits
;; Define SIP-009 NFT trait inline for compatibility
(define-trait nft-trait
    (
        ;; Last token ID, limited to uint range
        (get-last-token-id () (response uint uint))

        ;; URI for metadata associated with the token
        (get-token-uri (uint) (response (optional (string-utf8 256)) uint))

        ;; Owner of a given token identifier
        (get-owner (uint) (response (optional principal) uint))

        ;; Transfer from the sender to a new principal
        (transfer (uint principal principal) (response bool uint))
    )
)

;; token definitions
(define-non-fungible-token medical-device-cert uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-DEVICE-RECALLED (err u103))
(define-constant ERR-INVALID-CERTIFICATION (err u104))
(define-constant ERR-CERTIFICATION-EXPIRED (err u105))
(define-constant ERR-NOT-MANUFACTURER (err u106))

;; data vars
(define-data-var last-cert-id uint u0)
(define-data-var contract-paused bool false)

;; data maps
;; Store detailed certification information
(define-map certifications
    uint
    {
        device-id: (string-ascii 64),
        manufacturer: principal,
        device-name: (string-utf8 256),
        certification-date: uint,
        expiry-date: uint,
        certification-body: (string-ascii 128),
        device-category: (string-ascii 64),
        lot-number: (string-ascii 64),
        is-recalled: bool,
        metadata-uri: (string-utf8 256)
    }
)

;; Track recall information
(define-map recalls
    uint
    {
        recall-date: uint,
        recall-reason: (string-utf8 512),
        severity-level: (string-ascii 32),
        recalled-by: principal,
        affected-lots: (list 50 (string-ascii 64))
    }
)

;; Authorized certifiers who can mint certifications
(define-map authorized-certifiers principal bool)

;; Authorized recall managers
(define-map recall-managers principal bool)

;; Track devices by manufacturer for easy querying
(define-map manufacturer-devices
    principal
    (list 1000 uint)
)

;; Track certification history and transfers
(define-map certification-history
    uint
    (list 100 {event-type: (string-ascii 32), timestamp: uint, actor: principal})
)

;; public functions

;; SIP-009 NFT Standard Functions
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
    (begin
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        (asserts! (not (get-contract-paused)) ERR-NOT-AUTHORIZED)
        (let ((cert (unwrap! (get-certification token-id) ERR-NOT-FOUND)))
            (asserts! (not (get is-recalled cert)) ERR-DEVICE-RECALLED)
            (try! (nft-transfer? medical-device-cert token-id sender recipient))
            (add-history-event token-id "TRANSFER" tx-sender)
            (ok true)
        )
    )
)

(define-read-only (get-last-token-id)
    (ok (var-get last-cert-id))
)

(define-read-only (get-token-uri (token-id uint))
    (ok (some (get metadata-uri (unwrap! (get-certification token-id) ERR-NOT-FOUND))))
)

(define-read-only (get-owner (token-id uint))
    (ok (nft-get-owner? medical-device-cert token-id))
)

;; Administrative Functions
(define-public (add-authorized-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-certifiers certifier true))
    )
)

(define-public (remove-authorized-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-delete authorized-certifiers certifier))
    )
)

(define-public (add-recall-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set recall-managers manager true))
    )
)

(define-public (remove-recall-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-delete recall-managers manager))
    )
)

(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (var-set contract-paused paused))
    )
)

;; Certification Minting
(define-public (mint-certification
    (device-id (string-ascii 64))
    (manufacturer principal)
    (device-name (string-utf8 256))
    (certification-date uint)
    (expiry-date uint)
    (certification-body (string-ascii 128))
    (device-category (string-ascii 64))
    (lot-number (string-ascii 64))
    (metadata-uri (string-utf8 256))
)
    (let
        (
            (new-cert-id (+ (var-get last-cert-id) u1))
        )
        (asserts! (or (is-authorized-certifier tx-sender) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get-contract-paused)) ERR-NOT-AUTHORIZED)
        (asserts! (> expiry-date certification-date) ERR-INVALID-CERTIFICATION)

        ;; Mint the NFT to the manufacturer
        (try! (nft-mint? medical-device-cert new-cert-id manufacturer))

        ;; Store certification data
        (map-set certifications new-cert-id {
            device-id: device-id,
            manufacturer: manufacturer,
            device-name: device-name,
            certification-date: certification-date,
            expiry-date: expiry-date,
            certification-body: certification-body,
            device-category: device-category,
            lot-number: lot-number,
            is-recalled: false,
            metadata-uri: metadata-uri
        })

        ;; Add to manufacturer's device list
        (update-manufacturer-devices manufacturer new-cert-id)

        ;; Add history event
        (add-history-event new-cert-id "MINT" tx-sender)

        ;; Update last cert ID
        (var-set last-cert-id new-cert-id)

        (ok new-cert-id)
    )
)

;; Recall Management
(define-public (initiate-recall
    (cert-id uint)
    (recall-reason (string-utf8 512))
    (severity-level (string-ascii 32))
    (affected-lots (list 50 (string-ascii 64)))
)
    (let
        (
            (cert (unwrap! (get-certification cert-id) ERR-NOT-FOUND))
        )
        (asserts! (or (is-recall-manager tx-sender) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        (asserts! (not (get is-recalled cert)) ERR-DEVICE-RECALLED)

        ;; Mark certification as recalled
        (map-set certifications cert-id (merge cert {is-recalled: true}))

        ;; Store recall information
        (map-set recalls cert-id {
            recall-date: stacks-block-height,
            recall-reason: recall-reason,
            severity-level: severity-level,
            recalled-by: tx-sender,
            affected-lots: affected-lots
        })

        ;; Add history event
        (add-history-event cert-id "RECALL" tx-sender)

        (ok true)
    )
)

;; Batch recall by lot number
(define-public (batch-recall-by-lot
    (lot-number (string-ascii 64))
    (recall-reason (string-utf8 512))
    (severity-level (string-ascii 32))
)
    (begin
        (asserts! (or (is-recall-manager tx-sender) (is-eq tx-sender CONTRACT-OWNER)) ERR-NOT-AUTHORIZED)
        ;; Note: Actual batch processing would require iteration in a real implementation
        ;; This is a placeholder that would need to be called for each cert-id
        (ok true)
    )
)

;; Update certification metadata URI
(define-public (update-metadata-uri (cert-id uint) (new-uri (string-utf8 256)))
    (let
        (
            (cert (unwrap! (get-certification cert-id) ERR-NOT-FOUND))
        )
        (asserts! (is-eq tx-sender (get manufacturer cert)) ERR-NOT-MANUFACTURER)
        (asserts! (not (get is-recalled cert)) ERR-DEVICE-RECALLED)

        (map-set certifications cert-id (merge cert {metadata-uri: new-uri}))
        (add-history-event cert-id "UPDATE_METADATA" tx-sender)

        (ok true)
    )
)

;; read only functions

(define-read-only (get-certification (cert-id uint))
    (map-get? certifications cert-id)
)

(define-read-only (get-recall-info (cert-id uint))
    (map-get? recalls cert-id)
)

(define-read-only (is-device-recalled (cert-id uint))
    (match (get-certification cert-id)
        cert (ok (get is-recalled cert))
        ERR-NOT-FOUND
    )
)

(define-read-only (is-certification-valid (cert-id uint))
    (match (get-certification cert-id)
        cert (ok (and
            (not (get is-recalled cert))
            (>= (get expiry-date cert) stacks-block-height)
        ))
        ERR-NOT-FOUND
    )
)

(define-read-only (is-authorized-certifier (address principal))
    (default-to false (map-get? authorized-certifiers address))
)

(define-read-only (is-recall-manager (address principal))
    (default-to false (map-get? recall-managers address))
)

(define-read-only (get-manufacturer-devices (manufacturer principal))
    (default-to (list) (map-get? manufacturer-devices manufacturer))
)

(define-read-only (get-certification-history (cert-id uint))
    (default-to (list) (map-get? certification-history cert-id))
)

(define-read-only (get-contract-paused)
    (var-get contract-paused)
)

(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)

;; private functions

(define-private (update-manufacturer-devices (manufacturer principal) (cert-id uint))
    (let
        (
            (current-devices (default-to (list) (map-get? manufacturer-devices manufacturer)))
        )
        (map-set manufacturer-devices manufacturer (unwrap-panic (as-max-len? (append current-devices cert-id) u1000)))
    )
)

(define-private (add-history-event (cert-id uint) (event-type (string-ascii 32)) (actor principal))
    (let
        (
            (current-history (default-to (list) (map-get? certification-history cert-id)))
            (new-event {event-type: event-type, timestamp: stacks-block-height, actor: actor})
        )
        (map-set certification-history cert-id
            (unwrap-panic (as-max-len? (append current-history new-event) u100))
        )
    )
)

;; Initialize contract owner as authorized certifier and recall manager
(map-set authorized-certifiers CONTRACT-OWNER true)
(map-set recall-managers CONTRACT-OWNER true)
