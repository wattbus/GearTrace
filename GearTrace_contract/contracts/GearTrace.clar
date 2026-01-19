;; title: GearTrace
;; version: 1.0.0
;; summary: Auto part NFT tracking system for authentication and recall management
;; description: Assigns an NFT to each auto part for on-chain tracking, enabling instant
;;              authentication and rapid recall management through smart contracts.

;; traits
;;

;; token definitions
(define-non-fungible-token auto-part uint)

;; constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PART-NOT-FOUND (err u101))
(define-constant ERR-PART-ALREADY-EXISTS (err u102))
(define-constant ERR-INVALID-PART-ID (err u103))
(define-constant ERR-PART-RECALLED (err u104))
(define-constant ERR-NOT-PART-OWNER (err u105))
(define-constant ERR-TRANSFER-FAILED (err u106))
(define-constant ERR-ALREADY-RECALLED (err u107))
(define-constant ERR-NOT-RECALLED (err u108))

;; data vars
(define-data-var last-part-id uint u0)
(define-data-var total-parts-minted uint u0)
(define-data-var total-parts-recalled uint u0)

;; data maps
;; Stores detailed information about each auto part
(define-map part-details
    uint
    {
        serial-number: (string-ascii 64),
        manufacturer: (string-ascii 64),
        part-type: (string-ascii 32),
        manufacture-date: uint,
        registered-at: uint,
        is-recalled: bool,
        recall-reason: (optional (string-ascii 256))
    }
)

;; Tracks ownership history for each part (current index)
(define-map part-ownership-index uint uint)

;; Stores ownership history entries
(define-map ownership-history
    { part-id: uint, index: uint }
    {
        owner: principal,
        transferred-at: uint
    }
)

;; Maps serial numbers to part IDs for lookup
(define-map serial-to-part-id (string-ascii 64) uint)

;; Authorized manufacturers who can mint new parts
(define-map authorized-manufacturers principal bool)

;; Authorized recall managers who can issue recalls
(define-map authorized-recall-managers principal bool)

;; public functions

;; Initialize the contract owner as authorized manufacturer and recall manager
(define-public (initialize)
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-manufacturers CONTRACT-OWNER true)
        (map-set authorized-recall-managers CONTRACT-OWNER true)
        (ok true)
    )
)

;; Add an authorized manufacturer
(define-public (add-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-manufacturers manufacturer true)
        (ok true)
    )
)

;; Remove an authorized manufacturer
(define-public (remove-manufacturer (manufacturer principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-manufacturers manufacturer false)
        (ok true)
    )
)

;; Add an authorized recall manager
(define-public (add-recall-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-recall-managers manager true)
        (ok true)
    )
)

;; Remove an authorized recall manager
(define-public (remove-recall-manager (manager principal))
    (begin
        (asserts! (is-eq tx-sender CONTRACT-OWNER) ERR-NOT-AUTHORIZED)
        (map-set authorized-recall-managers manager false)
        (ok true)
    )
)

;; Mint a new auto part NFT
(define-public (mint-part
    (serial-number (string-ascii 64))
    (manufacturer (string-ascii 64))
    (part-type (string-ascii 32))
    (manufacture-date uint)
    (initial-owner principal))
    (let
        (
            (new-part-id (+ (var-get last-part-id) u1))
        )
        ;; Check authorization
        (asserts! (is-authorized-manufacturer tx-sender) ERR-NOT-AUTHORIZED)
        ;; Check serial number doesn't already exist
        (asserts! (is-none (map-get? serial-to-part-id serial-number)) ERR-PART-ALREADY-EXISTS)

        ;; Mint the NFT
        (try! (nft-mint? auto-part new-part-id initial-owner))

        ;; Store part details
        (map-set part-details new-part-id {
            serial-number: serial-number,
            manufacturer: manufacturer,
            part-type: part-type,
            manufacture-date: manufacture-date,
            registered-at: stacks-block-height,
            is-recalled: false,
            recall-reason: none
        })

        ;; Map serial number to part ID
        (map-set serial-to-part-id serial-number new-part-id)

        ;; Initialize ownership history
        (map-set part-ownership-index new-part-id u0)
        (map-set ownership-history { part-id: new-part-id, index: u0 } {
            owner: initial-owner,
            transferred-at: stacks-block-height
        })

        ;; Update counters
        (var-set last-part-id new-part-id)
        (var-set total-parts-minted (+ (var-get total-parts-minted) u1))

        (ok new-part-id)
    )
)

;; Transfer an auto part to a new owner
(define-public (transfer-part (part-id uint) (new-owner principal))
    (let
        (
            (current-owner (unwrap! (nft-get-owner? auto-part part-id) ERR-PART-NOT-FOUND))
            (part-info (unwrap! (map-get? part-details part-id) ERR-PART-NOT-FOUND))
            (current-index (default-to u0 (map-get? part-ownership-index part-id)))
            (new-index (+ current-index u1))
        )
        ;; Check caller is current owner
        (asserts! (is-eq tx-sender current-owner) ERR-NOT-PART-OWNER)
        ;; Check part is not recalled
        (asserts! (not (get is-recalled part-info)) ERR-PART-RECALLED)

        ;; Transfer the NFT
        (try! (nft-transfer? auto-part part-id current-owner new-owner))

        ;; Update ownership history
        (map-set part-ownership-index part-id new-index)
        (map-set ownership-history { part-id: part-id, index: new-index } {
            owner: new-owner,
            transferred-at: stacks-block-height
        })

        (ok true)
    )
)

;; Issue a recall for a specific part
(define-public (recall-part (part-id uint) (reason (string-ascii 256)))
    (let
        (
            (part-info (unwrap! (map-get? part-details part-id) ERR-PART-NOT-FOUND))
        )
        ;; Check authorization
        (asserts! (is-authorized-recall-manager tx-sender) ERR-NOT-AUTHORIZED)
        ;; Check part is not already recalled
        (asserts! (not (get is-recalled part-info)) ERR-ALREADY-RECALLED)

        ;; Update part details with recall info
        (map-set part-details part-id (merge part-info {
            is-recalled: true,
            recall-reason: (some reason)
        }))

        ;; Update recall counter
        (var-set total-parts-recalled (+ (var-get total-parts-recalled) u1))

        (ok true)
    )
)

;; Remove recall status from a part (e.g., after repair/replacement)
(define-public (resolve-recall (part-id uint))
    (let
        (
            (part-info (unwrap! (map-get? part-details part-id) ERR-PART-NOT-FOUND))
        )
        ;; Check authorization
        (asserts! (is-authorized-recall-manager tx-sender) ERR-NOT-AUTHORIZED)
        ;; Check part is actually recalled
        (asserts! (get is-recalled part-info) ERR-NOT-RECALLED)

        ;; Update part details to remove recall
        (map-set part-details part-id (merge part-info {
            is-recalled: false,
            recall-reason: none
        }))

        ;; Update recall counter
        (var-set total-parts-recalled (- (var-get total-parts-recalled) u1))

        (ok true)
    )
)

;; read only functions

;; Get part details by part ID
(define-read-only (get-part-details (part-id uint))
    (map-get? part-details part-id)
)

;; Get part ID by serial number
(define-read-only (get-part-by-serial (serial-number (string-ascii 64)))
    (map-get? serial-to-part-id serial-number)
)

;; Get current owner of a part
(define-read-only (get-part-owner (part-id uint))
    (nft-get-owner? auto-part part-id)
)

;; Authenticate a part - returns full authentication info
(define-read-only (authenticate-part (part-id uint))
    (let
        (
            (part-info (map-get? part-details part-id))
            (owner (nft-get-owner? auto-part part-id))
        )
        (match part-info
            info (ok {
                exists: true,
                serial-number: (get serial-number info),
                manufacturer: (get manufacturer info),
                part-type: (get part-type info),
                manufacture-date: (get manufacture-date info),
                registered-at: (get registered-at info),
                is-recalled: (get is-recalled info),
                recall-reason: (get recall-reason info),
                current-owner: owner
            })
            ERR-PART-NOT-FOUND
        )
    )
)

;; Check if a part is recalled
(define-read-only (is-part-recalled (part-id uint))
    (match (map-get? part-details part-id)
        info (ok (get is-recalled info))
        ERR-PART-NOT-FOUND
    )
)

;; Get ownership history entry
(define-read-only (get-ownership-history-entry (part-id uint) (index uint))
    (map-get? ownership-history { part-id: part-id, index: index })
)

;; Get current ownership history index (number of transfers)
(define-read-only (get-ownership-history-length (part-id uint))
    (default-to u0 (map-get? part-ownership-index part-id))
)

;; Check if an address is an authorized manufacturer
(define-read-only (is-authorized-manufacturer (address principal))
    (default-to false (map-get? authorized-manufacturers address))
)

;; Check if an address is an authorized recall manager
(define-read-only (is-authorized-recall-manager (address principal))
    (default-to false (map-get? authorized-recall-managers address))
)

;; Get contract statistics
(define-read-only (get-contract-stats)
    {
        total-parts-minted: (var-get total-parts-minted),
        total-parts-recalled: (var-get total-parts-recalled),
        last-part-id: (var-get last-part-id)
    }
)

;; Get the contract owner
(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)

;; private functions
;;
