;; title: deedToken
;; version: 1.0.0
;; summary: Non-fungible DeedToken for on-chain real estate ownership
;; description: Mints DeedTokens representing real estate ownership with atomic
;; title transfers validated by an oracle of existing land registries.

;; traits
;; Define SIP-009 NFT trait for compatibility
(define-trait nft-trait
  (
    (get-last-token-id () (response uint uint))
    (get-token-uri (uint) (response (optional (string-ascii 256)) uint))
    (get-owner (uint) (response (optional principal) uint))
    (transfer (uint principal principal) (response bool uint))
  )
)

;; token definitions
(define-non-fungible-token deed-token uint)

;; constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-token-owner (err u101))
(define-constant err-token-exists (err u102))
(define-constant err-token-not-found (err u103))
(define-constant err-not-oracle (err u104))
(define-constant err-transfer-not-validated (err u105))
(define-constant err-deed-frozen (err u106))
(define-constant err-invalid-registry-id (err u107))

;; data vars
(define-data-var last-token-id uint u0)
(define-data-var oracle-address principal contract-owner)

;; data maps
;; Store deed metadata
(define-map deed-metadata
  uint
  {
    property-address: (string-ascii 256),
    registry-id: (string-ascii 128),
    square-footage: uint,
    validated: bool,
    frozen: bool
  }
)

;; Track oracle validations
(define-map oracle-validations
  { token-id: uint, registry-id: (string-ascii 128) }
  { validated-at: uint, validator: principal }
)

;; Track pending transfers requiring oracle validation
(define-map pending-transfers
  uint
  { from: principal, to: principal, validated: bool }
)

;; public functions

;; Get the last token ID minted
(define-read-only (get-last-token-id)
  (ok (var-get last-token-id))
)

;; Get token URI (SIP-009 compliance)
(define-read-only (get-token-uri (token-id uint))
  (ok (some (concat "ipfs://deed-token/" (uint-to-ascii token-id))))
)

;; Get owner of a token (SIP-009 compliance)
(define-read-only (get-owner (token-id uint))
  (ok (nft-get-owner? deed-token token-id))
)

;; Get deed metadata
(define-read-only (get-deed-metadata (token-id uint))
  (ok (map-get? deed-metadata token-id))
)

;; Get oracle validation status
(define-read-only (get-validation-status (token-id uint) (registry-id (string-ascii 128)))
  (ok (map-get? oracle-validations { token-id: token-id, registry-id: registry-id }))
)

;; Get pending transfer details
(define-read-only (get-pending-transfer (token-id uint))
  (ok (map-get? pending-transfers token-id))
)

;; Check if deed is frozen
(define-read-only (is-deed-frozen (token-id uint))
  (match (map-get? deed-metadata token-id)
    metadata (ok (get frozen metadata))
    (ok false)
  )
)

;; Mint new deed token (oracle only)
(define-public (mint-deed
  (recipient principal)
  (property-address (string-ascii 256))
  (registry-id (string-ascii 128))
  (square-footage uint)
)
  (let
    (
      (token-id (+ (var-get last-token-id) u1))
    )
    ;; Only oracle can mint
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-not-oracle)
    ;; Validate registry ID is not empty
    (asserts! (> (len registry-id) u0) err-invalid-registry-id)

    ;; Mint the NFT
    (try! (nft-mint? deed-token token-id recipient))

    ;; Store metadata
    (map-set deed-metadata token-id {
      property-address: property-address,
      registry-id: registry-id,
      square-footage: square-footage,
      validated: true,
      frozen: false
    })

    ;; Record oracle validation
    (map-set oracle-validations
      { token-id: token-id, registry-id: registry-id }
      { validated-at: stacks-block-height, validator: tx-sender }
    )

    ;; Update last token ID
    (var-set last-token-id token-id)

    (ok token-id)
  )
)

;; Initiate transfer (requires oracle validation for atomic transfer)
(define-public (initiate-transfer (token-id uint) (recipient principal))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? deed-token token-id) err-token-not-found))
      (metadata (unwrap! (map-get? deed-metadata token-id) err-token-not-found))
    )
    ;; Only token owner can initiate transfer
    (asserts! (is-eq tx-sender token-owner) err-not-token-owner)
    ;; Check deed is not frozen
    (asserts! (not (get frozen metadata)) err-deed-frozen)

    ;; Create pending transfer
    (map-set pending-transfers token-id {
      from: tx-sender,
      to: recipient,
      validated: false
    })

    (ok true)
  )
)

;; Validate and execute transfer (oracle only)
(define-public (validate-and-transfer (token-id uint))
  (let
    (
      (pending (unwrap! (map-get? pending-transfers token-id) err-transfer-not-validated))
      (metadata (unwrap! (map-get? deed-metadata token-id) err-token-not-found))
    )
    ;; Only oracle can validate
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-not-oracle)
    ;; Check deed is not frozen
    (asserts! (not (get frozen metadata)) err-deed-frozen)

    ;; Execute the transfer
    (try! (nft-transfer? deed-token token-id (get from pending) (get to pending)))

    ;; Update validation record
    (map-set oracle-validations
      { token-id: token-id, registry-id: (get registry-id metadata) }
      { validated-at: stacks-block-height, validator: tx-sender }
    )

    ;; Clear pending transfer
    (map-delete pending-transfers token-id)

    (ok true)
  )
)

;; Direct transfer (SIP-009 compliance, requires oracle validation)
(define-public (transfer (token-id uint) (sender principal) (recipient principal))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? deed-token token-id) err-token-not-found))
      (metadata (unwrap! (map-get? deed-metadata token-id) err-token-not-found))
    )
    ;; Verify sender is the owner
    (asserts! (is-eq sender token-owner) err-not-token-owner)
    ;; Only oracle can execute direct transfers
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-not-oracle)
    ;; Check deed is not frozen
    (asserts! (not (get frozen metadata)) err-deed-frozen)

    ;; Execute transfer
    (try! (nft-transfer? deed-token token-id sender recipient))

    ;; Update validation record
    (map-set oracle-validations
      { token-id: token-id, registry-id: (get registry-id metadata) }
      { validated-at: stacks-block-height, validator: tx-sender }
    )

    (ok true)
  )
)

;; Freeze/unfreeze deed (oracle only, for disputed properties)
(define-public (set-deed-frozen (token-id uint) (frozen bool))
  (let
    (
      (metadata (unwrap! (map-get? deed-metadata token-id) err-token-not-found))
    )
    ;; Only oracle can freeze
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-not-oracle)

    ;; Update frozen status
    (map-set deed-metadata token-id (merge metadata { frozen: frozen }))

    (ok true)
  )
)

;; Update oracle address (contract owner only)
(define-public (set-oracle-address (new-oracle principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (var-set oracle-address new-oracle)
    (ok true)
  )
)

;; Get current oracle address
(define-read-only (get-oracle-address)
  (ok (var-get oracle-address))
)

;; Burn deed token (oracle only, for invalidated properties)
(define-public (burn-deed (token-id uint))
  (let
    (
      (token-owner (unwrap! (nft-get-owner? deed-token token-id) err-token-not-found))
    )
    ;; Only oracle can burn
    (asserts! (is-eq tx-sender (var-get oracle-address)) err-not-oracle)

    ;; Burn the NFT
    (try! (nft-burn? deed-token token-id token-owner))

    ;; Remove metadata
    (map-delete deed-metadata token-id)

    (ok true)
  )
)

;; private functions

;; Helper function to convert uint to ascii string
(define-read-only (uint-to-ascii (value uint))
  (if (<= value u9)
    (unwrap-panic (element-at "0123456789" value))
    (get r (fold concat-digit
      0x000000000000000000000000000000000000000000000000000000000000000000000000
      { v: value, r: "" }))
  )
)

(define-private (concat-digit (i (buff 1)) (d { v: uint, r: (string-ascii 39) }))
  (if (> (get v d) u0)
    {
      v: (/ (get v d) u10),
      r: (unwrap-panic (as-max-len?
        (concat (unwrap-panic (element-at "0123456789" (mod (get v d) u10))) (get r d))
        u39))
    }
    d
  )
)
