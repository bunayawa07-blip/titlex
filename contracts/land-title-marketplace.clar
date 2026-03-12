;; TitleX - Blockchain Land Title Marketplace
;; A decentralized platform for secure property title registration, transfer, and verification

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-already-exists (err u103))
(define-constant err-invalid-price (err u104))
(define-constant err-not-listed (err u105))
(define-constant err-already-listed (err u106))
(define-constant err-invalid-offer (err u107))
(define-constant err-offer-not-found (err u108))
(define-constant err-invalid-status (err u109))
(define-constant err-transfer-failed (err u110))
(define-constant err-invalid-area (err u111))
(define-constant err-invalid-location (err u112))

;; Data Variables
(define-data-var property-id-nonce uint u0)
(define-data-var offer-id-nonce uint u0)
(define-data-var total-properties uint u0)
(define-data-var total-listings uint u0)
(define-data-var total-transfers uint u0)
(define-data-var platform-fee-percentage uint u2) ;; 2% platform fee

;; Data Maps

;; Property title storage
(define-map properties
  { property-id: uint }
  {
    owner: principal,
    location: (string-ascii 256),
    area: uint,
    property-type: (string-ascii 50),
    registration-block: uint,
    verification-status: bool,
    last-transfer-block: uint,
    total-transfers: uint
  }
)

;; Marketplace listings
(define-map listings
  { property-id: uint }
  {
    seller: principal,
    price: uint,
    listed-at-block: uint,
    status: (string-ascii 20)
  }
)

;; Offers on properties
(define-map offers
  { offer-id: uint }
  {
    property-id: uint,
    buyer: principal,
    offer-amount: uint,
    offered-at-block: uint,
    status: (string-ascii 20)
  }
)

;; Property to active offer mapping
(define-map property-offers
  { property-id: uint, buyer: principal }
  { offer-id: uint }
)

;; Transfer history
(define-map transfer-history
  { property-id: uint, transfer-count: uint }
  {
    from: principal,
    to: principal,
    price: uint,
    transfer-block: uint
  }
)

;; Property verification records
(define-map verification-records
  { property-id: uint }
  {
    verified-by: principal,
    verified-at-block: uint,
    verification-notes: (string-ascii 256)
  }
)

;; User property count
(define-map user-property-count
  { owner: principal }
  { count: uint }
)

;; Read-only functions

;; Get property details
(define-read-only (get-property (property-id uint))
  (map-get? properties { property-id: property-id })
)

;; Get listing details
(define-read-only (get-listing (property-id uint))
  (map-get? listings { property-id: property-id })
)

;; Get offer details
(define-read-only (get-offer (offer-id uint))
  (map-get? offers { offer-id: offer-id })
)

;; Get user's property count
(define-read-only (get-user-property-count (owner principal))
  (default-to 
    { count: u0 }
    (map-get? user-property-count { owner: owner })
  )
)

;; Check if property is listed
(define-read-only (is-property-listed (property-id uint))
  (match (map-get? listings { property-id: property-id })
    listing (is-eq (get status listing) "active")
    false
  )
)

;; Get property owner
(define-read-only (get-property-owner (property-id uint))
  (match (map-get? properties { property-id: property-id })
    property (some (get owner property))
    none
  )
)

;; Get transfer history
(define-read-only (get-transfer-history (property-id uint) (transfer-count uint))
  (map-get? transfer-history { property-id: property-id, transfer-count: transfer-count })
)

;; Get verification record
(define-read-only (get-verification-record (property-id uint))
  (map-get? verification-records { property-id: property-id })
)

;; Get platform statistics
(define-read-only (get-platform-stats)
  {
    total-properties: (var-get total-properties),
    total-listings: (var-get total-listings),
    total-transfers: (var-get total-transfers),
    platform-fee: (var-get platform-fee-percentage)
  }
)

;; Get current property ID nonce
(define-read-only (get-property-id-nonce)
  (var-get property-id-nonce)
)

;; Get current offer ID nonce
(define-read-only (get-offer-id-nonce)
  (var-get offer-id-nonce)
)

;; Private functions

;; Increment user property count
(define-private (increment-user-property-count (owner principal))
  (let
    (
      (current-count (get count (get-user-property-count owner)))
    )
    (map-set user-property-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
  )
)

;; Decrement user property count
(define-private (decrement-user-property-count (owner principal))
  (let
    (
      (current-count (get count (get-user-property-count owner)))
    )
    (if (> current-count u0)
      (map-set user-property-count
        { owner: owner }
        { count: (- current-count u1) }
      )
      false
    )
  )
)

;; Calculate platform fee
(define-private (calculate-platform-fee (price uint))
  (/ (* price (var-get platform-fee-percentage)) u100)
)

;; Public functions

;; Register a new property
(define-public (register-property (location (string-ascii 256)) (area uint) (property-type (string-ascii 50)))
  (let
    (
      (new-property-id (+ (var-get property-id-nonce) u1))
    )
    (asserts! (> area u0) err-invalid-area)
    (asserts! (> (len location) u0) err-invalid-location)
    
    (map-set properties
      { property-id: new-property-id }
      {
        owner: tx-sender,
        location: location,
        area: area,
        property-type: property-type,
        registration-block: stacks-block-height,
        verification-status: false,
        last-transfer-block: stacks-block-height,
        total-transfers: u0
      }
    )
    
    (var-set property-id-nonce new-property-id)
    (var-set total-properties (+ (var-get total-properties) u1))
    (increment-user-property-count tx-sender)
    
    (ok new-property-id)
  )
)

;; Verify a property (only contract owner)
(define-public (verify-property (property-id uint) (notes (string-ascii 256)))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    
    (map-set properties
      { property-id: property-id }
      (merge property { verification-status: true })
    )
    
    (map-set verification-records
      { property-id: property-id }
      {
        verified-by: tx-sender,
        verified-at-block: stacks-block-height,
        verification-notes: notes
      }
    )
    
    (ok true)
  )
)

;; List property for sale
(define-public (list-property-for-sale (property-id uint) (price uint))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (> price u0) err-invalid-price)
    (asserts! (not (is-property-listed property-id)) err-already-listed)
    
    (map-set listings
      { property-id: property-id }
      {
        seller: tx-sender,
        price: price,
        listed-at-block: stacks-block-height,
        status: "active"
      }
    )
    
    (var-set total-listings (+ (var-get total-listings) u1))
    (ok true)
  )
)

;; Update listing price
(define-public (update-listing-price (property-id uint) (new-price uint))
  (let
    (
      (listing (unwrap! (map-get? listings { property-id: property-id }) err-not-listed))
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status listing) "active") err-invalid-status)
    (asserts! (> new-price u0) err-invalid-price)
    
    (map-set listings
      { property-id: property-id }
      (merge listing { price: new-price })
    )
    
    (ok true)
  )
)

;; Cancel listing
(define-public (cancel-listing (property-id uint))
  (let
    (
      (listing (unwrap! (map-get? listings { property-id: property-id }) err-not-listed))
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status listing) "active") err-invalid-status)
    
    (map-set listings
      { property-id: property-id }
      (merge listing { status: "cancelled" })
    )
    
    (ok true)
  )
)

;; Make an offer on a property
(define-public (make-offer (property-id uint) (offer-amount uint))
  (let
    (
      (listing (unwrap! (map-get? listings { property-id: property-id }) err-not-listed))
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (new-offer-id (+ (var-get offer-id-nonce) u1))
    )
    (asserts! (is-eq (get status listing) "active") err-not-listed)
    (asserts! (not (is-eq (get owner property) tx-sender)) err-unauthorized)
    (asserts! (> offer-amount u0) err-invalid-offer)
    
    (map-set offers
      { offer-id: new-offer-id }
      {
        property-id: property-id,
        buyer: tx-sender,
        offer-amount: offer-amount,
        offered-at-block: stacks-block-height,
        status: "pending"
      }
    )
    
    (map-set property-offers
      { property-id: property-id, buyer: tx-sender }
      { offer-id: new-offer-id }
    )
    
    (var-set offer-id-nonce new-offer-id)
    (ok new-offer-id)
  )
)

;; Accept offer and transfer property
(define-public (accept-offer-and-transfer (offer-id uint))
  (let
    (
      (offer (unwrap! (map-get? offers { offer-id: offer-id }) err-offer-not-found))
      (property-id (get property-id offer))
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
      (listing (unwrap! (map-get? listings { property-id: property-id }) err-not-listed))
      (offer-amount (get offer-amount offer))
      (buyer (get buyer offer))
      (platform-fee (calculate-platform-fee offer-amount))
      (seller-amount (- offer-amount platform-fee))
    )
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status offer) "pending") err-invalid-status)
    (asserts! (is-eq (get status listing) "active") err-invalid-status)
    
    ;; Update offer status
    (map-set offers
      { offer-id: offer-id }
      (merge offer { status: "accepted" })
    )
    
    ;; Update listing status
    (map-set listings
      { property-id: property-id }
      (merge listing { status: "sold" })
    )
    
    ;; Update property ownership
    (map-set properties
      { property-id: property-id }
      (merge property 
        {
          owner: buyer,
          last-transfer-block: stacks-block-height,
          total-transfers: (+ (get total-transfers property) u1)
        }
      )
    )
    
    ;; Record transfer history
    (map-set transfer-history
      { property-id: property-id, transfer-count: (+ (get total-transfers property) u1) }
      {
        from: tx-sender,
        to: buyer,
        price: offer-amount,
        transfer-block: stacks-block-height
      }
    )
    
    ;; Update property counts
    (decrement-user-property-count tx-sender)
    (increment-user-property-count buyer)
    
    ;; Update global stats
    (var-set total-transfers (+ (var-get total-transfers) u1))
    
    (ok true)
  )
)

;; Reject an offer
(define-public (reject-offer (offer-id uint))
  (let
    (
      (offer (unwrap! (map-get? offers { offer-id: offer-id }) err-offer-not-found))
      (property-id (get property-id offer))
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (is-eq (get status offer) "pending") err-invalid-status)
    
    (map-set offers
      { offer-id: offer-id }
      (merge offer { status: "rejected" })
    )
    
    (ok true)
  )
)

;; Direct property transfer (gift or inheritance)
(define-public (transfer-property (property-id uint) (new-owner principal))
  (let
    (
      (property (unwrap! (map-get? properties { property-id: property-id }) err-not-found))
    )
    (asserts! (is-eq (get owner property) tx-sender) err-unauthorized)
    (asserts! (not (is-eq tx-sender new-owner)) err-unauthorized)
    (asserts! (not (is-property-listed property-id)) err-already-listed)
    
    ;; Update property ownership
    (map-set properties
      { property-id: property-id }
      (merge property 
        {
          owner: new-owner,
          last-transfer-block: stacks-block-height,
          total-transfers: (+ (get total-transfers property) u1)
        }
      )
    )
    
    ;; Record transfer history
    (map-set transfer-history
      { property-id: property-id, transfer-count: (+ (get total-transfers property) u1) }
      {
        from: tx-sender,
        to: new-owner,
        price: u0,
        transfer-block: stacks-block-height
      }
    )
    
    ;; Update property counts
    (decrement-user-property-count tx-sender)
    (increment-user-property-count new-owner)
    
    ;; Update global stats
    (var-set total-transfers (+ (var-get total-transfers) u1))
    
    (ok true)
  )
)

;; Update platform fee (only contract owner)
(define-public (update-platform-fee (new-fee-percentage uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (<= new-fee-percentage u10) err-invalid-price) ;; Max 10% fee
    (var-set platform-fee-percentage new-fee-percentage)
    (ok true)
  )
)

;; title: land-title-marketplace
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

