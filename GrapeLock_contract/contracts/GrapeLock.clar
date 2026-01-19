;; title: GrapeLock
;; version: 1.0.0
;; summary: Collectible NFTs for fine wine vintages with authentication and provenance tracking
;; description: Issues collectible NFTs for fine wine vintages, securing authentication
;;              and immutable provenance data on-chain.

;; traits
;;

;; token definitions
(define-non-fungible-token wine-vintage uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-NOT-FOUND (err u101))
(define-constant ERR-ALREADY-EXISTS (err u102))
(define-constant ERR-NOT-OWNER (err u103))
(define-constant ERR-INVALID-VINTAGE (err u104))
(define-constant ERR-TRANSFER-FAILED (err u105))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var contract-paused bool false)

;; data maps

;; Wine metadata storage
(define-map wine-metadata uint {
    winery: (string-ascii 100),
    vintage-year: uint,
    grape-variety: (string-ascii 50),
    region: (string-ascii 100),
    bottle-count: uint,
    authentication-hash: (buff 32),
    minted-at: uint,
    certified-by: principal
})

;; Provenance records - tracks ownership and custody history
(define-map provenance-records { token-id: uint, record-index: uint } {
    timestamp: uint,
    from-principal: (optional principal),
    to-principal: principal,
    event-type: (string-ascii 20),
    notes: (string-ascii 200)
})

;; Track number of provenance records per token
(define-map provenance-count uint uint)

;; Authorized certifiers who can mint and authenticate wines
(define-map authorized-certifiers principal bool)

;; public functions

;; Add an authorized certifier (contract owner only)
(define-public (add-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-set authorized-certifiers certifier true))
    )
)

;; Remove an authorized certifier (contract owner only)
(define-public (remove-certifier (certifier principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (map-delete authorized-certifiers certifier))
    )
)

;; Mint a new wine vintage NFT (authorized certifiers only)
(define-public (mint-wine-vintage
    (recipient principal)
    (winery (string-ascii 100))
    (vintage-year uint)
    (grape-variety (string-ascii 50))
    (region (string-ascii 100))
    (bottle-count uint)
    (authentication-hash (buff 32)))
    (let
        (
            (token-id (+ (var-get last-token-id) u1))
        )
        ;; Check authorization
        (asserts! (or (is-eq tx-sender CONTRACT-OWNER)
                      (default-to false (map-get? authorized-certifiers tx-sender)))
                  ERR-NOT-AUTHORIZED)
        ;; Validate vintage year (reasonable range: 1800-2100)
        (asserts! (and (>= vintage-year u1800) (<= vintage-year u2100)) ERR-INVALID-VINTAGE)
        ;; Contract must not be paused
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)

        ;; Mint the NFT
        (try! (nft-mint? wine-vintage token-id recipient))

        ;; Store wine metadata
        (map-set wine-metadata token-id {
            winery: winery,
            vintage-year: vintage-year,
            grape-variety: grape-variety,
            region: region,
            bottle-count: bottle-count,
            authentication-hash: authentication-hash,
            minted-at: stacks-block-height,
            certified-by: tx-sender
        })

        ;; Initialize provenance with minting record
        (map-set provenance-records { token-id: token-id, record-index: u0 } {
            timestamp: stacks-block-height,
            from-principal: none,
            to-principal: recipient,
            event-type: "minted",
            notes: "Wine vintage NFT minted and authenticated"
        })
        (map-set provenance-count token-id u1)

        ;; Update last token ID
        (var-set last-token-id token-id)

        (ok token-id)
    )
)

;; Transfer wine NFT with provenance tracking
(define-public (transfer-wine (token-id uint) (sender principal) (recipient principal) (notes (string-ascii 200)))
    (let
        (
            (current-provenance-count (default-to u0 (map-get? provenance-count token-id)))
        )
        ;; Verify sender owns the token
        (asserts! (is-eq (some sender) (nft-get-owner? wine-vintage token-id)) ERR-NOT-OWNER)
        ;; Verify tx-sender is the owner (for security)
        (asserts! (is-eq tx-sender sender) ERR-NOT-AUTHORIZED)
        ;; Contract must not be paused
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)

        ;; Transfer the NFT
        (try! (nft-transfer? wine-vintage token-id sender recipient))

        ;; Add provenance record
        (map-set provenance-records { token-id: token-id, record-index: current-provenance-count } {
            timestamp: stacks-block-height,
            from-principal: (some sender),
            to-principal: recipient,
            event-type: "transfer",
            notes: notes
        })
        (map-set provenance-count token-id (+ current-provenance-count u1))

        (ok true)
    )
)

;; Add a custody event to provenance (e.g., storage location change, inspection)
(define-public (add-provenance-event (token-id uint) (event-type (string-ascii 20)) (notes (string-ascii 200)))
    (let
        (
            (owner (unwrap! (nft-get-owner? wine-vintage token-id) ERR-NOT-FOUND))
            (current-provenance-count (default-to u0 (map-get? provenance-count token-id)))
        )
        ;; Only owner can add provenance events
        (asserts! (is-eq tx-sender owner) ERR-NOT-OWNER)
        ;; Contract must not be paused
        (asserts! (not (var-get contract-paused)) ERR-NOT-AUTHORIZED)

        ;; Add provenance record
        (map-set provenance-records { token-id: token-id, record-index: current-provenance-count } {
            timestamp: stacks-block-height,
            from-principal: (some owner),
            to-principal: owner,
            event-type: event-type,
            notes: notes
        })
        (map-set provenance-count token-id (+ current-provenance-count u1))

        (ok current-provenance-count)
    )
)

;; Pause/unpause contract (owner only - emergency use)
(define-public (set-contract-paused (paused bool))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (ok (var-set contract-paused paused))
    )
)

;; read only functions

;; Get wine metadata
(define-read-only (get-wine-metadata (token-id uint))
    (map-get? wine-metadata token-id)
)

;; Get the owner of a wine NFT
(define-read-only (get-wine-owner (token-id uint))
    (nft-get-owner? wine-vintage token-id)
)

;; Get provenance record count for a token
(define-read-only (get-provenance-count (token-id uint))
    (default-to u0 (map-get? provenance-count token-id))
)

;; Get a specific provenance record
(define-read-only (get-provenance-record (token-id uint) (record-index uint))
    (map-get? provenance-records { token-id: token-id, record-index: record-index })
)

;; Get the last token ID minted
(define-read-only (get-last-token-id)
    (var-get last-token-id)
)

;; Check if a principal is an authorized certifier
(define-read-only (is-certifier (principal-to-check principal))
    (default-to false (map-get? authorized-certifiers principal-to-check))
)

;; Get contract pause status
(define-read-only (is-contract-paused)
    (var-get contract-paused)
)

;; Verify wine authenticity by comparing stored hash
(define-read-only (verify-wine-authenticity (token-id uint) (provided-hash (buff 32)))
    (match (map-get? wine-metadata token-id)
        wine-data (is-eq (get authentication-hash wine-data) provided-hash)
        false
    )
)

;; Get full wine certificate info (combines metadata with current owner)
(define-read-only (get-wine-certificate (token-id uint))
    (match (map-get? wine-metadata token-id)
        wine-data (some {
            token-id: token-id,
            current-owner: (nft-get-owner? wine-vintage token-id),
            winery: (get winery wine-data),
            vintage-year: (get vintage-year wine-data),
            grape-variety: (get grape-variety wine-data),
            region: (get region wine-data),
            bottle-count: (get bottle-count wine-data),
            authentication-hash: (get authentication-hash wine-data),
            minted-at: (get minted-at wine-data),
            certified-by: (get certified-by wine-data),
            provenance-records: (get-provenance-count token-id)
        })
        none
    )
)

;; private functions
;;
