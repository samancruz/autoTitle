;; title: autoTitle
;; version: 1.0.0
;; summary: Vehicle ownership NFT system for tokenized title management
;; description: Tokenizes vehicle ownership as an NFT, providing an immutable
;; on-chain record for title provenance and facilitating trustless transfer settlement.

;; traits
;; Define SIP-009 NFT trait
(define-trait nft-trait
  (
    (get-last-token-id () (response uint uint))
    (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
    (get-owner (uint) (response (optional principal) uint))
    (transfer (uint principal principal) (response bool uint))
  )
)

;; token definitions
(define-non-fungible-token vehicle-title uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-vehicle-exists (err u102))
(define-constant err-vehicle-not-found (err u103))
(define-constant err-transfer-failed (err u104))
(define-constant err-invalid-vin (err u105))
(define-constant err-unauthorized (err u106))

;; data vars
(define-data-var last-token-id uint u0)

;; data maps
;; Vehicle information storage
(define-map vehicles
  uint
  {
    vin: (string-ascii 17),
    make: (string-ascii 50),
    model: (string-ascii 50),
    year: uint,
    minted-at: uint,
    minted-by: principal
  }
)

;; Map VIN to token ID for lookups
(define-map vin-to-token-id (string-ascii 17) uint)

;; Transfer history for provenance tracking
(define-map transfer-history
  { token-id: uint, transfer-index: uint }
  {
    from: principal,
    to: principal,
    timestamp: uint,
    block-height: uint
  }
)

;; Track number of transfers per token
(define-map transfer-count uint uint)

;; Authorized registrars who can mint new titles
(define-map authorized-registrars principal bool)

;; public functions

;; Initialize contract owner as authorized registrar
(map-set authorized-registrars contract-owner true)

;; Add or remove authorized registrars (contract owner only)
(define-public (set-registrar (registrar principal) (authorized bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (ok (map-set authorized-registrars registrar authorized))
  )
)

;; Mint a new vehicle title NFT
(define-public (mint-vehicle-title
  (vin (string-ascii 17))
  (make (string-ascii 50))
  (model (string-ascii 50))
  (year uint)
  (owner principal))
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
    )
    ;; Verify caller is authorized registrar
    (asserts! (default-to false (map-get? authorized-registrars tx-sender)) err-unauthorized)

    ;; Verify VIN length (standard VIN is 17 characters)
    (asserts! (is-eq (len vin) u17) err-invalid-vin)

    ;; Verify vehicle doesn't already exist
    (asserts! (is-none (map-get? vin-to-token-id vin)) err-vehicle-exists)

    ;; Mint the NFT
    (try! (nft-mint? vehicle-title token-id owner))

    ;; Store vehicle information
    (map-set vehicles token-id {
      vin: vin,
      make: make,
      model: model,
      year: year,
      minted-at: stacks-block-height,
      minted-by: tx-sender
    })

    ;; Map VIN to token ID
    (map-set vin-to-token-id vin token-id)

    ;; Initialize transfer count
    (map-set transfer-count token-id u0)

    ;; Record initial "transfer" (minting event)
    (map-set transfer-history
      { token-id: token-id, transfer-index: u0 }
      {
        from: tx-sender,
        to: owner,
        timestamp: stacks-block-height,
        block-height: stacks-block-height
      }
    )

    ;; Update last token ID
    (var-set last-token-id token-id)

    (ok token-id)
  )
)

;; Transfer vehicle title to new owner
(define-public (transfer-title (token-id uint) (sender principal) (recipient principal))
  (let
    (
      (current-transfer-count (default-to u0 (map-get? transfer-count token-id)))
      (new-transfer-count (+ current-transfer-count u1))
    )
    ;; Verify sender owns the token
    (asserts! (is-eq (some sender) (nft-get-owner? vehicle-title token-id)) err-not-token-owner)

    ;; Transfer the NFT
    (try! (nft-transfer? vehicle-title token-id sender recipient))

    ;; Record transfer in history
    (map-set transfer-history
      { token-id: token-id, transfer-index: new-transfer-count }
      {
        from: sender,
        to: recipient,
        timestamp: stacks-block-height,
        block-height: stacks-block-height
      }
    )

    ;; Update transfer count
    (map-set transfer-count token-id new-transfer-count)

    (ok true)
  )
)

;; Burn a vehicle title (e.g., for totaled/scrapped vehicles)
;; Only contract owner or authorized registrar can burn
(define-public (burn-title (token-id uint))
  (let
    (
      (owner (unwrap! (nft-get-owner? vehicle-title token-id) err-vehicle-not-found))
    )
    ;; Verify caller is authorized
    (asserts!
      (or
        (is-eq tx-sender contract-owner)
        (default-to false (map-get? authorized-registrars tx-sender))
      )
      err-unauthorized
    )

    ;; Burn the NFT
    (try! (nft-burn? vehicle-title token-id owner))

    (ok true)
  )
)

;; read only functions

;; Get vehicle information by token ID
(define-read-only (get-vehicle-info (token-id uint))
  (map-get? vehicles token-id)
)

;; Get token ID by VIN
(define-read-only (get-token-by-vin (vin (string-ascii 17)))
  (map-get? vin-to-token-id vin)
)

;; Get transfer history entry
(define-read-only (get-transfer-record (token-id uint) (transfer-index uint))
  (map-get? transfer-history { token-id: token-id, transfer-index: transfer-index })
)

;; Get total number of transfers for a token
(define-read-only (get-transfer-count (token-id uint))
  (default-to u0 (map-get? transfer-count token-id))
)

;; Check if principal is authorized registrar
(define-read-only (is-authorized-registrar (registrar principal))
  (default-to false (map-get? authorized-registrars registrar))
)

;; Get last minted token ID
(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

;; Get owner of a vehicle title
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? vehicle-title token-id))
)

;; Get token URI (required by NFT trait)
(define-read-only (get-token-uri (token-id uint))
  (ok none)
)

;; NFT trait required functions
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (transfer-title token-id sender recipient)
)

;; private functions

;; Validation helper for VIN format (basic check)
(define-private (is-valid-vin (vin (string-ascii 17)))
  (is-eq (len vin) u17)
)
